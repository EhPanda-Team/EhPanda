"""The SideStore, beta and AltStore PAL source templates, as AltStore and SideStore read the sources
they seed (owner decision; copy from the copywriter; the PAL template from 20-03, Research §4)."""

import copy
import json
import os
import pathlib
import plistlib
import re
import shutil
import subprocess
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

import altstore_languages as languages

TOOLS = pathlib.Path(__file__).resolve().parents[1]

SIDESTORE = json.loads((TOOLS / "sidestore.template.json").read_text(encoding="utf-8"))
BETA = json.loads((TOOLS / "altstore-beta.template.json").read_text(encoding="utf-8"))
PAL = json.loads((TOOLS / "altstore-pal.template.json").read_text(encoding="utf-8"))
PUBLISHED_PAL = json.loads((TOOLS.parent / "AltStorePAL.json").read_text(encoding="utf-8"))
ALTSTORE = json.loads((TOOLS.parent / "AltStore.json").read_text(encoding="utf-8"))
ALTSTORE_BETA = json.loads((TOOLS.parent / "AltStoreBeta.json").read_text(encoding="utf-8"))
ICON_URL = f"{languages.ASSETS_URL}app-marketplace/icon.png"
HEADER_URL = f"{languages.ASSETS_URL}app-marketplace/header.png"
# Owner decision: 01-home is the home screen with the new slogan, in English for everyone, since AltStore
# has no per-language screenshots. Owner decision: plain names, with no version and no size.
SCREENSHOT_NAMES = ["01-home", "02-detail", "03-reading", "04-comments", "05-downloads", "06-filters", "07-more"]
# Owner decision: four landscape screenshots from the 13-inch iPad, one set for the sources and the
# App Store listing.
IPAD_SCREENSHOT_NAMES = ["01-home", "02-reading", "03-downloads", "04-more"]


def assets_checkout():
    """A checkout of the assets repository: $EHPANDA_ASSETS, or `ehpanda-assets` next to the app's
    checkout (the main one when this runs in a worktree). None where there is none, as on CI."""
    if os.environ.get("EHPANDA_ASSETS"):
        return pathlib.Path(os.environ["EHPANDA_ASSETS"])
    try:
        common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=TOOLS,
                                capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return None
    candidate = pathlib.Path(common).parent.parent / "ehpanda-assets"
    return candidate if (candidate / "app-marketplace").is_dir() else None
DEVICES = {("en-US",): "en", ("de-DE",): "de", ("ja-JP",): "ja", ("ko-KR",): "ko",
           ("zh-Hans-CN",): "zh-Hans", ("zh-Hant-TW",): "zh-Hant", ("zh-Hant-HK",): "zh-Hant"}


# What a source does not say (owner decision): "Apple ID" in any spelling, a count of apps (3 apps, 3 Apps, 3 つ,
# 3개, 3 个, 3 個) or AltStore's own name. It looks at the source's and its app's texts, not the release notes.
NOT_FOR_A_SOURCE = {
    "an Apple ID": re.compile(r"Apple[ -]?ID", re.IGNORECASE),
    "a number of apps": re.compile(r"(?<![\d.])\d+\s*(?:apps?|つ|개|个|個)", re.IGNORECASE),
    "AltStore": re.compile(r"AltStore", re.IGNORECASE),
    # Owner decision: the sources name E-Hentai only.
    "ExHentai": re.compile(r"Ex[ -]?Hentai", re.IGNORECASE),
}
# Owner decision: no external links in a source's or its app's description, in any language.
A_LINK = re.compile(r"https?://|www\.|[\w-]+\.(?:com|org|net|io|app|dev|me)\b|\b[\w-]+\.[a-z]{2,}/", re.IGNORECASE)
# One exception: this address is allowed in one paragraph of the AltStore PAL listing, the rating help line
# (PAL_RATING_HELP), and nowhere else. Every other description has no link: other sources, other paragraphs, other
# addresses (see links_in_descriptions).
RATING_HELP_ADDRESS = "https://ehpanda.app/download/#rating-error"
DESCRIPTION_KEYS = {"description", "localizedDescriptions", "localizedDescription"}
SOURCE_TEXT_KEYS = {"name", "subtitle", "description", "localizedSubtitles", "localizedDescriptions",
                    "localizedDescription", "tintColor", "website"}


def source_texts(source):
    """(where, text) for every text of `source` and of its apps that people read, versions left out."""
    def walk(where, value):
        if isinstance(value, str):
            yield where, value
        elif isinstance(value, dict):
            for key, item in value.items():
                yield from walk(f"{where}.{key}", item)

    for key in SOURCE_TEXT_KEYS & set(source):
        yield from walk(key, source[key])
    for app in source["apps"]:
        for key in SOURCE_TEXT_KEYS & set(app):
            yield from walk(f"{app['bundleIdentifier']}.{key}", app[key])


def is_a_description(where):
    return where.split(".")[-1] in DESCRIPTION_KEYS or where.split(".")[-2:-1] == ["localizedDescriptions"]


def rating_help_allowed_at(source, where):
    """The rating help line that `where` of `source` may carry with its link, or None where no link is allowed.
    Only the description of the PAL app in the AltStore PAL source (the template and the published file), and in each
    language only its own line: the plain localizedDescription is the English one."""
    if source["identifier"] != PAL["identifier"]:
        return None
    prefix = f"{source['apps'][0]['bundleIdentifier']}."
    if where == f"{prefix}localizedDescription":
        return PAL_RATING_HELP["en"]
    if where.startswith(f"{prefix}localizedDescriptions."):
        return PAL_RATING_HELP.get(where[len(f"{prefix}localizedDescriptions."):])
    return None


