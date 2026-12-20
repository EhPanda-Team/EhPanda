#!/usr/bin/env python3
"""Publishes a notarized AltStore PAL build: the ADP, unchanged, as assets of the version's GitHub release, and the
version in `AltStorePAL.json` on `main` (Phase 20 plan 20-05; DIST-18-02, DIST-18-03; D-19, D-26; Research §4, §5).
`.github/workflows/publish-pal.yml` runs it once Apple has accepted the version: its `ProcessADP` job asks AltStore to
process the ADP whose ID it read from App Store Connect, and its `Publish` job fetches and publishes it (owner
decisions, 2026-11-30).

Usage:
  pal_publish.py process --adp-id <id>
      asks AltStore to process the ADP (`POST /adps` with `{"adpID": <id>}` and no token). Harmless when AltStore has
      processed it already (marketplace notifications on).
  pal_publish.py fetch --adp-id <id> --out <dir> [--interval <s>] [--timeout <s>]
  pal_publish.py fetch --from <zip or directory> --out <dir>
      waits until AltStore's `GET /adps/<id>` has a `downloadURL`, downloads the ADP and unpacks it; or takes an
      ADP that is already on disk. Writes <dir>/adp/ (the files, byte for byte), <dir>/adp-files.json (the SHA-256
      of each) and, for a zip, <dir>/adp.zip.
  pal_publish.py publish --adp <dir> --repo <owner/name> --notes-dir <dir> --marketplace-id <id>
                         [--entitlements <file>]... --info-plist <file>...
                         [--work <dir>] [--retry-delay <s>] [--dry-run]
      run in a checkout whose `origin` is the repository: checks the fetched ADP against its hashes and its
      manifest and takes the version from the manifest; checks `<notes-dir>/<version>.md` as `release_notes.py check`
      does; refuses unless `AltStore.json` on `main` lists that version with the manifest's build (D-26: the PAL
      build carries the Classic release's build number); finds the release tagged <version> (it never creates one),
      uploads each ADP file as
      `EhPanda-AltStorePAL-<file name>`, downloads every uploaded asset again and compares its hash, then adds the
      version to `AltStorePAL.json` on `main` (or to the template if there is none yet) and pushes, retrying up to
      five times on a fresh `main`. With --dry-run it stops after the checks and prints what it would upload and
      write; the source it would write is left in <work>/AltStorePAL.json.

An ADP is `manifest.json`, `signature` and one `.ipa` per variant, in any folders (the real 3.0.0 ADP has them in
`variant/`; 20-08), and for an update one `.ipa` per delta as well: the manifest's `deltas` list each one's
`assetPath` (the real 3.1.0 ADP has them in `delta/`), and a device with an earlier version installs one instead of
a variant (Apple, "Ingesting an alternative distribution package"). Deltas are part of the ADP and are published
with it. AltStore asks that no file be changed, "DO NOT modify the manifest.json in any way", so every
file is only ever copied as bytes and its hash is compared at download, at staging and after upload. `assetURLs`
maps each file name without its extension to its asset's URL, which is how AltStore takes an ADP hosted on GitHub
Releases.

Apple encrypts the variants and deltas, so nothing is read from them. The version, build, bundle ID, minimum iOS
version and the app's Apple ID come from `manifest.json`, which must list exactly the ADP's variants and deltas.
The source's `size` is a variant's. The Apple ID must be `--marketplace-id`, and the bundle ID must be the
PAL source's (`altstore-add-version.jq` refuses another). The source's permissions come from the project (owner
decision, 20-08): the keys of each `--entitlements` file (a bundle's CODE_SIGN_ENTITLEMENTS) and the usage
descriptions of each `--info-plist` file (a bundle's INFOPLIST_FILE). The entitlements Apple's signing adds, such as
`get-task-allow`
and `beta-reports-active`, are deliberately not listed.

Environment:
  ALTSTORE_API_URL   tests only: a local fake of AltStore's API on a loopback host; any other value is refused, so
                     every real run talks to https://api.altstore.io
  PAL_GH, PAL_JQ, PAL_GIT   the tools to run (default gh, jq, git)

The standard library, `gh`, `jq` and `git` only. Nothing here talks to App Store Connect.
"""

