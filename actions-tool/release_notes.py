#!/usr/bin/env python3
"""Reads a release's notes file and writes the notes for each place a release is announced.

Each release has one committed file, `ReleaseNotes/<version>.md`, where <version> is the version
the release is tagged with (owner decision). The format is described in
`ReleaseNotes/README.md`: the first line is `# <release title>`, the GitHub release's title (owner
decision), then one `## ` section per language, all six, in this order and with exactly these headings:

    ## English
    ## Deutsch
    ## 日本語
    ## 한국어
    ## 简体中文
    ## 繁體中文

Usage:
  release_notes.py version                       the version the next release is tagged with
  release_notes.py check [<file>]                fails unless the file (default: the next
                                                 release's) has every section, non-empty
  release_notes.py title <file>                  the release title, the file's first line
  release_notes.py english <file>                the English notes (SideStore, plain AltStore field)
  release_notes.py altstore <file>               {"en": ..., "de": ..., ...} for AltStore's
                                                 localizedDescriptions
  release_notes.py appcast <file>                {"en": "<html>", "de": "<html>", ...} for
                                                 Sparkle appcast localized descriptions
  release_notes.py github <file>                 the GitHub release body: English, then each other
                                                 language in a collapsed section; bulleted; only
                                                 English ends with the link
  release_notes.py telegram <zh-Hant|en> <file> <url>
                                                 one of Telegram's two posts: that language's notes,
                                                 then the link; bulleted; the channel gets 繁體中文
                                                 first, then English
  release_notes.py discord <file> <url>          English, then the link; bulleted
  release_notes.py description altstore|github   a beta's release description, read from stdin and held
                                                 to a section's rules: as AltStore shows it (no bullets)
                                                 or as the GitHub release body (bulleted)

Within a language's section the first line is the lead sentence. GitHub, Telegram and Discord show it as
its own paragraph, with each following line as a bullet (`- ` on GitHub and Discord, `• ` on Telegram,
which is sent as plain text); a bare link that ends the section stays its own paragraph after the list,
except in the GitHub release's collapsed sections, which end with their last bullet (only English ends
with the link).
AltStore and SideStore show the lines as written. The file itself has no bullets.

The PR description is not read. Every command prints to stdout and fails with a message on stderr.
"""

import html
import json
import os
import pathlib
import re
import sys

from altstore_languages import LANGUAGES

ROOT = pathlib.Path(__file__).resolve().parents[1]
NOTES_DIR = ROOT / "ReleaseNotes"
WORKFLOW = ROOT / ".github" / "workflows" / "deploy.yml"
PROJECT = ROOT / "EhPanda.xcodeproj" / "project.pbxproj"

HEADINGS = {name: code for code, name in LANGUAGES}
# Telegram refuses a message over 4,096 characters and Discord one over 2,000.
TELEGRAM_LIMIT = 4096
# Telegram gets one post per language, in this order (owner decision): 繁體中文 first, then English.
TELEGRAM_LANGUAGES = ("zh-Hant", "en")
DISCORD_LIMIT = 2000
# Room kept for the release link, which is only known once the release exists.
LINK_ALLOWANCE = 200
# The GitHub release's title is one short line.
TITLE_LIMIT = 100
VERSION = re.compile(r"^\d+\.\d+\.\d+$")
# AltStore and SideStore show the notes as they are, so items are plain lines (owner decision).
# GitHub and Discord render Markdown; Telegram is sent as plain text, so its items start with a bullet character.
MARKDOWN_BULLET = "-"
TELEGRAM_BULLET = "•"
LIST_MARKER = re.compile(r"^\s*(\d+[.)]|[-*+•])\s")


class NotesError(ValueError):
    pass


def split_title(text):
    """(title, the lines after it) for the text of a notes file."""
    if "\r" in text:
        raise NotesError("the file has Windows line endings; save it with \\n line endings")
    first, _, rest = text.partition("\n")
    if not re.match(r"^#(\s|$)", first):
        raise NotesError("line 1: the file must start with `# <release title>`")
    title = first[1:].strip()
    if not title:
        raise NotesError("line 1: the title is empty")
    if len(title) > TITLE_LIMIT:
        raise NotesError(f"line 1: the title is longer than {TITLE_LIMIT} characters")
    return title, rest


def title(text):
    """The release title, the file's first line without its `# `."""
    parse(text)
    return split_title(text)[0]


