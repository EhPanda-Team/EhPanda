#!/usr/bin/env python3
"""Sparkle 2.10.x appcast management: build-number checks, EdDSA signing, XML updates, and validation."""

import argparse
import base64
import binascii
from dataclasses import dataclass
from datetime import datetime, timezone
import email.utils
import json
import pathlib
import re
import subprocess
import sys
from typing import Optional
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape, quoteattr

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from altstore_languages import LANGUAGES
import release_notes

SPARKLE_NS = "http://www.andymatuschak.org/xml-namespaces/sparkle"
XML_NS = "http://www.w3.org/XML/1998/namespace"
CHANNEL_TITLE = "EhPanda"
CHANNEL_LINK = "https://ehpanda.app"
FEED_URL = "https://ehpanda.app/appcast.xml"
DEFAULT_MIN_SYSTEM_VERSION = "27.0"
PLACEHOLDER_SIGNATURE = "DRY_RUN_PLACEHOLDER_SIGNATURE"
VERSION_RE = re.compile(r"^\d+\.\d+\.\d+$")
LOCALE_CODES = tuple(code for code, _ in LANGUAGES)


class AppcastError(RuntimeError):
    """Raised when appcast validation, build-number checks, or EdDSA signing fails."""


@dataclass
class AppcastItem:
    title: str
    pub_date: str
    build: int
    short_version: str
    min_system_version: str
    fallback_description: str
    localized_descriptions: dict[str, str]
    enclosure_url: str
    enclosure_length: int
    enclosure_type: str
    ed_signature: str


def cdata_safe(text: str) -> str:
    return text.replace("]]>", "]]]]><![CDATA[>")


def sparkle_tag(name: str) -> str:
    return f"{{{SPARKLE_NS}}}{name}"


def xml_lang_attr() -> str:
    return f"{{{XML_NS}}}lang"


def parse_appcast(xml_path: pathlib.Path) -> list[AppcastItem]:
    try:
        tree = ET.parse(xml_path)
    except (OSError, ET.ParseError) as error:
        raise AppcastError(f"Failed to parse {xml_path}: {error}") from error

    root = tree.getroot()
    if root.tag != "rss" or root.attrib.get("version") != "2.0":
        raise AppcastError(f"{xml_path}: root must be <rss version=\"2.0\">")
    channel = root.find("channel")
    if channel is None:
        raise AppcastError(f"{xml_path}: missing <channel> element")

    items: list[AppcastItem] = []
    for item_el in channel.findall("item"):
        title = (item_el.findtext("title") or "").strip()
        pub_date = (item_el.findtext("pubDate") or "").strip()
        raw_build = (item_el.findtext(sparkle_tag("version")) or "").strip()
        short_version = (item_el.findtext(sparkle_tag("shortVersionString")) or "").strip()
        min_sys = (item_el.findtext(sparkle_tag("minimumSystemVersion")) or "").strip()

        try:
            build = int(raw_build)
        except ValueError as error:
            raise AppcastError(f"{xml_path}: invalid <sparkle:version> {raw_build!r}") from error

        fallback_desc = ""
        localized: dict[str, str] = {}
        for desc_el in item_el.findall("description"):
            lang = desc_el.attrib.get(xml_lang_attr())
            body = (desc_el.text or "").strip()
            if lang is None:
                fallback_desc = body
            else:
                localized[lang] = body

        enclosure = item_el.find("enclosure")
        if enclosure is None:
            raise AppcastError(f"{xml_path}: item {short_version} ({build}) missing <enclosure>")
        enclosure_url = enclosure.attrib.get("url", "").strip()
        enclosure_type = enclosure.attrib.get("type", "").strip()
        raw_len = enclosure.attrib.get("length", "").strip()
        try:
            enclosure_length = int(raw_len)
        except ValueError as error:
            raise AppcastError(f"{xml_path}: invalid enclosure length {raw_len!r}") from error
        ed_signature = enclosure.attrib.get(sparkle_tag("edSignature"), "").strip()

        items.append(
            AppcastItem(
                title=title,
                pub_date=pub_date,
                build=build,
                short_version=short_version,
                min_system_version=min_sys,
                fallback_description=fallback_desc,
                localized_descriptions=localized,
                enclosure_url=enclosure_url,
                enclosure_length=enclosure_length,
                enclosure_type=enclosure_type,
                ed_signature=ed_signature,
            )
        )
    return items


