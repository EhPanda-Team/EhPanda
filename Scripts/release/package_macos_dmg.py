#!/usr/bin/env python3
"""Packages, verifies, signs, notarizes, staples, and Gatekeeper-assesses macOS EhPanda releases."""

import argparse
from collections.abc import Callable, Sequence
import hashlib
import json
import os
import pathlib
import plistlib
import re
import subprocess
import sys
import tempfile
from typing import Any, Optional

EXPECTED_CHANNEL = "github"
EXPECTED_MIN_SYSTEM_VERSION = "27.0"
EXPECTED_FEED_URL = "https://ehpanda.app/appcast.xml"
SPARKLE_REL_PATH = pathlib.Path("Contents/Frameworks/Sparkle.framework")
SPARKLE_B_PATH = SPARKLE_REL_PATH / "Versions/B"
SPARKLE_REQUIRED_ITEMS = (
    SPARKLE_REL_PATH / "Versions/Current",
    SPARKLE_B_PATH / "XPCServices/Downloader.xpc",
    SPARKLE_B_PATH / "XPCServices/Installer.xpc",
    SPARKLE_B_PATH / "Autoupdate",
    SPARKLE_B_PATH / "Updater.app",
)

Runner = Callable[..., subprocess.CompletedProcess]


class PackageError(RuntimeError):
    """Raised when bundle validation, signing, packaging, notarization, or assessment fails."""


def default_runner(
    cmd: Sequence[str],
    *,
    check: bool = True,
) -> subprocess.CompletedProcess:
    result = subprocess.run(list(cmd), capture_output=True, text=True, check=False)
    if check and result.returncode != 0:
        detail = result.stderr.strip() or result.stdout.strip() or f"exit {result.returncode}"
        raise PackageError(f"{pathlib.Path(cmd[0]).name} failed ({' '.join(cmd)}): {detail}")
    return result


def load_plist(path: pathlib.Path) -> dict[str, Any]:
    if not path.is_file():
        raise PackageError(f"Missing plist at {path}")
    with path.open("rb") as handle:
        data = plistlib.load(handle)
    if not isinstance(data, dict):
        raise PackageError(f"Plist at {path} is not a dictionary")
    return data


def verify_bundle_metadata(
    app_path: pathlib.Path,
    *,
    expected_version: Optional[str] = None,
    expected_build: Optional[str] = None,
) -> tuple[str, str, str]:
    """Validates Info.plist keys and returns (bundle_id, version, build_number)."""
    info_path = app_path / "Contents/Info.plist"
    info = load_plist(info_path)

    bundle_id = str(info.get("CFBundleIdentifier") or "").strip()
    version = str(info.get("CFBundleShortVersionString") or "").strip()
    build = str(info.get("CFBundleVersion") or "").strip()
    if not bundle_id or not version or not build:
        raise PackageError("Info.plist is missing CFBundleIdentifier, CFBundleShortVersionString, or CFBundleVersion.")

    if expected_version and version != expected_version:
        raise PackageError(f"Expected version {expected_version}, found {version}")
    if expected_build and build != expected_build:
        raise PackageError(f"Expected build {expected_build}, found {build}")

    channel = info.get("EhPandaDistributionChannel")
    if channel != EXPECTED_CHANNEL:
        raise PackageError(f"EhPandaDistributionChannel is {channel!r}, expected {EXPECTED_CHANNEL!r}")

    min_os = info.get("LSMinimumSystemVersion")
    if min_os != EXPECTED_MIN_SYSTEM_VERSION:
        raise PackageError(f"LSMinimumSystemVersion is {min_os!r}, expected {EXPECTED_MIN_SYSTEM_VERSION!r}")

    feed_url = info.get("SUFeedURL")
    if feed_url != EXPECTED_FEED_URL:
        raise PackageError(f"SUFeedURL is {feed_url!r}, expected {EXPECTED_FEED_URL!r}")

    if info.get("SUEnableInstallerLauncherService") is not True:
        raise PackageError("SUEnableInstallerLauncherService must be true")
    if info.get("SUEnableAutomaticChecks") is not True:
        raise PackageError("SUEnableAutomaticChecks must be true")

    return bundle_id, version, build