import argparse
import hashlib
import json
import os
import pathlib
import plistlib
import re
import shutil
import stat
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import altstore_languages
import release_notes

TOOLS = pathlib.Path(__file__).resolve().parent

DEFAULT_API_URL = "https://api.altstore.io"
# The only hosts ALTSTORE_API_URL may name: a local fake (the tests). Every other run talks to DEFAULT_API_URL, over
# https.
LOCAL_HOSTS = ("127.0.0.1", "localhost", "::1")
FILTER = TOOLS / "altstore-add-version.jq"
TEMPLATE = TOOLS / "altstore-pal.template.json"
SOURCE_NAME = "AltStorePAL.json"
CLASSIC_SOURCE_NAME = "AltStore.json"
ASSET_PREFIX = "EhPanda-AltStorePAL-"
PUSH_ATTEMPTS = 5
# AltStore does not want these listed (Make a Source, appPermissions); the filter drops them as well.
UNLISTED_ENTITLEMENTS = {"application-identifier", "com.apple.developer.team-identifier"}
VERSION = re.compile(r"^[0-9]+\.[0-9]+\.[0-9]+$")


class PublishError(Exception):
    pass


def say(message):
    print(message, file=sys.stderr, flush=True)


def tool(name):
    return os.environ.get(f"PAL_{name.upper()}") or name


def run(command, cwd=None, check=True, binary=False):
    result = subprocess.run(command, cwd=cwd, capture_output=True, text=not binary)
    if check and result.returncode != 0:
        detail = result.stderr if not binary else result.stderr.decode(errors="replace")
        raise PublishError(f"{pathlib.Path(command[0]).name} {' '.join(command[1:3])} failed: {detail.strip()}")
    return result


def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


# AltStore ------------------------------------------------------------------------------------------------------

def api_url():
    override = os.environ.get("ALTSTORE_API_URL")
    if not override:
        return DEFAULT_API_URL
    parts = urllib.parse.urlsplit(override)
    if parts.scheme not in ("http", "https") or parts.hostname not in LOCAL_HOSTS:
        raise PublishError("ALTSTORE_API_URL may name only a local fake on a loopback host; unset it to reach "
                           "AltStore at https://api.altstore.io.")
    return override.rstrip("/")


def origin(url):
    parts = urllib.parse.urlsplit(url)
    return parts.scheme, parts.hostname, parts.port


def request_json(method, url, body=None):
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(url, data=data, method=method,
                                     headers={"Accept": "application/json", "User-Agent": "EhPanda-pal-publish"})
    if data is not None:
        request.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            text = response.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", errors="replace")[:500]
        raise PublishError(f"AltStore answered {method} {urllib.parse.urlsplit(url).path} with HTTP {error.code}: "
                           f"{detail}") from None
    except urllib.error.URLError as error:
        raise PublishError(f"AltStore could not be reached ({method} {url}): {error.reason}") from None
    try:
        return json.loads(text) if text.strip() else {}
    except json.JSONDecodeError:
        raise PublishError(f"AltStore's reply to {method} {urllib.parse.urlsplit(url).path} is not JSON.") from None


def process(args):
    reply = request_json("POST", f"{api_url()}/adps", {"adpID": args.adp_id})
    status = reply.get("status") if isinstance(reply, dict) else None
    say(f"AltStore is processing ADP {args.adp_id}" + (f" (status: {status})." if status else "."))