def parse(text):
    """{code: notes} for the text of a notes file, in the file's order."""
    _, text = split_title(text)
    sections = {}
    current = None
    for number, line in enumerate(text.split("\n"), start=2):
        if re.match(r"^#{1,6}(\s|$)", line):
            match = re.match(r"^## (\S.*?)\s*$", line)
            if not match:
                raise NotesError(f"line {number}: only `## <language>` headings are allowed: {line!r}")
            name = match.group(1)
            if name not in HEADINGS:
                expected = ", ".join(HEADINGS)
                raise NotesError(f"line {number}: {name!r} is not a language heading (use: {expected})")
            code = HEADINGS[name]
            if code in sections:
                raise NotesError(f"line {number}: the {name} section appears twice")
            sections[code] = []
            current = code
        elif current is None:
            if line.strip():
                raise NotesError(f"line {number}: text before the first heading (## English)")
        else:
            if LIST_MARKER.match(line):
                raise NotesError(
                    f"line {number}: write each item as a plain line, without a number or bullet: {line!r}"
                )
            sections[current].append(line)

    notes = {}
    for code, name in LANGUAGES:
        if code not in sections:
            raise NotesError(f"the {name} section is missing")
        body = "\n".join(sections[code]).strip("\n")
        if not body.strip():
            raise NotesError(f"the {name} section is empty")
        notes[code] = "\n".join(line.rstrip() for line in body.split("\n"))
    order = [code for code in sections]
    if order != [code for code, _ in LANGUAGES]:
        names = dict(LANGUAGES)
        raise NotesError("the sections are not in order; use: " + ", ".join(names[code] for code, _ in LANGUAGES))
    names = dict(LANGUAGES)
    for code in TELEGRAM_LANGUAGES:
        if length(telegram(notes, code, "")) + LINK_ALLOWANCE > TELEGRAM_LIMIT:
            raise NotesError(f"{names[code]} is too long for a Telegram post ({TELEGRAM_LIMIT} characters)")
    if length(discord(notes, "")) + LINK_ALLOWANCE > DISCORD_LIMIT:
        raise NotesError(f"English is too long for Discord ({DISCORD_LIMIT} characters)")
    return notes


def length(text):
    """The length as Telegram counts it, in UTF-16 code units; never less than Discord's count."""
    return len(text.encode("utf-16-le")) // 2


def read(path, part=None):
    part = part or parse
    path = pathlib.Path(path)
    if not path.is_file():
        raise NotesError(f"{path} does not exist; every release needs its notes file (see ReleaseNotes/README.md)")
    try:
        text = path.read_text(encoding="utf-8")
    except UnicodeDecodeError as error:
        raise NotesError(f"{path} is not UTF-8: {error}") from error
    try:
        return part(text)
    except NotesError as error:
        raise NotesError(f"{path}: {error}") from error


def bulleted(text, marker, keep_link=True):
    """A section as GitHub, Telegram and Discord show it: the first line as the lead sentence, a blank line,
    then every other line as an item starting with `marker`. A bare link ending the section stays its own
    paragraph after the list, unless `keep_link` is false. Blank lines between the section's lines make no
    difference."""
    link = last_link(text)
    if link:
        text = without_link(text, link)
        link = link if keep_link else None
    lead, *items = [line for line in text.split("\n") if line.strip()]
    parts = [lead]
    if items:
        parts.append("\n".join(f"{marker} {item}" for item in items))
    if link:
        parts.append(link)
    return "\n\n".join(parts)


def description(text):
    """A beta's release description, which stands in for a notes file's English section when the version has none
    yet (deploy-beta.yml), held to the same rules: a lead sentence, then one item per line, with no bullet, number
    or heading. Returns the lines, blank lines dropped."""
    lines = [line.rstrip() for line in text.replace("\r", "").split("\n") if line.strip()]
    if not lines:
        raise NotesError("the release description is empty")
    for number, line in enumerate(lines, start=1):
        if re.match(r"^#{1,6}(\s|$)", line):
            raise NotesError(f"description line {number}: no headings: {line!r}")
        if LIST_MARKER.match(line):
            raise NotesError(f"description line {number}: write each item as a plain line, without a number or "
                             f"bullet: {line!r}")
    return lines


def description_altstore(text):
    """The description as AltStore shows a version's notes: each line its own paragraph, as the notes files are
    written, with no bullets (the regular sources show no list either)."""
    return "\n\n".join(description(text))


def description_github(text):
    """The description as the beta's GitHub release body: the lead sentence, then the items as a Markdown list,
    as a regular release's body is."""
    return bulleted("\n".join(description(text)), MARKDOWN_BULLET)


def altstore_appcast_safe(fragment):
    return fragment.replace("]]>", "]]]]><![CDATA[>")


def appcast_html(text):
    """One language's section as HTML for Sparkle's CDATA release notes."""
    link = last_link(text)
    if link:
        text = without_link(text, link)
    lead, *items = [line for line in text.split("\n") if line.strip()]
    parts = [f"<p>{html.escape(lead)}</p>"]
    if items:
        list_items = "".join(f"<li>{html.escape(item)}</li>" for item in items)
        parts.append(f"<ul>{list_items}</ul>")
    if link:
        escaped_link = html.escape(link, quote=True)
        parts.append(f'<p><a href="{escaped_link}">{html.escape(link)}</a></p>')
    return altstore_appcast_safe("\n".join(parts))