def verify_sparkle_structure(app_path: pathlib.Path) -> None:
    """Verifies Sparkle.framework layout and symlink preservation."""
    framework = app_path / SPARKLE_REL_PATH
    if not framework.exists():
        raise PackageError(f"Missing Sparkle framework at {framework}")
    current_link = app_path / SPARKLE_REL_PATH / "Versions/Current"
    if not os.path.islink(current_link):
        raise PackageError(f"{current_link} must be a symlink (not a flattened directory)")
    for rel in SPARKLE_REQUIRED_ITEMS:
        target = app_path / rel
        if not target.exists():
            raise PackageError(f"Missing required Sparkle component: {target}")


def verify_binary_linkage(app_path: pathlib.Path, *, runner: Runner = default_runner) -> None:
    """Verifies LC_RPATH and Sparkle framework linkage on the main macOS executable."""
    executable = app_path / "Contents/MacOS/EhPanda"
    if not executable.is_file():
        raise PackageError(f"Missing executable at {executable}")

    otool_l = runner(["otool", "-l", str(executable)])
    if "@executable_path/../Frameworks" not in otool_l.stdout:
        raise PackageError("Executable LC_RPATH is missing @executable_path/../Frameworks")

    otool_libs = runner(["otool", "-L", str(executable)])
    if "@rpath/Sparkle.framework/Versions/B/Sparkle" not in otool_libs.stdout:
        raise PackageError("Executable does not reference @rpath/Sparkle.framework/Versions/B/Sparkle")


def build_inside_out_signing_commands(
    app_path: pathlib.Path,
    *,
    identity: str,
    entitlements_path: pathlib.Path,
    keychain: Optional[str] = None,
) -> list[list[str]]:
    """Builds the inside-out codesign command sequence (never passing --deep)."""
    base = ["codesign", "--force", "--sign", identity, "--options", "runtime", "--timestamp"]
    if keychain:
        base.extend(["--keychain", keychain])

    downloader = app_path / SPARKLE_B_PATH / "XPCServices/Downloader.xpc"
    installer = app_path / SPARKLE_B_PATH / "XPCServices/Installer.xpc"
    autoupdate = app_path / SPARKLE_B_PATH / "Autoupdate"
    updater_app = app_path / SPARKLE_B_PATH / "Updater.app"
    sparkle_fw = app_path / SPARKLE_REL_PATH

    return [
        [*base, "--preserve-metadata=entitlements", str(downloader)],
        [*base, "--preserve-metadata=entitlements", str(installer)],
        [*base, str(autoupdate)],
        [*base, str(updater_app)],
        [*base, str(sparkle_fw)],
        [*base, "--entitlements", str(entitlements_path), str(app_path)],
    ]


def parse_entitlements_xml(xml_text: str) -> dict[str, Any]:
    data = plistlib.loads(xml_text.encode("utf-8"))
    if not isinstance(data, dict):
        raise PackageError("Extracted entitlements are not a dictionary")
    return data


def validate_app_and_installer_entitlements(
    app_entitlements: dict[str, Any],
    installer_entitlements: dict[str, Any],
    *,
    bundle_id: str,
) -> None:
    """Checks sandbox and Sparkle Mach lookup exceptions on the app and no sandbox on Installer.xpc."""
    if app_entitlements.get("com.apple.security.get-task-allow") is True:
        raise PackageError("App entitlements must not include get-task-allow=true")
    if app_entitlements.get("com.apple.security.app-sandbox") is not True:
        raise PackageError("App entitlements must include com.apple.security.app-sandbox=true")

    mach_names = app_entitlements.get("com.apple.security.temporary-exception.mach-lookup.global-name")
    if not isinstance(mach_names, list):
        raise PackageError("App entitlements missing Sparkle mach-lookup.global-name exceptions")
    expected_spks = f"{bundle_id}-spks"
    expected_spki = f"{bundle_id}-spki"
    if expected_spks not in mach_names or expected_spki not in mach_names:
        raise PackageError(
            f"App mach-lookup exceptions must include {expected_spks} and {expected_spki}, found {mach_names!r}"
        )

    if installer_entitlements.get("com.apple.security.app-sandbox") is True:
        raise PackageError("Sparkle Installer.xpc must not carry com.apple.security.app-sandbox=true")