def links_in_descriptions(source):
    """[(where, links)] for the descriptions of `source` that have a link. No description has one, with one
    exception: the address RATING_HELP_ADDRESS may be in the rating help line of the AltStore PAL listing. The
    exception takes out one whole paragraph, and only a paragraph that is that language's PAL_RATING_HELP to the
    letter, in that language's description of the PAL source. A second copy, another address, the line reworded or
    joined to another paragraph, or the line anywhere else keeps its link in the text that is looked at."""
    found = []
    for where, text in source_texts(source):
        if not is_a_description(where):
            continue
        paragraphs = text.split("\n\n")
        allowed = rating_help_allowed_at(source, where)
        if allowed in paragraphs:
            paragraphs.remove(allowed)
        links = A_LINK.findall("\n\n".join(paragraphs))
        if links:
            found.append((where, links))
    return found


def in_the_descriptions(source, change, languages=None):
    """A copy of `source` with `change(text, language)` applied to its app's description in each of `languages`
    (all of them if None); the plain localizedDescription is the English one."""
    mutated = copy.deepcopy(source)
    app = mutated["apps"][0]
    if languages is None or "en" in languages:
        app["localizedDescription"] = change(app["localizedDescription"], "en")
    for code in app["localizedDescriptions"]:
        if languages is None or code in languages:
            app["localizedDescriptions"][code] = change(app["localizedDescriptions"][code], code)
    return mutated


def replaced(text, old, new):
    assert old in text, f"{old!r} is not in {text!r}"
    return text.replace(old, new)


def text_replaced(old, new):
    return lambda text, _code: replaced(text, old, new)


def one_character_apart(a, b):
    """a is b with one character changed, added or dropped."""
    if len(a) == len(b):
        return sum(x != y for x, y in zip(a, b)) == 1
    short, long = sorted([a, b], key=len)
    return len(long) == len(short) + 1 and any(long[:i] + long[i + 1:] == short for i in range(len(long)))


def paragraph_after_the_first(text, paragraph):
    first, rest = text.split("\n\n", 1)
    return f"{first}\n\n{paragraph}\n\n{rest}"