def wait_for_download_url(adp_id, interval, timeout):
    deadline = time.monotonic() + timeout
    while True:
        reply = request_json("GET", f"{api_url()}/adps/{urllib.parse.quote(adp_id, safe='')}")
        if not isinstance(reply, dict):
            raise PublishError(f"AltStore's status for ADP {adp_id} is not an object.")
        url = reply.get("downloadURL")
        if url:
            return url
        status = reply.get("status", "unknown")
        if time.monotonic() + interval > deadline:
            raise PublishError(f"Waiting for AltStore timed out after {timeout:g} s: ADP {adp_id} has no "
                               f"downloadURL yet, and AltStore's status is {status!r}. Dispatch publish again "
                               f"later, or check the ADP ID.")
        say(f"ADP {adp_id}: {status}; waiting {interval:g} s.")
        time.sleep(interval)


def download(url, path):
    # The download is AltStore's: https, or the API's own origin (a local fake in the tests).
    if urllib.parse.urlsplit(url).scheme != "https" and origin(url) != origin(api_url()):
        raise PublishError(f"AltStore's downloadURL is not an https URL: {url}")
    request = urllib.request.Request(url, headers={"User-Agent": "EhPanda-pal-publish"})
    try:
        with urllib.request.urlopen(request, timeout=600) as response, open(path, "wb") as handle:
            shutil.copyfileobj(response, handle, 1 << 20)
    except (urllib.error.URLError, OSError) as error:
        raise PublishError(f"The ADP could not be downloaded from AltStore: {error}") from None


# The ADP on disk -----------------------------------------------------------------------------------------------

def adp_role(name):
    """The asset key AltStore expects for an ADP file (its name without the extension), or None if the file is
    not part of an ADP."""
    if name == "manifest.json":
        return "manifest"
    if name == "signature":
        return "signature"
    if name.endswith(".ipa") and len(name) > len(".ipa"):
        return name[:-len(".ipa")]
    return None


def check_files(relative_paths):
    """Fails unless the files are one manifest.json, one signature and at least one .ipa, with no other file and
    no two files of the same name (they become asset names in one release)."""
    names = {}
    for relative in relative_paths:
        name = pathlib.PurePosixPath(relative).name
        if name in names:
            raise PublishError(f"The ADP has two files named {name}: {names[name]} and {relative}.")
        names[name] = relative
        if adp_role(name) is None:
            raise PublishError(f"The ADP has an unexpected file {relative}: only manifest.json, signature and the "
                               f".ipa variants and deltas are published.")
    for required in ("manifest.json", "signature"):
        if required not in names:
            raise PublishError(f"The ADP has no {required}.")
    if not any(name.endswith(".ipa") for name in names):
        raise PublishError("The ADP has no variant (.ipa).")


def safe_member(name):
    path = pathlib.PurePosixPath(name)
    return not (name.startswith("/") or "\\" in name or ".." in path.parts or not path.parts)


def unpack_zip(archive_path, destination):
    try:
        archive = zipfile.ZipFile(archive_path)
    except zipfile.BadZipFile:
        raise PublishError(f"{archive_path} is not a zip archive, as AltStore's ADP download is.") from None
    with archive:
        members = [member for member in archive.infolist() if not member.is_dir()]
        for member in members:
            if not safe_member(member.filename):
                raise PublishError(f"The ADP zip has an entry outside its folder: {member.filename}")
            if stat.S_ISLNK(member.external_attr >> 16):
                raise PublishError(f"The ADP zip has a symbolic link: {member.filename}")
        check_files([member.filename for member in members])
        for member in members:
            target = destination / member.filename
            target.parent.mkdir(parents=True, exist_ok=True)
            with archive.open(member) as source, open(target, "wb") as handle:
                shutil.copyfileobj(source, handle, 1 << 20)


def copy_directory(source, destination):
    files = []
    for path in sorted(source.rglob("*")):
        if path.is_symlink():
            raise PublishError(f"The ADP folder has a symbolic link: {path.relative_to(source)}")
        if path.is_file():
            files.append(path.relative_to(source).as_posix())
    check_files(files)
    for relative in files:
        target = destination / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / relative, target)


def hash_tree(root):
    return {path.relative_to(root).as_posix(): sha256(path) for path in sorted(root.rglob("*")) if path.is_file()}