def sign_and_verify_developer_id(
    app_path: pathlib.Path,
    *,
    bundle_id: str,
    identity: str,
    entitlements_path: pathlib.Path,
    keychain: Optional[str] = None,
    expected_team: Optional[str] = None,
    runner: Runner = default_runner,
) -> None:
    if not entitlements_path.is_file():
        raise PackageError(f"Missing entitlements file at {entitlements_path}")

    for cmd in build_inside_out_signing_commands(
        app_path,
        identity=identity,
        entitlements_path=entitlements_path,
        keychain=keychain,
    ):
        runner(cmd)

    runner(["codesign", "--verify", "--deep", "--strict", str(app_path)])

    details = runner(["codesign", "-dvv", str(app_path)])
    combined_details = f"{details.stdout}\n{details.stderr}"
    if "Authority=Developer ID Application:" not in combined_details:
        raise PackageError("Signed app is missing Developer ID Application authority")
    if expected_team and f"TeamIdentifier={expected_team}" not in combined_details:
        raise PackageError(f"Signed app TeamIdentifier does not match {expected_team}")
    if "flags=" not in combined_details or "runtime" not in combined_details:
        raise PackageError("Signed app is missing hardened runtime flag")

    app_ent_raw = runner(["codesign", "-d", "--entitlements", "-", "--xml", str(app_path)])
    installer_path = app_path / SPARKLE_B_PATH / "XPCServices/Installer.xpc"
    inst_ent_raw = runner(["codesign", "-d", "--entitlements", "-", "--xml", str(installer_path)])
    validate_app_and_installer_entitlements(
        parse_entitlements_xml(app_ent_raw.stdout),
        parse_entitlements_xml(inst_ent_raw.stdout),
        bundle_id=bundle_id,
    )


def verify_zip_preserves_sparkle_symlink(zip_path: pathlib.Path, *, runner: Runner = default_runner) -> None:
    info = runner(["zipinfo", str(zip_path)])
    for line in info.stdout.splitlines():
        if "Sparkle.framework/Versions/Current" in line and line.lstrip().startswith("l"):
            return
    raise PackageError(f"{zip_path.name} did not preserve Sparkle.framework/Versions/Current as a symlink")


def create_zip_and_dmg(
    app_path: pathlib.Path,
    *,
    output_dir: pathlib.Path,
    version: str,
    runner: Runner = default_runner,
) -> tuple[pathlib.Path, pathlib.Path]:
    output_dir.mkdir(parents=True, exist_ok=True)
    zip_path = output_dir / f"EhPanda-{version}.zip"
    dmg_path = output_dir / f"EhPanda-{version}.dmg"

    with tempfile.TemporaryDirectory() as tmp_dir:
        tmp_root = pathlib.Path(tmp_dir)
        staged_app = tmp_root / "zip-stage" / "EhPanda.app"
        staged_app.parent.mkdir(parents=True, exist_ok=True)
        runner(["ditto", str(app_path), str(staged_app)])

        if zip_path.exists():
            zip_path.unlink()
        runner(["ditto", "-c", "-k", "--keepParent", str(staged_app), str(zip_path)])
        verify_zip_preserves_sparkle_symlink(zip_path, runner=runner)

        dmg_stage = tmp_root / "dmg-stage"
        dmg_stage.mkdir(parents=True, exist_ok=True)
        runner(["ditto", str(staged_app), str(dmg_stage / "EhPanda.app")])
        os.symlink("/Applications", dmg_stage / "Applications")

        if dmg_path.exists():
            dmg_path.unlink()
        runner([
            "hdiutil",
            "create",
            "-volname",
            "EhPanda",
            "-srcfolder",
            str(dmg_stage),
            "-ov",
            "-format",
            "UDZO",
            str(dmg_path),
        ])

    return dmg_path, zip_path