class SourceTemplateTests(unittest.TestCase):
    def test_both_templates_are_readable_sources_without_versions(self):
        # The first release adds the first version; neither source is ever written without one.
        for template in [SIDESTORE, BETA]:
            with self.subTest(source=template["identifier"]):
                self.assertEqual(languages.check_source(template, versions_required=False), [])
                self.assertEqual(template["apps"][0].get("versions", []), [])

    def test_each_device_gets_its_language(self):
        for template in [SIDESTORE, BETA, PAL]:
            for entry in [template, template["apps"][0]]:
                for key in ["localizedSubtitles", "localizedDescriptions"]:
                    for preferred, code in DEVICES.items():
                        with self.subTest(source=template["identifier"], key=key, preferred=preferred):
                            self.assertEqual(languages.localized_value(entry[key], preferred), entry[key][code])

    def test_the_sidestore_source_and_app_share_the_regular_copy(self):
        app = SIDESTORE["apps"][0]
        self.assertEqual(SIDESTORE["localizedSubtitles"], app["localizedSubtitles"])
        self.assertEqual(SIDESTORE["localizedDescriptions"], ALTSTORE["localizedDescriptions"])
        self.assertEqual(app["localizedDescriptions"], ALTSTORE["apps"][0]["localizedDescriptions"])

    def test_every_source_has_the_same_about_and_the_same_app_description(self):
        # Owner decision (copy from the copywriter): the source's About says what the source is,
        # the app's description says what EhPanda does, and every source shows the same two texts in every language.
        about, description = ALTSTORE["localizedDescriptions"], ALTSTORE["apps"][0]["localizedDescriptions"]
        self.assertNotEqual(about, description)
        self.assertTrue(about["en"].startswith("The official source for EhPanda"))
        self.assertTrue(description["en"].startswith("EhPanda is a free, open-source app for E-Hentai"))
        for source in [ALTSTORE, SIDESTORE, BETA, PAL]:
            with self.subTest(source=source["identifier"]):
                self.assertEqual(source["description"], about["en"])
                self.assertEqual(source["localizedDescriptions"], about)
        # The PAL listing's has one paragraph more, in every language: test_the_pal_description_is_the_classic_one...
        for source in [ALTSTORE, SIDESTORE, BETA]:
            with self.subTest(source=source["identifier"]):
                self.assertEqual(source["apps"][0]["localizedDescription"], description["en"])
                self.assertEqual(source["apps"][0]["localizedDescriptions"], description)

    def test_no_description_has_a_link(self):
        # Owner decision: no external links in AltStore's description fields.
        # One exception: the address RATING_HELP_ADDRESS in the rating help line of the AltStore PAL listing, in this
        # one paragraph and nowhere else. The tests below the next one show that the exception is that narrow.
        for source in [ALTSTORE, SIDESTORE, BETA, PAL, PUBLISHED_PAL]:
            with self.subTest(source=source["identifier"], published=source is PUBLISHED_PAL):
                self.assertEqual(links_in_descriptions(source), [])

    def test_the_one_link_exception_is_the_rating_help_line_with_exactly_its_address(self):
        # The exception allows RATING_HELP_ADDRESS in the AltStore PAL listing's rating help line, so each language's
        # line has that address once and no other link, and the exception sees all of them.
        for code, line in PAL_RATING_HELP.items():
            with self.subTest(language=code):
                self.assertEqual(line.count(RATING_HELP_ADDRESS), 1)
                self.assertEqual(A_LINK.findall(line.replace(RATING_HELP_ADDRESS, "")), [])
                self.assertTrue(A_LINK.search(line))
        for source in [PAL, PUBLISHED_PAL]:
            with self.subTest(published=source is PUBLISHED_PAL):
                texts = dict(source_texts(source))
                bundle = source["apps"][0]["bundleIdentifier"]
                self.assertEqual({where for where in texts if rating_help_allowed_at(source, where)},
                                 {f"{bundle}.localizedDescription"} |
                                 {f"{bundle}.localizedDescriptions.{code}" for code in PAL_RATING_HELP})
                for where in texts:
                    allowed = rating_help_allowed_at(source, where)
                    if allowed:
                        self.assertIn(allowed, texts[where].split("\n\n"))
                self.assertEqual({where for where, text in texts.items() if RATING_HELP_ADDRESS in text},
                                 {where for where in texts if rating_help_allowed_at(source, where)})

    # The next four tests are mutation tests of the exception to test_no_description_has_a_link (the address in this
    # one paragraph of the AltStore PAL listing only; every other description has no link). Each takes a copy of a
    # source with one change that the exception must not let through.
    def test_another_address_in_the_pal_rating_help_line_is_reported(self):
        for source in [PAL, PUBLISHED_PAL]:
            self.assertEqual(links_in_descriptions(source), [])
        for new in ["https://example.com/download/#rating-error", "https://ehpanda.app/", "https://example.com",
                    "www.example.com", "ehpanda.app/download/#rating-error", "https://github.com/EhPanda-Team/EhPanda",
                    RATING_HELP_ADDRESS + " https://example.com", "https://example.com " + RATING_HELP_ADDRESS]:
            for source in [PAL, PUBLISHED_PAL]:
                with self.subTest(address=new, published=source is PUBLISHED_PAL):
                    mutated = in_the_descriptions(source, text_replaced(RATING_HELP_ADDRESS, new))
                    self.assertNotEqual(links_in_descriptions(mutated), [])
                    for code in PAL_RATING_HELP:
                        mutated = in_the_descriptions(source, text_replaced(RATING_HELP_ADDRESS, new), [code])
                        self.assertNotEqual(links_in_descriptions(mutated), [], code)

    def test_the_pal_rating_help_line_with_its_address_changed_by_one_character_is_reported(self):
        for new in ["https://ehpanda.app/download/#rating-errors", "https://ehpanda.app/download/#rating-erro",
                    "https://ehpanda.app/download/#rating-erroR", "https://ehpanda.app/download/#Rating-error",
                    "https://ehpanda.app/download/rating-error", "https://ehpanda.app/downloads/#rating-error",
                    "https://ehpanda.app/download#rating-error", "https://ehpanda.app/download/#rating-error/",
                    "https://ehpanda.app/download/#rating-error.", "https://ehpanda.app/download/#rating-error ",
                    "http://ehpanda.app/download/#rating-error", "https://ehpanda.app/download/ #rating-error",
                    "https://ehpanda.ap/download/#rating-error", "https://ehpanda.pp/download/#rating-error",
                    "https://ehpandaa.app/download/#rating-error", "https://ehpanda.app/Download/#rating-error"]:
            self.assertTrue(one_character_apart(new, RATING_HELP_ADDRESS), new)
            for source in [PAL, PUBLISHED_PAL]:
                with self.subTest(address=new, published=source is PUBLISHED_PAL):
                    mutated = in_the_descriptions(source, text_replaced(RATING_HELP_ADDRESS, new))
                    self.assertNotEqual(links_in_descriptions(mutated), [])
                    for code in PAL_RATING_HELP:
                        mutated = in_the_descriptions(source, text_replaced(RATING_HELP_ADDRESS, new), [code])
                        self.assertNotEqual(links_in_descriptions(mutated), [], code)
        # The paragraph itself changed (a word added, a character dropped, joined to a neighbour): it is not the whole
        # paragraph any more, so its link is reported.
        for name, change in {
            "a word added": lambda text, code: replaced(
                text, PAL_RATING_HELP[code], PAL_RATING_HELP[code] + " Thanks."),
            "a character dropped": lambda text, code: replaced(
                text, PAL_RATING_HELP[code], PAL_RATING_HELP[code][:-1]),
            "joined to the disclaimer": lambda text, code: replaced(
                text, PAL_RATING_HELP[code] + "\n\n", PAL_RATING_HELP[code] + " "),
            "joined to the paragraph before": lambda text, code: replaced(
                text, "\n\n" + PAL_RATING_HELP[code], " " + PAL_RATING_HELP[code]),
        }.items():
            with self.subTest(name):
                self.assertNotEqual(links_in_descriptions(in_the_descriptions(PAL, change)), [])
                for code in PAL_RATING_HELP:
                    self.assertNotEqual(links_in_descriptions(in_the_descriptions(PAL, change, [code])), [], code)

    def test_a_second_link_in_the_pal_description_is_reported(self):
        address, help_line = RATING_HELP_ADDRESS, PAL_RATING_HELP
        for name, change in {
            "another address in the first paragraph": lambda text, _code: text.replace(
                "\n\n", " See https://example.com.\n\n", 1),
            "a bare domain in the first paragraph": lambda text, _code: text.replace(
                "\n\n", " See example.com.\n\n", 1),
            "the same address in the first paragraph": lambda text, _code: text.replace(
                "\n\n", " " + address + "\n\n", 1),
            "the same address in the disclaimer": lambda text, _code: text + " " + address,
            "another address in a paragraph after the help line": lambda text, code: replaced(
                text, help_line[code], help_line[code] + "\n\nhttps://example.com"),
            "the same address in a paragraph of its own": lambda text, _code: paragraph_after_the_first(
                text, "See " + address),
            "the help line twice": lambda text, code: replaced(
                text, help_line[code], help_line[code] + "\n\n" + help_line[code]),
            "the English help line as well as the language's own": lambda text, _code: paragraph_after_the_first(
                text, help_line["en"]),
        }.items():
            for source in [PAL, PUBLISHED_PAL]:
                with self.subTest(name, published=source is PUBLISHED_PAL):
                    self.assertNotEqual(links_in_descriptions(in_the_descriptions(source, change)), [])
                    for code in PAL_RATING_HELP:
                        mutated = in_the_descriptions(source, change, [code])
                        self.assertNotEqual(links_in_descriptions(mutated), [], code)
        # Each language's line is the exception in its own language only: another language's line is a link.
        for code, other in [("en", "de"), ("de", "en"), ("ko", "ja"), ("zh-Hans", "zh-Hant"), ("ja", "ko")]:
            with self.subTest(language=code, other=other):
                mutated = in_the_descriptions(PAL, text_replaced(help_line[code], help_line[other]), [code])
                self.assertNotEqual(links_in_descriptions(mutated), [])
        # Nor is the About of the AltStore PAL source, the source-level description or its name or subtitle.
        about = copy.deepcopy(PAL)
        about["localizedDescriptions"]["en"] += "\n\n" + help_line["en"]
        self.assertNotEqual(links_in_descriptions(about), [])
        about = copy.deepcopy(PAL)
        about["description"] += "\n\n" + help_line["en"]
        self.assertNotEqual(links_in_descriptions(about), [])

    def test_the_pal_rating_help_line_in_any_other_source_is_reported(self):
        for other in [ALTSTORE, SIDESTORE, BETA]:
            self.assertEqual(links_in_descriptions(other), [])
            for name, change in {
                "before the disclaimer": lambda text, code: "\n\n".join(
                    text.split("\n\n")[:-1] + [PAL_RATING_HELP[code], text.split("\n\n")[-1]]),
                "after the disclaimer": lambda text, code: text + "\n\n" + PAL_RATING_HELP[code],
                "first": lambda text, code: PAL_RATING_HELP[code] + "\n\n" + text,
            }.items():
                with self.subTest(source=other["identifier"], placed=name):
                    self.assertNotEqual(links_in_descriptions(in_the_descriptions(other, change)), [])
                    for code in PAL_RATING_HELP:
                        self.assertNotEqual(links_in_descriptions(in_the_descriptions(other, change, [code])), [], code)
        # The exception goes with the PAL source's identity: the same file under another identity is not the PAL
        # listing.
        for identifier in [ALTSTORE["identifier"], SIDESTORE["identifier"], BETA["identifier"], ""]:
            with self.subTest(identifier=identifier):
                self.assertNotEqual(links_in_descriptions({**PAL, "identifier": identifier}), [])

    def test_the_link_needle_finds_the_line_the_about_draft_had(self):
        for text in ["Questions or problems? Visit github.com/EhPanda-Team/EhPanda.",
                     "ご質問や不具合は github.com/EhPanda-Team/EhPanda まで。",
                     "See https://ehpanda.app", "www.example"]:
            with self.subTest(text=text):
                self.assertTrue(A_LINK.search(text))
        for text in ["Live Text translation.", "E-Hentai", "EhPanda 3.0", "Hath archives and torrents."]:
            with self.subTest(text=text):
                self.assertIsNone(A_LINK.search(text))

    def test_the_beta_template_is_altstore_json_with_only_its_own_identity(self):
        # Owner decision: the beta source mirrors the regular one, every source and app key and value,
        # except what makes it a different app to AltStore. `versions` is left out: the template has none, and the
        # beta workflow adds the builds.
        expected = copy.deepcopy(ALTSTORE)
        # AltStore.json also lists the Vision Pro entry (apps[1]); AltStoreBeta mirrors only the iOS entry.
        expected["apps"] = expected["apps"][:1]
        expected["apps"][0].pop("versions")
        expected.update(name="EhPanda Beta", identifier="app.ehpanda.altstore.beta", featuredApps=["app.ehpanda.beta"])
        expected["apps"][0].update(name="EhPanda Beta", bundleIdentifier="app.ehpanda.beta")
        # `beta: true` is AltStore's isBeta, which shows its beta badge.
        app = {}
        for key, value in expected["apps"][0].items():
            if key == "appPermissions":
                app["beta"] = True
            app[key] = value
        expected["apps"][0] = app
        self.assertEqual(BETA, expected)
        # The same keys in the same order, so a diff of the two files shows only those values.
        self.assertEqual(list(BETA), list(ALTSTORE))
        self.assertEqual(list(BETA["apps"][0]), list(expected["apps"][0]))
        # Nothing but these values differs, whatever the template and AltStore.json hold.
        self.assertEqual(
            {key for key in ALTSTORE if key != "apps" and ALTSTORE[key] != BETA[key]},
            {"name", "identifier", "featuredApps"})
        self.assertEqual(
            {key for key in BETA["apps"][0] if ALTSTORE["apps"][0].get(key) != BETA["apps"][0][key]},
            {"name", "bundleIdentifier", "beta"})

    def test_only_the_beta_app_is_flagged_beta(self):
        # AltStore reads `beta` as isBeta and shows its beta badge; the regular apps are not betas.
        self.assertIs(BETA["apps"][0]["beta"], True)
        for source in [ALTSTORE, SIDESTORE, PAL]:
            with self.subTest(source=source["identifier"]):
                self.assertNotIn("beta", source["apps"][0])

    def test_the_permissions_are_the_ones_of_the_ipa_the_source_installs(self):
        # AltStore refuses an install whose permissions do not match the source's. The Classic, SideStore and beta
        # IPAs are built from this checkout, unsigned and with an empty CODE_SIGN_ENTITLEMENTS (deploy.yml and
        # deploy-beta.yml), so they carry this checkout's usage descriptions (App's and the extension's Info.plist)
        # and the keys of its entitlements file, which is none. Verified on an unsigned archive made with the
        # workflow's flags (codesign: "not signed at all"). The PAL build is signed and its release fills its list.
        privacy = {}
        for name in ["App/Info.plist", "ShareExtension/Info.plist"]:
            with (TOOLS.parent / name).open("rb") as handle:
                privacy.update({key: value for key, value in plistlib.load(handle).items()
                                if key.endswith("UsageDescription")})
        with (TOOLS.parent / "App" / "EhPanda.entitlements").open("rb") as handle:
            entitlements = sorted(plistlib.load(handle))
        self.assertEqual(entitlements, [])
        for source in [ALTSTORE, SIDESTORE, BETA]:
            with self.subTest(source=source["identifier"]):
                self.assertEqual(source["apps"][0]["appPermissions"],
                                 {"entitlements": entitlements, "privacy": privacy})

    def test_no_source_talks_about_apple_ids_or_how_many_apps_altstore_keeps(self):
        # Owner decision: how many apps a free Apple ID can install is AltStore's business, not the source's.
        for source in [ALTSTORE, SIDESTORE, BETA, PAL]:
            for where, text in source_texts(source):
                with self.subTest(source=source["identifier"], where=where):
                    for name, needle in NOT_FOR_A_SOURCE.items():
                        self.assertEqual(needle.findall(text), [], f"{name}: {text}")

    def test_the_needles_find_the_sentences_the_beta_source_used_to_have(self):
        # The old beta copy, in each language: the check above must not pass only because it looks for the wrong thing.
        old = {
            "en": "With a free Apple ID, AltStore can keep only 3 apps at once, including AltStore itself.",
            "de": "Mit einer kostenlosen Apple-ID kann AltStore nur 3 Apps gleichzeitig behalten, "
                  "AltStore selbst mitgezählt.",
            "ja": "無料の Apple ID では、AltStore でインストールしておけるアプリは"
                  " AltStore 自体を含めて同時に 3 つまでです。",
            "ko": "무료 Apple ID로는 AltStore가 AltStore 자체를 포함해 앱을 동시에 3개까지만 유지할 수 있습니다.",
            "zh-Hans": "使用免费 Apple ID 时，AltStore 最多只能同时保留 3 个应用，包括 AltStore 本身。",
            "zh-Hant": "使用免費 Apple ID 時，AltStore 最多只能同時保留 3 個 App，包括 AltStore 本身。",
        }
        for code, text in old.items():
            with self.subTest(code=code):
                for name, needle in NOT_FOR_A_SOURCE.items():
                    if name != "ExHentai":
                        self.assertTrue(needle.search(text), f"{name} is not found in {text}")
        for text in ["for E-Hentai and ExHentai on iPhone", "ExHentai", "Ex-Hentai"]:
            with self.subTest(text=text):
                self.assertTrue(NOT_FOR_A_SOURCE["ExHentai"].search(text))
        clean = "EhPanda 3.0 is rebuilt for iOS 26 with 2 new modes. Toplists · Favorites · E-Hentai · Hath Archives"
        for name, needle in NOT_FOR_A_SOURCE.items():
            self.assertIsNone(needle.search(clean), name)

    def test_every_app_shows_the_seven_iphone_and_four_ipad_screenshots(self):
        # Owner decision: the same screenshots, in this order, for the regular, the beta and the PAL app
        # (20-10, closed with this set). Owner decision: the iPad set is listed too.
        iphone = [{"imageURL": f"{languages.ASSETS_URL}app-marketplace/iphone/{name}.png",
                   "width": 1260, "height": 2730}
                  for name in SCREENSHOT_NAMES]
        ipad = [{"imageURL": f"{languages.ASSETS_URL}app-marketplace/ipad/{name}.png", "width": 2752, "height": 2064}
                for name in IPAD_SCREENSHOT_NAMES]
        for source in [ALTSTORE, ALTSTORE_BETA, SIDESTORE, BETA, PAL]:
            with self.subTest(source=source["identifier"]):
                self.assertEqual(source["apps"][0]["screenshots"], {"iphone": iphone, "ipad": ipad})

    def test_every_source_and_app_uses_the_icon_in_the_assets_repository(self):
        # The icon is served from the assets repository (owner decision): the app repository's main branch has no icon
        # file to link to. Source and app have the same one.
        for source in [ALTSTORE, SIDESTORE, BETA, PAL]:
            for entry in [source, source["apps"][0]]:
                with self.subTest(source=source["identifier"]):
                    self.assertEqual(entry["iconURL"], ICON_URL)

    def test_every_source_shows_the_same_banner_from_the_assets_repository(self):
        # Owner decision: one banner, AltStore's 3:2 source header, shared by every source.
        for source in [ALTSTORE, SIDESTORE, BETA, PAL]:
            with self.subTest(source=source["identifier"]):
                self.assertEqual(source["headerURL"], HEADER_URL)
                self.assertNotIn("headerURL", source["apps"][0])

    def test_the_banner_is_3_by_2(self):
        assets = assets_checkout()
        if assets is None:
            self.skipTest("no checkout of the assets repository")
        header = (assets / "app-marketplace" / "header.png").read_bytes()
        self.assertEqual(header[:8], b"\x89PNG\r\n\x1a\n")
        width, height = int.from_bytes(header[16:20], "big"), int.from_bytes(header[20:24], "big")
        self.assertEqual(width * 2, height * 3)

    def test_the_icon_and_the_screenshots_are_in_the_assets_repository(self):
        assets = assets_checkout()
        if assets is None:
            self.skipTest("no checkout of the assets repository")
        self.assertTrue((assets / "app-marketplace" / "icon.png").is_file())
        self.assertTrue((assets / "app-marketplace" / "header.png").is_file())
        for source in [ALTSTORE, SIDESTORE, BETA, PAL]:
            with self.subTest(source=source["identifier"]):
                problems = languages.check_source(source, versions_required=False, assets_dir=assets)
                self.assertEqual([problem for problem in problems
                                  if "screenshots" in problem or "iconURL" in problem or "headerURL" in problem], [])

    def test_screenshots_altstore_cannot_read_are_reported(self):
        good = {"imageURL": f"{languages.ASSETS_URL}app-marketplace/iphone/01-home.png", "width": 1260, "height": 2730}
        cases = {
            "not an object": [good],
            "unknown devices": {"iphone": [good], "watch": [good]},
            "not a non-empty list": {"iphone": []},
            "exactly imageURL, width and height": {"iphone": [good["imageURL"]]},
            "is not an https URL": {"iphone": [dict(good, imageURL="http://example.com/a.png")]},
            "width 1260.0 is not a whole number": {"iphone": [dict(good, width=1260.0)]},
            "height 40000 is not a whole number": {"iphone": [dict(good, height=40000)]},
            "width True is not a whole number": {"iphone": [dict(good, width=True)]},
            "lists an image twice": {"iphone": [good, good]},
            # Owner decision: AltStore rounds only a 9:19.5 iPhone screenshot; the shots as taken miss it by 0.00101.
            "1260 x 2736 is not 9:19.5, so AltStore shows square corners": {"iphone": [dict(good, height=2736)]},
        }
        for message, screenshots in cases.items():
            with self.subTest(message=message):
                app = dict(SIDESTORE["apps"][0], screenshots=screenshots)
                problems = languages.check_source(dict(SIDESTORE, apps=[app]), versions_required=False)
                self.assertTrue(any(message in problem for problem in problems), problems)

    def test_a_screenshot_missing_from_the_assets_repository_is_reported(self):
        assets = pathlib.Path(self.id())  # a folder that does not exist
        problems = languages.check_source(SIDESTORE, versions_required=False, assets_dir=assets)
        missing = [problem for problem in problems if "is not in the assets repository" in problem]
        self.assertEqual(len([problem for problem in missing if "screenshots" in problem]), 11)
        # The source's icon and the app's.
        self.assertEqual(len([problem for problem in missing if "iconURL app-marketplace/icon.png" in problem]), 2)
        # The source's banner.
        self.assertEqual(len([problem for problem in missing if "headerURL app-marketplace/header.png" in problem]), 1)
        self.assertEqual(len(missing), 14)

    def test_a_screenshot_whose_file_is_not_its_listed_size_is_reported(self):
        assets = assets_checkout()
        if assets is None:
            self.skipTest("no checkout of the assets repository")
        shot = {"imageURL": f"{languages.ASSETS_URL}app-marketplace/iphone/01-home.png", "width": 630, "height": 1365}
        app = dict(SIDESTORE["apps"][0], screenshots={"iphone": [shot]})
        problems = languages.check_source(dict(SIDESTORE, apps=[app]), versions_required=False, assets_dir=assets)
        self.assertEqual([problem for problem in problems if "screenshots" in problem],
                         [next(problem for problem in problems if problem.endswith(
                             "screenshots.iphone[0]: app-marketplace/iphone/01-home.png is not a 630 x 1365 PNG"))])

    def test_the_beta_names_are_not_translated(self):
        self.assertEqual(BETA["name"], "EhPanda Beta")
        self.assertEqual(BETA["apps"][0]["name"], "EhPanda Beta")