def fetch(args):
    out = pathlib.Path(args.out)
    adp = out / "adp"
    if adp.exists():
        raise PublishError(f"{adp} already exists; fetch into a new folder.")
    out.mkdir(parents=True, exist_ok=True)
    if args.adp_id:
        url = wait_for_download_url(args.adp_id, args.interval, args.timeout)
        say(f"ADP {args.adp_id} is ready; downloading it.")
        download(url, out / "adp.zip")
        source = out / "adp.zip"
    else:
        source = pathlib.Path(getattr(args, "from"))
        if not source.exists():
            raise PublishError(f"{source} does not exist.")
    staging = out / "adp.partial"
    shutil.rmtree(staging, ignore_errors=True)
    staging.mkdir()
    if source.is_dir():
        copy_directory(source, staging)
    else:
        if source != out / "adp.zip":
            shutil.copyfile(source, out / "adp.zip")
        unpack_zip(out / "adp.zip", staging)
    staging.rename(adp)
    hashes = hash_tree(adp)
    (out / "adp-files.json").write_text(json.dumps(hashes, indent=2, sort_keys=True) + "\n")
    for relative, digest in hashes.items():
        say(f"  {relative}  sha256 {digest}")
    say(f"The ADP is in {adp}.")


# The manifest --------------------------------------------------------------------------------------------------

def manifest_packages(manifest, key):
    """The `assetPath` of each entry in the manifest's `variants` or `deltas` list. A missing list is empty: an
    app's first version has no deltas."""
    entries = manifest.get(key)
    if entries is None:
        return []
    if not isinstance(entries, list):
        raise PublishError(f"The ADP's manifest.json has a {key} that is not a list.")
    paths = []
    for entry in entries:
        path = entry.get("assetPath") if isinstance(entry, dict) else None
        if not isinstance(path, str) or not path.endswith(".ipa"):
            raise PublishError(f"The ADP's manifest.json has an entry in {key} without an .ipa assetPath.")
        paths.append(path)
    return paths


def manifest_facts(adp_dir, files, marketplace_id):
    """The version's facts from Apple's manifest.json, the only readable record of the build: the variants are
    encrypted. The manifest must list exactly the packages the ADP has, its variants and, for an update, its deltas
    (Apple, "Ingesting an alternative distribution package"), and be the app the marketplace ID names. The facts
    carry the manifest's variants under "variants"."""
    try:
        manifest = json.loads((adp_dir / "adp" / "manifest.json").read_bytes())
    except (OSError, ValueError) as error:
        raise PublishError(f"The ADP's manifest.json could not be read: {error}") from None
    if not isinstance(manifest, dict):
        raise PublishError("The ADP's manifest.json is not an object.")
    facts = {"appleItemId": manifest.get("appleItemId"), "bundleId": manifest.get("bundleId"),
             "shortVersionString": manifest.get("shortVersionString"), "bundleVersion": manifest.get("bundleVersion"),
             "minimumSystemVersions.ios": (manifest.get("minimumSystemVersions") or {}).get("ios")}
    for key, value in facts.items():
        if not isinstance(value, str) or not value:
            raise PublishError(f"The ADP's manifest.json has no {key}.")
    if facts["appleItemId"] != marketplace_id:
        raise PublishError(f"The ADP is the app {facts['appleItemId']}, not the marketplace ID {marketplace_id}.")
    variants = manifest_packages(manifest, "variants")
    deltas = manifest_packages(manifest, "deltas")
    if not variants:
        raise PublishError("The ADP's manifest.json lists no variant.")
    listed = variants + deltas
    twice = sorted({path for path in listed if listed.count(path) > 1})
    if twice:
        raise PublishError(f"The ADP's manifest.json lists {twice} more than once.")
    present = {relative for relative in files if relative.endswith(".ipa")}
    unlisted = sorted(present - set(listed))
    missing = sorted(set(listed) - present)
    if unlisted or missing:
        problems = ([f"the manifest does not list {unlisted}"] if unlisted else []) + (
            [f"the ADP lacks {missing}"] if missing else [])
        raise PublishError(f"The ADP's packages differ from its manifest's: {' and '.join(problems)}. The manifest "
                           f"lists the variants {sorted(variants)} and the deltas {sorted(deltas)}.")
    facts["variants"] = sorted(variants)
    return facts