def parse_notarytool_submission(raw_json: str) -> tuple[str, Optional[str]]:
    data = json.loads(raw_json)
    status = str(data.get("status") or "")
    submission_id = data.get("id")
    return status, str(submission_id) if submission_id else None


def parse_hdiutil_mount_point(plist_text: str) -> pathlib.Path:
    data = plistlib.loads(plist_text.encode("utf-8"))
    for entity in data.get("system-entities", []):
        mount_point = entity.get("mount-point")
        if mount_point:
            return pathlib.Path(str(mount_point))
    raise PackageError("Failed to find mount-point in hdiutil attach output")


def notarize_staple_and_assess_dmg(
    dmg_path: pathlib.Path,
    *,
    identity: str,
    notary_key: pathlib.Path,
    notary_key_id: str,
    notary_issuer: str,
    keychain: Optional[str] = None,
    runner: Runner = default_runner,
) -> None:
    sign_cmd = ["codesign", "--force", "--sign", identity, "--timestamp"]
    if keychain:
        sign_cmd.extend(["--keychain", keychain])
    sign_cmd.append(str(dmg_path))
    runner(sign_cmd)

    submit = runner([
        "xcrun",
        "notarytool",
        "submit",
        str(dmg_path),
        "--key",
        str(notary_key),
        "--key-id",
        notary_key_id,
        "--issuer",
        notary_issuer,
        "--wait",
        "--timeout",
        "30m",
        "--output-format",
        "json",
    ])
    status, submission_id = parse_notarytool_submission(submit.stdout)
    if status != "Accepted":
        if submission_id:
            log_res = runner(
                [
                    "xcrun",
                    "notarytool",
                    "log",
                    submission_id,
                    "--key",
                    str(notary_key),
                    "--key-id",
                    notary_key_id,
                    "--issuer",
                    notary_issuer,
                ],
                check=False,
            )
            detail = log_res.stdout.strip()[:1000]
            raise PackageError(f"Notarization status was {status!r} (id={submission_id}): {detail}")
        raise PackageError(f"Notarization status was {status!r}")

    runner(["xcrun", "stapler", "staple", str(dmg_path)])
    runner(["xcrun", "stapler", "validate", str(dmg_path)])
    runner(["spctl", "--assess", "--type", "open", "--context", "context:primary-signature", "--verbose=4",
            str(dmg_path)])

    attach = runner(["hdiutil", "attach", str(dmg_path), "-nobrowse", "-readonly", "-plist"])
    mount_point = parse_hdiutil_mount_point(attach.stdout)
    try:
        mounted_app = mount_point / "EhPanda.app"
        runner(["spctl", "--assess", "--type", "execute", "--verbose=4", str(mounted_app)])
        runner(["codesign", "--verify", "--deep", "--strict", str(mounted_app)])
    finally:
        runner(["hdiutil", "detach", str(mount_point)], check=False)