def validate_appcast_file(
    xml_path: pathlib.Path,
    *,
    allow_placeholder: bool = False,
    min_system_version: str = DEFAULT_MIN_SYSTEM_VERSION,
) -> list[AppcastItem]:
    items = parse_appcast(xml_path)
    if not items:
        raise AppcastError(f"{xml_path}: appcast must contain at least one <item>")

    previous_build: Optional[int] = None
    seen_builds: set[int] = set()
    for item in items:
        if item.build <= 0:
            raise AppcastError(f"Item build must be positive, found {item.build}")
        if item.build in seen_builds:
            raise AppcastError(f"Duplicate sparkle:version {item.build}")
        seen_builds.add(item.build)
        if previous_build is not None and item.build >= previous_build:
            raise AppcastError(
                f"Items must be in strictly descending sparkle:version order ({item.build} after {previous_build})"
            )
        previous_build = item.build

        if not VERSION_RE.match(item.short_version):
            raise AppcastError(f"Invalid sparkle:shortVersionString {item.short_version!r}")
        if not item.title:
            raise AppcastError(f"Item {item.short_version} ({item.build}) has empty <title>")
        if not item.pub_date:
            raise AppcastError(f"Item {item.short_version} ({item.build}) has empty <pubDate>")
        if item.min_system_version != min_system_version:
            raise AppcastError(
                f"Item {item.short_version} ({item.build}) minimumSystemVersion is "
                f"{item.min_system_version!r}, expected {min_system_version!r}"
            )

        expected_dmg = f"EhPanda-{item.short_version}.dmg"
        url_pattern = re.compile(
            rf"^https://github\.com/[^/]+/[^/]+/releases/download/{re.escape(item.short_version)}/"
            rf"{re.escape(expected_dmg)}$"
        )
        if not url_pattern.match(item.enclosure_url):
            raise AppcastError(f"Invalid enclosure URL {item.enclosure_url!r} for {expected_dmg}")
        if item.enclosure_length <= 0:
            raise AppcastError(f"Enclosure length must be positive, found {item.enclosure_length}")
        if item.enclosure_type != "application/octet-stream":
            raise AppcastError(f"Enclosure type must be application/octet-stream, found {item.enclosure_type!r}")

        if item.ed_signature == PLACEHOLDER_SIGNATURE:
            if not allow_placeholder:
                raise AppcastError(f"Item {item.short_version} ({item.build}) uses placeholder EdDSA signature")
        else:
            if not item.ed_signature:
                raise AppcastError(f"Item {item.short_version} ({item.build}) is missing sparkle:edSignature")
            try:
                decoded = base64.b64decode(item.ed_signature, validate=True)
            except binascii.Error as error:
                raise AppcastError(f"Invalid base64 sparkle:edSignature: {error}") from error
            if not decoded:
                raise AppcastError("Decoded sparkle:edSignature is empty")

        if not item.fallback_description:
            raise AppcastError(f"Item {item.short_version} ({item.build}) missing untagged fallback <description>")
        for code in LOCALE_CODES:
            if not item.localized_descriptions.get(code):
                raise AppcastError(
                    f"Item {item.short_version} ({item.build}) missing <description xml:lang=\"{code}\">"
                )

    return items


