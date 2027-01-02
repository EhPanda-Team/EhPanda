"""AltStore.json as AltStore and SideStore read it (owner decision; copy from the copywriter)."""

import json
import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

import altstore_languages as languages

TOOLS = pathlib.Path(__file__).resolve().parents[1]

ALTSTORE = json.loads((TOOLS.parent / "AltStore.json").read_text(encoding="utf-8"))
APP = ALTSTORE["apps"][0]
VISIONOS_APP = ALTSTORE["apps"][1]

# A device's preferred languages as iOS reports them, and the text each should get.
DEVICES = {
    ("en-US",): "en",
    ("de-DE",): "de",
    ("de-AT", "en-US"): "de",
    ("ja-JP",): "ja",
    ("ko-KR",): "ko",
    ("zh-Hans-CN",): "zh-Hans",
    ("zh-Hant-TW",): "zh-Hant",
    ("zh-Hant-HK",): "zh-Hant",
    ("en-GB", "ja-JP"): "en",
}


class AltStoreJsonTests(unittest.TestCase):
    def test_altstore_and_sidestore_can_read_it(self):
        # The iOS app has versions; the Vision Pro entry starts with versions: [] until the first release.
        self.assertEqual(languages.check_source({**ALTSTORE, "apps": [APP]}), [])
        self.assertEqual(languages.check_source(ALTSTORE, versions_required=bool(VISIONOS_APP.get("versions"))), [])

    def test_each_device_gets_its_language(self):
        for entry, key in [(ALTSTORE, "localizedSubtitles"), (ALTSTORE, "localizedDescriptions"),
                           (APP, "localizedSubtitles"), (APP, "localizedDescriptions"),
                           (VISIONOS_APP, "localizedSubtitles"), (VISIONOS_APP, "localizedDescriptions")]:
            for preferred, code in DEVICES.items():
                with self.subTest(key=key, preferred=preferred):
                    self.assertEqual(languages.localized_value(entry[key], preferred), entry[key][code])

    def test_a_language_ehpanda_does_not_have_falls_back_to_english(self):
        # AltStore finds no key, so it reads the plain field, which is English.
        self.assertIsNone(languages.localized_value(APP["localizedDescriptions"], ["fr-FR"]))
        # Checked against the English entry, not a fixed text, so the copy can change.
        self.assertEqual(APP["localizedDescription"], APP["localizedDescriptions"]["en"])

    def test_the_source_and_the_app_share_their_subtitle_and_each_has_its_own_description(self):
        # Owner decision: the source's About says what the source is, the app's description what EhPanda
        # does (test_source_templates checks the texts). Both come in the same languages, English in the plain field.
        self.assertEqual(ALTSTORE["localizedSubtitles"], APP["localizedSubtitles"])
        self.assertEqual(list(ALTSTORE["localizedDescriptions"]), list(APP["localizedDescriptions"]))
        for code in APP["localizedDescriptions"]:
            with self.subTest(code=code):
                self.assertNotEqual(ALTSTORE["localizedDescriptions"][code], APP["localizedDescriptions"][code])
        self.assertEqual(ALTSTORE["description"], ALTSTORE["localizedDescriptions"]["en"])

    def test_old_split_versions_fall_back_to_english_for_missing_languages(self):
        version = next(item for item in APP["versions"] if item["version"] == "2.7.9")
        self.assertIsNone(languages.localized_value(version["localizedDescriptions"], ["ko-KR"]))
        self.assertEqual(languages.localized_value(version["localizedDescriptions"], ["zh-Hant-TW"]),
                         version["localizedDescriptions"]["zh-Hant"])

    def test_visionos_entry_is_unmistakably_vision_pro_only_and_leaves_ios_untouched(self):
        self.assertEqual(len(ALTSTORE["apps"]), 2)
        self.assertEqual(ALTSTORE["featuredApps"], ["app.ehpanda"])
        self.assertEqual(APP["bundleIdentifier"], "app.ehpanda")
        self.assertEqual(APP["name"], "EhPanda")
        self.assertIn("iPhone and iPad", APP["subtitle"])

        self.assertEqual(VISIONOS_APP["bundleIdentifier"], "app.ehpanda.visionos")
        self.assertEqual(VISIONOS_APP["name"], "EhPanda (Vision Pro)")
        self.assertEqual(list(VISIONOS_APP["localizedSubtitles"]), languages.CODES)
        self.assertEqual(list(VISIONOS_APP["localizedDescriptions"]), languages.CODES)
        self.assertEqual(VISIONOS_APP["subtitle"], VISIONOS_APP["localizedSubtitles"]["en"])
        self.assertEqual(VISIONOS_APP["localizedDescription"], VISIONOS_APP["localizedDescriptions"]["en"])
        self.assertNotIn("beta", VISIONOS_APP)

        # Must clearly indicate Apple Vision Pro only across all 6 shipped locales.
        for code in languages.CODES:
            with self.subTest(locale=code):
                self.assertIn("Vision Pro", VISIONOS_APP["localizedSubtitles"][code])
                self.assertIn("Vision Pro", VISIONOS_APP["localizedDescriptions"][code])

        # Must not claim iOS-only features (Live Text translation or background downloads).
        all_vision_text = "\n".join([
            VISIONOS_APP["subtitle"],
            VISIONOS_APP["localizedDescription"],
            *VISIONOS_APP["localizedSubtitles"].values(),
            *VISIONOS_APP["localizedDescriptions"].values(),
        ])
        for forbidden in ("Live Text", "ライブテキスト", "라이브 텍스트", "实况文本", "原況文字",
                          "in the background", "im Hintergrund", "バックグラウンド", "백그라운드", "后台", "背景"):
            self.assertNotIn(forbidden, all_vision_text)

    @unittest.skipUnless(shutil.which("jq"), "jq is not installed")
    def test_check_build_number_scans_all_entries_including_visionos(self):
        script = str(TOOLS / "check-build-number.sh")
        altstore_json = str(TOOLS.parent / "AltStore.json")
        highest_ios = max(int(v["buildVersion"]) for v in APP["versions"])

        ok = subprocess.run(["bash", script, str(highest_ios + 1), altstore_json],
                            capture_output=True, text=True, encoding="utf-8")
        self.assertEqual(ok.returncode, 0, ok.stderr)

        with tempfile.TemporaryDirectory() as tmp:
            seeded = json.loads(json.dumps(ALTSTORE))
            seeded["apps"][1]["versions"] = [{
                "version": "9.9.9",
                "buildVersion": str(highest_ios + 10),
                "date": "2027-01-01T00:00:00Z",
                "localizedDescription": "Notes.",
                "downloadURL": "https://example.com/EhPanda-VisionOS.ipa",
                "size": 100,
                "sha256": "ff" * 32,
                "minOSVersion": "27.0",
            }]
            seeded_path = pathlib.Path(tmp) / "AltStore.json"
            seeded_path.write_text(json.dumps(seeded), encoding="utf-8")

            rejected = subprocess.run(["bash", script, str(highest_ios + 5), str(seeded_path)],
                                      capture_output=True, text=True, encoding="utf-8")
            self.assertNotEqual(rejected.returncode, 0)
            self.assertIn(str(highest_ios + 10), rejected.stdout + rejected.stderr)


if __name__ == "__main__":
    unittest.main()