# The fields the PAL template may not share with AltStore.json (CONTEXT developer defaults): its own
# identity and featured app, the marketplace bundle ID and marketplaceID, and permissions read from the
# signed build. The screenshots are shared: 20-10 closed with the owner's seven.
PAL_SOURCE_OWN = {"identifier", "featuredApps"}
PAL_APP_OWN = {"bundleIdentifier", "marketplaceID", "appPermissions", "versions"}
# The description is shared too, except for one paragraph: see PAL_RATING_HELP and description_problem.
PAL_APP_DESCRIPTION = {"localizedDescription", "localizedDescriptions"}
# The one paragraph the PAL listing has on top of the Classic description: what to do when the install is refused
# because of the device's age-rating restriction. The error only exists on AltStore PAL, so only the PAL source
# carries it. The delivered text, byte for byte. It is the one description with a link: see RATING_HELP_ADDRESS.
PAL_RATING_HELP = {
    "en": "If EhPanda won't install and shows \"rating that exceeds this device's restrictions\", "
          "see https://ehpanda.app/download/#rating-error for steps to fix it.",
    "de": "Scheitert die Installation mit der Meldung „rating that exceeds this device's restrictions“? "
          "Wie du das behebst, steht hier: https://ehpanda.app/download/#rating-error",
    "ja": "インストール時に「rating that exceeds this device's restrictions」という年齢制限のエラーが"
          "表示される場合は、https://ehpanda.app/download/#rating-error で解決手順を確認できます。",
    "ko": "설치 중 연령 등급 제한 오류(‘rating that exceeds this device's restrictions’)가 표시되면 "
          "다음 페이지에서 해결 방법을 확인할 수 있습니다: https://ehpanda.app/download/#rating-error",
    "zh-Hans": "如果安装时提示年龄分级限制（“rating that exceeds this device's restrictions”），"
               "请前往 https://ehpanda.app/download/#rating-error 查看解决步骤。",
    "zh-Hant": "如果安裝時出現分級限制錯誤「rating that exceeds this device's restrictions」，"
               "請前往 https://ehpanda.app/download/#rating-error 查看解決步驟。",
}
FILTER = TOOLS / "altstore-add-version.jq"
PAL_ASSETS = json.loads((TOOLS / "tests" / "fixtures" / "pal-release-assets.json").read_text(encoding="utf-8"))