# The project ---------------------------------------------------------------------------------------------------

def read_plist(path, what):
    try:
        value = plistlib.loads(pathlib.Path(path).read_bytes())
    except (OSError, plistlib.InvalidFileException, ValueError) as error:
        raise PublishError(f"{what} could not be read: {error}") from None
    if not isinstance(value, dict):
        raise PublishError(f"{what} is not a dictionary.")
    return value


def project_permissions(entitlement_files, info_plists):
    """The source's permissions from the project (owner decision, 20-08): the keys of the bundles' entitlements
    files, without the two AltStore does not want listed, and the usage descriptions of their Info.plist files.
    A usage description must be the plain text the app shows: one that names a build setting, or that two bundles
    word differently, is refused rather than guessed."""
    entitlements = set()
    for path in entitlement_files:
        entitlements |= set(read_plist(path, f"The entitlements file {path}"))
    privacy = {}
    for path in info_plists:
        for key, value in read_plist(path, f"The Info.plist {path}").items():
            if not key.endswith("UsageDescription"):
                continue
            if not isinstance(value, str) or not value or "$(" in value:
                raise PublishError(f"{key} in {path} is not plain text ({value!r}); AltStore shows it as written.")
            if privacy.setdefault(key, value) != value:
                raise PublishError(f"{key} in {path} differs from another bundle's: {value!r}, not {privacy[key]!r}.")
    return sorted(entitlements - UNLISTED_ENTITLEMENTS), dict(sorted(privacy.items()))


# GitHub --------------------------------------------------------------------------------------------------------

def gh(*args, check=True):
    return run([tool("gh"), *args], check=check)


def find_release(repo, version):
    result = gh("api", f"repos/{repo}/releases/tags/{version}", check=False)
    if result.returncode != 0:
        raise PublishError(f"There is no GitHub release for {version} in {repo} ({result.stderr.strip()}). Publish "
                           f"the release first; this tool never creates a release or a tag (D-19).")
    try:
        release = json.loads(result.stdout)
    except json.JSONDecodeError:
        raise PublishError(f"gh's reply for the release {version} is not JSON.") from None
    if release.get("tag_name") != version:
        raise PublishError(f"The release found for {version} is tagged {release.get('tag_name')!r}.")
    if release.get("draft") or not release.get("published_at"):
        raise PublishError(f"The release {version} is not published yet.")
    return release


def asset_url(repo, version, name):
    return f"https://github.com/{repo}/releases/download/{version}/{name}"


# The source ----------------------------------------------------------------------------------------------------

def version_key(version, build):
    numbers = [int(part) for part in re.findall(r"[0-9]+", version or "")]
    builds = [int(part) for part in re.findall(r"[0-9]+", build or "")]
    return (numbers + [0, 0, 0, 0])[:4] + (builds + [0])[:1]