def render_appcast(items: list[AppcastItem]) -> str:
    lines = [
        '<?xml version="1.0" encoding="utf-8"?>',
        '<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/">',
        "  <channel>",
        f"    <title>{escape(CHANNEL_TITLE)}</title>",
        f"    <link>{escape(CHANNEL_LINK)}</link>",
        "    <description>EhPanda macOS releases</description>",
        "    <language>en</language>",
    ]
    for item in items:
        lines.extend([
            "    <item>",
            f"      <title>{escape(item.title)}</title>",
            f"      <pubDate>{escape(item.pub_date)}</pubDate>",
            f"      <sparkle:version>{item.build}</sparkle:version>",
            f"      <sparkle:shortVersionString>{escape(item.short_version)}</sparkle:shortVersionString>",
            f"      <sparkle:minimumSystemVersion>{escape(item.min_system_version)}</sparkle:minimumSystemVersion>",
            f"      <description><![CDATA[{cdata_safe(item.fallback_description)}]]></description>",
        ])
        for code in LOCALE_CODES:
            html_body = item.localized_descriptions[code]
            safe_body = cdata_safe(html_body)
            lines.append(f'      <description xml:lang="{escape(code)}"><![CDATA[{safe_body}]]></description>')
        lines.append(
            "      <enclosure "
            f"url={quoteattr(item.enclosure_url)} "
            f'length="{item.enclosure_length}" '
            f"type={quoteattr(item.enclosure_type)} "
            f"sparkle:edSignature={quoteattr(item.ed_signature)} />"
        )
        lines.append("    </item>")
    lines.extend(["  </channel>", "</rss>", ""])
    return "\n".join(lines)


def check_build(build: int, appcast_path: pathlib.Path) -> None:
    if build <= 0:
        raise AppcastError(f"Build number must be positive, got {build}")
    if not appcast_path.is_file():
        print(f"{appcast_path} does not exist yet; build {build} is valid.")
        return
    items = parse_appcast(appcast_path)
    if not items:
        print(f"{appcast_path} has no existing items; build {build} is valid.")
        return
    highest = max(item.build for item in items)
    if build <= highest:
        raise AppcastError(f"Build {build} must be greater than highest appcast build {highest}")
    print(f"Build {build} is strictly greater than highest appcast build {highest}.")


def parse_sign_update_output(stdout: str, *, expected_length: int) -> tuple[str, int]:
    sig_match = re.search(r'sparkle:edSignature="([^"]+)"', stdout)
    len_match = re.search(r'length="(\d+)"', stdout)
    if not sig_match or not len_match:
        raise AppcastError(f"Unexpected sign_update output: {stdout!r}")
    signature = sig_match.group(1)
    reported_length = int(len_match.group(1))
    if reported_length != expected_length:
        raise AppcastError(
            f"sign_update reported length {reported_length}, expected {expected_length}"
        )
    return signature, reported_length