def description_problem(pal_text, classic_text, help_line):
    """What is wrong with a PAL description, or None. It is the Classic one plus `help_line` as one standalone
    paragraph, directly before the last paragraph (the E-Hentai disclaimer), and nothing else differs."""
    paragraphs = classic_text.split("\n\n")
    expected = "\n\n".join(paragraphs[:-1] + [help_line, paragraphs[-1]])
    if pal_text == expected:
        return None
    found = pal_text.split("\n\n")
    if help_line not in found:
        return f"the rating help line is missing (or is not a paragraph of its own): {help_line!r}"
    if found.count(help_line) > 1:
        return "the rating help line is there more than once"
    if found.index(help_line) != len(found) - 2:
        return (f"the rating help line is paragraph {found.index(help_line) + 1} of {len(found)}, not the one "
                f"directly before the last paragraph, {paragraphs[-1]!r}")
    without = "\n\n".join(paragraph for paragraph in found if paragraph != help_line)
    return f"the rest of the description is not the Classic one: {without!r} != {classic_text!r}"


def pal_release(source, marketplace_id="6740000001", version="3.0.0", build="159"):
    """`source` with a release of the fixture ADP added by the filter, as 20-05's publish job will."""
    prefix = "EhPanda-AltStorePAL-"
    urls = {}
    for asset in PAL_ASSETS:
        if asset["name"].startswith(prefix):
            name = asset["name"][len(prefix):]
            # Each release has its own tag in the asset URLs.
            urls[name.rsplit(".", 1)[0] if "." in name else name] = \
                asset["browser_download_url"].replace("/3.0.0/", f"/{version}/")
    variant = next(a for a in PAL_ASSETS if a["name"].startswith(prefix) and a["name"].endswith(".ipa"))
    result = subprocess.run(
        ["jq", "--arg", "bundleIdentifier", "app.ehpanda.store", "--arg", "version", version,
         "--arg", "buildVersion", build, "--arg", "marketingVersion", version, "--arg", "date",
         "2026-11-09T00:00:00Z", "--arg", "localizedDescription", "Notes.",
         "--argjson", "localizedDescriptions", json.dumps({"en": "Notes.", "de": "Notizen."}),
         "--arg", "downloadURL", urls["manifest"], "--arg", "minOSVersion", "27.0",
         "--argjson", "size", str(variant["size"]), "--argjson", "privacy", "{}",
         "--argjson", "releaseVersions", "null", "--argjson", "assetURLs", json.dumps(urls),
         "--argjson", "entitlements", json.dumps(["application-identifier", "keychain-access-groups"]),
         "--arg", "marketplaceID", marketplace_id, "-f", str(FILTER)],
        input=json.dumps(source), capture_output=True, text=True, encoding="utf-8", check=True)
    return json.loads(result.stdout)