def check_classic_release(main_path, facts):
    """D-26: the PAL build carries the Classic release's version and build number, so `AltStore.json` on `main` must
    already list the manifest's version with the manifest's build."""
    classic_path = main_path / CLASSIC_SOURCE_NAME
    version = facts["shortVersionString"]
    build = facts["bundleVersion"]
    if not classic_path.exists():
        raise PublishError(f"main has no {CLASSIC_SOURCE_NAME}; release {version} on GitHub and AltStore Classic "
                           f"before AltStore PAL (D-26).")
    try:
        source = json.loads(classic_path.read_text(encoding="utf-8"))
        if not isinstance(source, dict):
            raise ValueError("it is not an object")
    except (OSError, ValueError) as error:
        raise PublishError(f"{CLASSIC_SOURCE_NAME} on main could not be read: {error}") from None
    versions = (source.get("apps") or [{}])[0].get("versions") or []
    listed = next((entry for entry in versions if entry.get("version") == version), None)
    if listed is None:
        raise PublishError(f"{CLASSIC_SOURCE_NAME} on main does not list {version}; release it on GitHub and "
                           f"AltStore Classic before AltStore PAL (D-26).")
    if listed.get("buildVersion") != build:
        raise PublishError(f"The ADP is {version} ({build}), but {CLASSIC_SOURCE_NAME} on main lists {version} "
                           f"({listed.get('buildVersion')}); the PAL build carries the Classic release's build number "
                           f"(D-26).")
    say(f"{CLASSIC_SOURCE_NAME} on main lists {version} ({build}), the ADP's build.")


def build_source(source_path, entry, out_path):
    source = json.loads(source_path.read_text(encoding="utf-8"))
    new_key = version_key(entry["version"], entry["buildVersion"])
    for existing in (source.get("apps") or [{}])[0].get("versions") or []:
        if version_key(existing.get("version"), existing.get("buildVersion")) > new_key:
            raise PublishError(f"{SOURCE_NAME} already lists {existing.get('version')} "
                               f"({existing.get('buildVersion')}), newer than {entry['version']} "
                               f"({entry['buildVersion']}); AltStore offers the first entry, so an older build is "
                               f"not added on top.")
    command = [tool("jq"),
               "--arg", "bundleIdentifier", entry["bundleIdentifier"],
               "--arg", "version", entry["version"],
               "--arg", "buildVersion", entry["buildVersion"],
               "--arg", "marketingVersion", entry["version"],
               "--arg", "date", entry["date"],
               "--arg", "localizedDescription", entry["notes"]["en"],
               "--arg", "downloadURL", entry["assetURLs"]["manifest"],
               "--arg", "minOSVersion", entry["minOSVersion"],
               "--arg", "marketplaceID", entry["marketplaceID"],
               "--argjson", "size", str(entry["size"]),
               "--argjson", "privacy", json.dumps(entry["privacy"]),
               "--argjson", "releaseVersions", "null",
               "--argjson", "localizedDescriptions", json.dumps(entry["notes"], ensure_ascii=False),
               "--argjson", "assetURLs", json.dumps(entry["assetURLs"]),
               "--argjson", "entitlements", json.dumps(entry["entitlements"]),
               "-f", str(FILTER), str(source_path)]
    result = run(command, check=False, binary=True)
    if result.returncode != 0:
        raise PublishError(f"The source filter refused the update: {result.stderr.decode(errors='replace').strip()}")
    written = json.loads(result.stdout)
    problems = altstore_languages.check_source(written, pal=True)
    if problems:
        raise PublishError(f"The {SOURCE_NAME} this would write has problems:\n  " + "\n  ".join(problems))
    out_path.write_bytes(result.stdout)


def git(*args, cwd=None, check=True):
    return run([tool("git"), *args], cwd=cwd, check=check)


def fresh_main(main_path):
    git("fetch", "--no-tags", "--depth", "1", "origin", "main")
    main_sha = git("rev-parse", "FETCH_HEAD").stdout.strip()
    if (main_path / ".git").exists():
        git("checkout", "--force", "--detach", main_sha, cwd=main_path)
    else:
        git("worktree", "add", "--force", "--detach", str(main_path), main_sha)
    return main_path / SOURCE_NAME