def sign_dmg(
    *,
    dmg_path: pathlib.Path,
    ed_key_file: pathlib.Path,
    sign_update_bin: str = "sign_update",
) -> dict[str, object]:
    if not dmg_path.is_file():
        raise AppcastError(f"DMG not found: {dmg_path}")
    if not ed_key_file.is_file():
        raise AppcastError(f"EdDSA private key file not found: {ed_key_file}")

    result = subprocess.run(
        [sign_update_bin, "--ed-key-file", str(ed_key_file), str(dmg_path)],
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode != 0:
        detail = result.stderr.strip() or result.stdout.strip() or f"exit {result.returncode}"
        raise AppcastError(f"sign_update failed: {detail}")
    signature, length = parse_sign_update_output(result.stdout, expected_length=dmg_path.stat().st_size)
    return {"edSignature": signature, "length": length}


def update_appcast(args: argparse.Namespace) -> pathlib.Path:
    version = args.version.strip()
    if not VERSION_RE.match(version):
        raise AppcastError(f"Invalid version {version!r}, expected <major>.<minor>.<patch>")
    build = int(args.build)
    if build <= 0:
        raise AppcastError(f"Build must be positive, got {build}")

    if args.dmg:
        dmg_path = pathlib.Path(args.dmg)
        if not dmg_path.is_file():
            raise AppcastError(f"DMG not found: {dmg_path}")
        length = dmg_path.stat().st_size
    elif args.length is not None:
        length = int(args.length)
        if length <= 0:
            raise AppcastError(f"Length must be positive, got {length}")
    else:
        raise AppcastError("Either --dmg or --length is required")

    if args.ed_signature:
        ed_signature = args.ed_signature.strip()
    elif args.dry_run:
        ed_signature = PLACEHOLDER_SIGNATURE
    else:
        raise AppcastError("--ed-signature is required unless --dry-run is set")

    notes_path = pathlib.Path(args.notes)
    try:
        item_title = release_notes.read(notes_path, release_notes.title)
        parsed_notes = release_notes.read(notes_path)
    except release_notes.NotesError as error:
        raise AppcastError(str(error)) from error
    localized_html = release_notes.appcast(parsed_notes)

    pub_date = args.pub_date or email.utils.format_datetime(datetime.now(timezone.utc), usegmt=True)
    enclosure_url = f"https://github.com/{args.repo}/releases/download/{version}/EhPanda-{version}.dmg"

    existing: list[AppcastItem] = []
    if args.appcast:
        src = pathlib.Path(args.appcast)
        if src.is_file():
            existing = parse_appcast(src)

    if args.replace_existing:
        existing = [item for item in existing if item.build != build and item.short_version != version]
    elif existing:
        highest = max(item.build for item in existing)
        if build <= highest:
            raise AppcastError(f"Build {build} must be greater than existing build {highest}")

    new_item = AppcastItem(
        title=item_title,
        pub_date=pub_date,
        build=build,
        short_version=version,
        min_system_version=args.min_system_version,
        fallback_description=localized_html["en"],
        localized_descriptions=localized_html,
        enclosure_url=enclosure_url,
        enclosure_length=length,
        enclosure_type="application/octet-stream",
        ed_signature=ed_signature,
    )

    ordered = sorted([new_item, *existing], key=lambda item: item.build, reverse=True)
    output_path = pathlib.Path(args.output)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(render_appcast(ordered), encoding="utf-8")

    validate_appcast_file(
        output_path,
        allow_placeholder=bool(args.dry_run),
        min_system_version=args.min_system_version,
    )
    return output_path


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)

    check_p = subparsers.add_parser("check-build", help="Check build number monotonicity against appcast.xml")
    check_p.add_argument("build", type=int)
    check_p.add_argument("appcast")

    sign_p = subparsers.add_parser("sign", help="Sign DMG with Sparkle sign_update")
    sign_p.add_argument("--dmg", required=True)
    sign_p.add_argument("--ed-key-file", required=True)
    sign_p.add_argument("--sign-update", default="sign_update")

    upd_p = subparsers.add_parser("update", help="Update or create appcast.xml")
    upd_p.add_argument("--appcast", default=None)
    upd_p.add_argument("--output", required=True)
    upd_p.add_argument("--version", required=True)
    upd_p.add_argument("--build", required=True, type=int)
    upd_p.add_argument("--dmg", default=None)
    upd_p.add_argument("--length", default=None, type=int)
    upd_p.add_argument("--notes", required=True)
    upd_p.add_argument("--ed-signature", default=None)
    upd_p.add_argument("--dry-run", action="store_true")
    upd_p.add_argument("--min-system-version", default=DEFAULT_MIN_SYSTEM_VERSION)
    upd_p.add_argument("--repo", default="EhPanda-Team/EhPanda")
    upd_p.add_argument("--pub-date", default=None)
    upd_p.add_argument("--replace-existing", action="store_true")

    val_p = subparsers.add_parser("validate", help="Validate appcast.xml schema and signatures")
    val_p.add_argument("appcast")
    val_p.add_argument("--allow-placeholder", action="store_true")
    val_p.add_argument("--min-system-version", default=DEFAULT_MIN_SYSTEM_VERSION)

    return parser


def main(argv: Optional[list[str]] = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        if args.command == "check-build":
            check_build(args.build, pathlib.Path(args.appcast))
        elif args.command == "sign":
            payload = sign_dmg(
                dmg_path=pathlib.Path(args.dmg),
                ed_key_file=pathlib.Path(args.ed_key_file),
                sign_update_bin=args.sign_update,
            )
            print(json.dumps(payload))
        elif args.command == "update":
            output = update_appcast(args)
            print(f"Wrote validated appcast to {output}")
        elif args.command == "validate":
            items = validate_appcast_file(
                pathlib.Path(args.appcast),
                allow_placeholder=args.allow_placeholder,
                min_system_version=args.min_system_version,
            )
            print(f"Validated {args.appcast} ({len(items)} items).")
    except AppcastError as error:
        print(f"::error::{error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