def compute_sha256(path: pathlib.Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def write_checksums_and_manifest(
    *,
    output_dir: pathlib.Path,
    version: str,
    build: str,
    bundle_id: str,
    signing_mode: str,
    dry_run: bool,
    dmg_path: pathlib.Path,
    zip_path: pathlib.Path,
) -> tuple[pathlib.Path, pathlib.Path]:
    dmg_sha = compute_sha256(dmg_path)
    zip_sha = compute_sha256(zip_path)
    dmg_size = dmg_path.stat().st_size
    zip_size = zip_path.stat().st_size

    sha_file = output_dir / f"EhPanda-{version}.sha256"
    sha_file.write_text(f"{dmg_sha}  {dmg_path.name}\n{zip_sha}  {zip_path.name}\n", encoding="utf-8")

    manifest_file = output_dir / "package-manifest.json"
    manifest = {
        "bundleIdentifier": bundle_id,
        "version": version,
        "build": build,
        "signingMode": signing_mode,
        "dryRun": dry_run,
        "artifacts": {
            "dmg": {"name": dmg_path.name, "sha256": dmg_sha, "size": dmg_size},
            "zip": {"name": zip_path.name, "sha256": zip_sha, "size": zip_size},
        },
    }
    manifest_file.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    return sha_file, manifest_file


def package_release(args: argparse.Namespace, *, runner: Runner = default_runner) -> dict[str, Any]:
    app_path = pathlib.Path(args.app).resolve()
    output_dir = pathlib.Path(args.output_dir).resolve()
    entitlements_path = pathlib.Path(args.entitlements).resolve()

    if not app_path.is_dir():
        raise PackageError(f"App bundle not found: {app_path}")
    if args.signing_mode == "developer-id" and not args.dry_run:
        missing = [
            flag
            for flag, value in (
                ("--notary-key", args.notary_key),
                ("--notary-key-id", args.notary_key_id),
                ("--notary-issuer", args.notary_issuer),
            )
            if not value
        ]
        if missing:
            raise PackageError(f"Developer ID live mode requires: {', '.join(missing)}")

    if args.expected_team and not re.fullmatch(r"[A-Z0-9]{10}", args.expected_team):
        raise PackageError(f"Invalid --expected-team: {args.expected_team!r}")

    bundle_id, version, build = verify_bundle_metadata(
        app_path,
        expected_version=args.expected_version,
        expected_build=args.expected_build,
    )
    verify_sparkle_structure(app_path)
    verify_binary_linkage(app_path, runner=runner)

    if args.signing_mode == "developer-id" and not args.skip_signing:
        sign_and_verify_developer_id(
            app_path,
            bundle_id=bundle_id,
            identity=args.sign_identity,
            entitlements_path=entitlements_path,
            keychain=args.keychain,
            expected_team=args.expected_team,
            runner=runner,
        )

    dmg_path, zip_path = create_zip_and_dmg(app_path, output_dir=output_dir, version=version, runner=runner)

    if args.signing_mode == "developer-id" and not args.dry_run:
        notarize_staple_and_assess_dmg(
            dmg_path,
            identity=args.sign_identity,
            notary_key=pathlib.Path(args.notary_key).resolve(),
            notary_key_id=args.notary_key_id,
            notary_issuer=args.notary_issuer,
            keychain=args.keychain,
            runner=runner,
        )

    sha_file, manifest_file = write_checksums_and_manifest(
        output_dir=output_dir,
        version=version,
        build=build,
        bundle_id=bundle_id,
        signing_mode=args.signing_mode,
        dry_run=args.dry_run,
        dmg_path=dmg_path,
        zip_path=zip_path,
    )
    return {
        "dmg": str(dmg_path),
        "zip": str(zip_path),
        "sha256": str(sha_file),
        "manifest": str(manifest_file),
        "version": version,
        "build": build,
    }


def parse_args(argv: Optional[Sequence[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", required=True, help="Path to built EhPanda.app")
    parser.add_argument("--output-dir", required=True, help="Directory for DMG, zip, sha256, and manifest")
    parser.add_argument("--signing-mode", required=True, choices=("developer-id", "adhoc"))
    parser.add_argument("--sign-identity", default="Developer ID Application")
    parser.add_argument("--keychain", default=None)
    parser.add_argument("--entitlements", default="App/EhPanda-macOS.entitlements")
    parser.add_argument("--expected-version", default=None)
    parser.add_argument("--expected-build", default=None)
    parser.add_argument("--expected-team", default=None)
    parser.add_argument("--notary-key", default=None)
    parser.add_argument("--notary-key-id", default=None)
    parser.add_argument("--notary-issuer", default=None)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--skip-signing", action="store_true")
    return parser.parse_args(argv)


def main(argv: Optional[Sequence[str]] = None) -> int:
    try:
        result = package_release(parse_args(argv))
    except PackageError as error:
        print(f"::error::{error}", file=sys.stderr)
        return 1
    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