def update_main(entry, work, retry_delay):
    main_path = (work / "main").resolve()
    for attempt in range(1, PUSH_ATTEMPTS + 1):
        source_path = fresh_main(main_path)
        build_source(source_path if source_path.exists() else TEMPLATE, entry, work / "source.json")
        shutil.copyfile(work / "source.json", source_path)
        if not git("status", "--porcelain", "--", SOURCE_NAME, cwd=main_path).stdout.strip():
            say(f"{SOURCE_NAME} on main is already up to date.")
            return
        git("add", "--", SOURCE_NAME, cwd=main_path)
        git("commit", "-q", "-m", f"Update {SOURCE_NAME}", cwd=main_path)
        if git("push", "origin", "HEAD:refs/heads/main", cwd=main_path, check=False).returncode == 0:
            say(f"{SOURCE_NAME} on main now lists {entry['version']} ({entry['buildVersion']}).")
            return
        say(f"Push to main was rejected (attempt {attempt}); retrying with the latest main.")
        if attempt < PUSH_ATTEMPTS:
            time.sleep(retry_delay * attempt)
    raise PublishError(f"Push to main was rejected {PUSH_ATTEMPTS} times; {SOURCE_NAME} is unchanged. The release "
                       f"assets are in place, so dispatch publish again.")


# Publish -------------------------------------------------------------------------------------------------------

def verified_adp(adp_dir):
    """{relative path: sha256} of the fetched ADP, after checking each file against fetch's record."""
    recorded = json.loads((adp_dir / "adp-files.json").read_text())
    actual = hash_tree(adp_dir / "adp")
    for relative in sorted(set(recorded) | set(actual)):
        if recorded.get(relative) != actual.get(relative):
            raise PublishError(f"The fetched ADP's {relative} differs from what fetch recorded; fetch it again.")
    check_files(list(actual))
    return actual


def publish(args):
    if not re.fullmatch(r"[0-9]+", args.marketplace_id or ""):
        raise PublishError("The marketplace ID must be the app's Apple ID (digits): set ALTSTORE_PAL_MARKETPLACE_ID.")
    adp_dir = pathlib.Path(args.adp)
    work = pathlib.Path(args.work)
    work.mkdir(parents=True, exist_ok=True)
    for part in ("assets", "existing", "verify"):
        shutil.rmtree(work / part, ignore_errors=True)
        (work / part).mkdir()

    files = verified_adp(adp_dir)
    facts = manifest_facts(adp_dir, files, args.marketplace_id)
    variants = facts["variants"]
    version = facts["shortVersionString"]
    if not VERSION.fullmatch(version):
        raise PublishError(f"The ADP's manifest.json gives the version {version!r}, not one like 3.0.0.")
    entitlements, privacy = project_permissions(args.entitlements, args.info_plist)
    try:
        notes = release_notes.read(pathlib.Path(args.notes_dir) / f"{version}.md")
    except release_notes.NotesError as error:
        raise PublishError(str(error)) from None
    main_path = (work / "main").resolve()
    fresh = fresh_main(main_path)
    check_classic_release(main_path, facts)

    release = find_release(args.repo, version)
    existing = {asset["name"]: asset for asset in release.get("assets") or []}

    # Stage each file under its asset name: a byte copy, checked against the fetched hash.
    staged = {}
    for relative, digest in files.items():
        name = ASSET_PREFIX + pathlib.PurePosixPath(relative).name
        target = work / "assets" / name
        shutil.copyfile(adp_dir / "adp" / relative, target)
        if sha256(target) != digest:
            raise PublishError(f"Staging changed {name}.")
        staged[name] = (relative, digest)

    # An asset already on the release is reused only if it is the same file.
    to_upload = []
    for name, (_relative, digest) in sorted(staged.items()):
        if name not in existing:
            to_upload.append(name)
            continue
        gh("release", "download", version, "--repo", args.repo, "--pattern", name, "--dir",
           str(work / "existing"))
        if sha256(work / "existing" / name) != digest:
            raise PublishError(f"The release {version} already has an asset {name} with other bytes; remove it "
                               f"by hand if it is stale (this tool never replaces an asset).")
        say(f"{name} is already up to date on the release.")

    def entry_for(urls):
        return {"bundleIdentifier": facts["bundleId"], "version": version,
                "buildVersion": facts["bundleVersion"], "minOSVersion": facts["minimumSystemVersions.ios"],
                "date": release["published_at"], "notes": notes, "privacy": privacy, "entitlements": entitlements,
                "marketplaceID": args.marketplace_id,
                "size": (adp_dir / "adp" / variants[0]).stat().st_size,
                "assetURLs": {altstore_key(relative): urls[name] for name, (relative, _) in staged.items()}}

    def altstore_key(relative):
        return adp_role(pathlib.PurePosixPath(relative).name)

    planned = {name: (existing[name]["browser_download_url"] if name in existing
                      else asset_url(args.repo, version, name)) for name in staged}
    preview_source = work / SOURCE_NAME
    build_source(fresh if fresh.exists() else TEMPLATE, entry_for(planned), preview_source)

    if args.dry_run:
        print("dry run: nothing is uploaded or committed.")
        for name in sorted(staged):
            print(f"  {'upload' if name in to_upload else 'keep  '} {name}  sha256 {staged[name][1]}")
        print(f"  write  {SOURCE_NAME} on main (preview: {preview_source})")
        return

    if to_upload:
        gh("release", "upload", version, *[str(work / "assets" / name) for name in to_upload],
           "--repo", args.repo)
        say(f"Uploaded {', '.join(to_upload)} to the release {version}.")

    # Every asset is downloaded again: what AltStore will fetch must be the ADP's bytes.
    uploaded = {asset["name"]: asset for asset in find_release(args.repo, version).get("assets") or []}
    urls = {}
    for name, (relative, digest) in sorted(staged.items()):
        if name not in uploaded:
            raise PublishError(f"The release {version} has no asset {name} after the upload.")
        target = work / "verify" / name
        gh("release", "download", version, "--repo", args.repo, "--pattern", name, "--dir", str(work / "verify"))
        if sha256(target) != digest:
            raise PublishError(f"The uploaded asset {name} changed: its SHA-256 is {sha256(target)}, the ADP's "
                               f"{relative} is {digest}. {SOURCE_NAME} is not updated; remove the asset by hand "
                               f"and dispatch publish again.")
        urls[name] = uploaded[name]["browser_download_url"]
    say("Every uploaded asset matches the ADP byte for byte.")

    update_main(entry_for(urls), work, args.retry_delay)