def appcast(notes):
    """{code: html_fragment} for all six shipped languages in Sparkle appcast order."""
    return {code: appcast_html(notes[code]) for code, _ in LANGUAGES}


def github(notes):
    parts = [bulleted(notes["en"], MARKDOWN_BULLET)]
    for code, name in LANGUAGES:
        if code != "en":
            items = bulleted(notes[code], MARKDOWN_BULLET, keep_link=False)
            parts.append(f"<details>\n<summary>{name}</summary>\n\n{items}\n\n</details>")
    return "\n\n".join(parts) + "\n"


def without_link(text, url):
    """The notes without a last line that is the link itself, so a post that ends with it shows it once."""
    if url and text.endswith(f"\n\n{url}"):
        return text[: -len(url)].rstrip("\n")
    return text


def last_link(text):
    """The notes' last paragraph when it is a bare link, else None."""
    last = text.rsplit("\n\n", 1)[-1]
    return last if "\n\n" in text and re.fullmatch(r"https?://\S+", last) else None


def telegram(notes, code, url):
    """One of Telegram's posts: the notes of one language, then the link. Each post stands on its own, so a link
    the section ends with stays in it. No language is named (owner decision)."""
    if code not in TELEGRAM_LANGUAGES:
        raise NotesError(f"Telegram has no post in {code!r}; use: {', '.join(TELEGRAM_LANGUAGES)}")
    return f"{bulleted(without_link(notes[code], url), TELEGRAM_BULLET)}\n\n{url}".rstrip("\n") + "\n"


def discord(notes, url):
    return f"{bulleted(without_link(notes['en'], url), MARKDOWN_BULLET)}\n\n{url}".rstrip("\n") + "\n"


def release_version(workflow=WORKFLOW, project=PROJECT):
    """The version the next release is tagged with.

    Where deploy.yml sets `APP_VERSION`, the workflow bumps the app to it before building. Otherwise
    the app's version is MARKETING_VERSION of the build configurations that use App/Info.plist."""
    workflow = pathlib.Path(workflow)
    if workflow.is_file():
        match = re.search(r"^\s+APP_VERSION:\s*['\"]?([^'\"\s]+)['\"]?\s*$", workflow.read_text(encoding="utf-8"), re.M)
        if match:
            return checked_version(match.group(1), f"APP_VERSION in {workflow.name}")
    project = pathlib.Path(project)
    if not project.is_file():
        raise NotesError("cannot tell the release version: no APP_VERSION in deploy.yml and no project")
    versions = set()
    for block in re.findall(r"isa = XCBuildConfiguration;(.*?)\n\t\t};", project.read_text(encoding="utf-8"), re.S):
        if re.search(r"INFOPLIST_FILE = \"?([\w/]*/)?App/Info\.plist\"?;", block):
            match = re.search(r"MARKETING_VERSION = \"?([^\";]+)\"?;", block)
            if match:
                versions.add(match.group(1))
    if len(versions) != 1:
        raise NotesError(f"cannot tell the release version: the app's MARKETING_VERSION values are {sorted(versions)}")
    return checked_version(versions.pop(), "the app's MARKETING_VERSION")


def checked_version(version, where):
    if not VERSION.match(version):
        raise NotesError(f"{where} is {version!r}, not <major>.<minor>.<patch>")
    return version


def notes_path(version):
    return NOTES_DIR / f"{version}.md"


def main(argv):
    command, args = (argv[1], argv[2:]) if len(argv) > 1 else ("", [])
    try:
        if command == "version" and not args:
            print(release_version())
        elif command == "check" and len(args) <= 1:
            path = args[0] if args else os.path.relpath(notes_path(release_version()))
            read(path)
            print(f"{path}: the title and every section are there.", file=sys.stderr)
        elif command == "title" and len(args) == 1:
            print(read(args[0], title))
        elif command == "english" and len(args) == 1:
            print(read(args[0])["en"])
        elif command == "altstore" and len(args) == 1:
            print(json.dumps(read(args[0]), ensure_ascii=False))
        elif command == "appcast" and len(args) == 1:
            print(json.dumps(appcast(read(args[0])), ensure_ascii=False))
        elif command == "github" and len(args) == 1:
            sys.stdout.write(github(read(args[0])))
        elif command == "description" and args in (["altstore"], ["github"]):
            text = sys.stdin.read()
            print(description_altstore(text) if args[0] == "altstore" else description_github(text))
        elif command == "telegram" and len(args) == 3 and args[0] in TELEGRAM_LANGUAGES:
            sys.stdout.write(telegram(read(args[1]), args[0], args[2]))
        elif command == "discord" and len(args) == 2:
            sys.stdout.write(discord(read(args[0]), args[1]))
        else:
            print(__doc__.split("Usage:\n", 1)[1].split("\n\n", 1)[0], file=sys.stderr)
            return 2
    except NotesError as error:
        print(f"::error::{error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