class PALTemplateTests(unittest.TestCase):
    def test_the_pal_template_is_the_marketplace_app_with_no_versions(self):
        app = PAL["apps"][0]
        self.assertEqual(PAL["identifier"], "app.ehpanda.altstore.pal")
        self.assertIs(PAL["nsfw"], True)
        self.assertEqual(PAL["featuredApps"], ["app.ehpanda.store"])
        self.assertEqual(app["bundleIdentifier"], "app.ehpanda.store")
        self.assertEqual(app["marketplaceID"], "")
        self.assertEqual(app["developerName"], "EhPanda Team")  # D-24
        self.assertEqual(app["appPermissions"], {"entitlements": [], "privacy": {}})
        self.assertEqual(app.get("versions", []), [])

    def test_the_published_pal_source_is_the_template_plus_what_a_publish_fills_in(self):
        # The first AltStorePAL.json (3.0.0) was made by hand from the real ADP, with the publish filter and the
        # entitlements of the signed build-163 archive, because the ADP's variants are encrypted.
        published = json.loads((TOOLS.parent / "AltStorePAL.json").read_text(encoding="utf-8"))
        self.assertEqual(languages.check_source(published, pal=True), [])
        self.assertEqual({k: v for k, v in published.items() if k != "apps"},
                         {k: v for k, v in PAL.items() if k != "apps"})
        filled = {"marketplaceID", "appPermissions", "versions"}
        self.assertEqual({k: v for k, v in published["apps"][0].items() if k not in filled},
                         {k: v for k, v in PAL["apps"][0].items() if k not in filled})

    def test_the_pal_template_has_the_classic_metadata(self):
        # D-16: the website's copy, https://ehpanda.app and #557F72, as AltStore.json has them.
        self.assertEqual({k: v for k, v in PAL.items() if k not in PAL_SOURCE_OWN | {"apps"}},
                         {k: v for k, v in ALTSTORE.items() if k not in PAL_SOURCE_OWN | {"apps"}})
        self.assertEqual({k: v for k, v in PAL["apps"][0].items() if k not in PAL_APP_OWN | PAL_APP_DESCRIPTION},
                         {k: v for k, v in ALTSTORE["apps"][0].items() if k not in PAL_APP_OWN | PAL_APP_DESCRIPTION})

    def test_the_pal_description_is_the_classic_one_plus_the_rating_help_line(self):
        # Only AltStore PAL refuses an install for the device's age-rating restriction, so only its listing says what
        # to do. In every language the help line is one paragraph of its own, directly before the E-Hentai disclaimer.
        pal, classic = PAL["apps"][0], ALTSTORE["apps"][0]
        self.assertEqual(list(pal["localizedDescriptions"]), list(classic["localizedDescriptions"]))
        self.assertEqual(list(PAL_RATING_HELP), list(classic["localizedDescriptions"]))
        self.assertEqual(pal["localizedDescription"], pal["localizedDescriptions"]["en"])
        for code, help_line in PAL_RATING_HELP.items():
            with self.subTest(language=code):
                self.assertIsNone(description_problem(
                    pal["localizedDescriptions"][code], classic["localizedDescriptions"][code], help_line))
        with self.subTest(language="the plain localizedDescription"):
            self.assertIsNone(description_problem(
                pal["localizedDescription"], classic["localizedDescription"], PAL_RATING_HELP["en"]))

    def test_a_pal_description_that_is_not_the_classic_one_plus_the_help_line_is_reported(self):
        classic = ALTSTORE["apps"][0]["localizedDescriptions"]["en"]
        help_line = PAL_RATING_HELP["en"]
        paragraphs = classic.split("\n\n")
        good = "\n\n".join(paragraphs[:-1] + [help_line, paragraphs[-1]])
        self.assertIsNone(description_problem(good, classic, help_line))
        missing = "the rating help line is missing"
        rest = "the rest of the description is not the Classic one"
        cases = [
            ("no help line", missing, classic),
            ("help line joined to the disclaimer", missing,
             "\n\n".join(paragraphs[:-1] + [help_line + " " + paragraphs[-1]])),
            ("help line in the disclaimer's paragraph", missing, good.replace("\n\n" + help_line, " " + help_line)),
            ("help line reworded", missing, good.replace(help_line, help_line + "!")),
            ("help line second", "is paragraph 2 of 6", "\n\n".join(paragraphs[:1] + [help_line] + paragraphs[1:])),
            ("help line first", "is paragraph 1 of 6", "\n\n".join([help_line] + paragraphs)),
            ("help line after the disclaimer", "is paragraph 6 of 6", "\n\n".join(paragraphs + [help_line])),
            ("help line twice", "more than once",
             "\n\n".join(paragraphs[:-1] + [help_line, help_line, paragraphs[-1]])),
            ("a word of the rest changed", rest, good.replace("free, open-source", "free")),
            ("a paragraph added before the help line", rest, "One more paragraph.\n\n" + good),
            ("a paragraph added after the help line", "is paragraph 5 of 7",
             good.replace(paragraphs[-1], "One more paragraph.\n\n" + paragraphs[-1])),
            ("a paragraph of the rest dropped", rest, good.replace(paragraphs[1] + "\n\n", "")),
        ]
        for name, message, text in cases:
            with self.subTest(name):
                self.assertIn(message, description_problem(text, classic, help_line) or "")

    def test_the_pal_template_keeps_the_sidestore_field_order(self):
        self.assertEqual([k for k in PAL if k != "apps"], [k for k in SIDESTORE if k != "apps"])
        self.assertEqual([k for k in PAL["apps"][0] if k != "marketplaceID"],
                         list(SIDESTORE["apps"][0]))

    def test_the_template_alone_is_not_a_publishable_pal_source(self):
        problems = languages.check_source(PAL, pal=True)
        self.assertTrue(any("no versions" in problem for problem in problems), problems)
        self.assertTrue(any("marketplaceID" in problem for problem in problems), problems)

    @unittest.skipUnless(shutil.which("jq"), "jq is not installed")
    def test_the_template_with_a_release_is_a_pal_source(self):
        source = pal_release(PAL)
        self.assertEqual(languages.check_source(source, pal=True), [])
        self.assertEqual(source["apps"][0]["appPermissions"]["entitlements"], ["keychain-access-groups"])
        # A second release keeps the first (history).
        later = pal_release(source, version="3.0.1", build="160")
        self.assertEqual(languages.check_source(later, pal=True), [])
        self.assertEqual(len(later["apps"][0]["versions"]), 2)

    @unittest.skipUnless(shutil.which("jq"), "jq is not installed")
    def test_a_pal_source_that_altstore_pal_would_refuse_is_reported(self):
        good = pal_release(PAL)

        def mutated(change):
            source = copy.deepcopy(good)
            change(source, source["apps"][0], source["apps"][0]["versions"][0])
            return languages.check_source(source, pal=True)

        cases = {
            "has a sha256": lambda _s, _a, v: v.update(sha256="ff"),
            "no marketplaceID": lambda _s, a, _v: a.pop("marketplaceID"),
            "marketplaceID '' is not": lambda _s, a, _v: a.update(marketplaceID=""),
            "marketplaceID 'abc' is not": lambda _s, a, _v: a.update(marketplaceID="abc"),
            "nsfw is not true": lambda s, _a, _v: s.update(nsfw=False),
            "no assetURLs": lambda _s, _a, v: v.pop("assetURLs"),
            "downloadURL is not assetURLs.manifest": lambda _s, _a, v: v.update(
                downloadURL=v["assetURLs"]["signature"]),
            "assetURLs has no manifest": lambda _s, _a, v: v["assetURLs"].pop("manifest"),
            "assetURLs.signature is not an https URL": lambda _s, _a, v: v["assetURLs"].update(signature="http://x/s"),
            "size 0 is not": lambda _s, _a, v: v.update(size=0),
            "size True is not": lambda _s, _a, v: v.update(size=True),
            "no downloadURL": lambda _s, _a, v: v.pop("downloadURL"),
        }
        for message, change in cases.items():
            with self.subTest(message=message):
                problems = mutated(change)
                self.assertTrue(any(message in problem for problem in problems), problems)

    @unittest.skipUnless(shutil.which("jq"), "jq is not installed")
    def test_without_pal_the_checks_are_unchanged(self):
        # SideStore refuses a marketplaceID, and a Classic entry needs its sha256.
        problems = languages.check_source(pal_release(PAL))
        self.assertTrue(any("has a marketplaceID, which SideStore refuses" in problem for problem in problems))
        self.assertTrue(any("no sha256" in problem for problem in problems), problems)
        for template in [SIDESTORE, BETA]:
            with self.subTest(source=template["identifier"]):
                self.assertTrue(any("marketplaceID" in problem
                                    for problem in languages.check_source(template, versions_required=False, pal=True)))


if __name__ == "__main__":
    unittest.main()