# ---------------------------------------------------------------------------------------------------------------

def parse(argv):
    parser = argparse.ArgumentParser(description="Publishes a notarized ADP to AltStore PAL.")
    commands = parser.add_subparsers(dest="command", required=True)

    command = commands.add_parser("process")
    command.add_argument("--adp-id", required=True)

    command = commands.add_parser("fetch")
    origin_group = command.add_mutually_exclusive_group(required=True)
    origin_group.add_argument("--adp-id")
    origin_group.add_argument("--from")
    command.add_argument("--out", required=True)
    command.add_argument("--interval", type=float, default=30)
    command.add_argument("--timeout", type=float, default=3600)

    command = commands.add_parser("publish")
    command.add_argument("--adp", required=True)
    command.add_argument("--repo", required=True)
    command.add_argument("--notes-dir", required=True)
    command.add_argument("--marketplace-id", required=True)
    # Each bundle's CODE_SIGN_ENTITLEMENTS (a bundle may have none) and INFOPLIST_FILE, as publish-pal.yml passes them.
    command.add_argument("--entitlements", action="append", default=[])
    command.add_argument("--info-plist", action="append", required=True)
    command.add_argument("--work", default="pal-publish-work")
    command.add_argument("--retry-delay", type=float, default=5)
    command.add_argument("--dry-run", action="store_true")
    return parser.parse_args(argv)


def main(argv):
    args = parse(argv)
    if getattr(args, "adp_id", None) is not None and not re.fullmatch(r"[A-Za-z0-9-]+", args.adp_id):
        print(f"::error::{args.adp_id!r} is not an ADP ID.", file=sys.stderr)
        return 1
    try:
        {"process": process, "fetch": fetch, "publish": publish}[args.command](args)
    except PublishError as error:
        print(f"::error::{error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
