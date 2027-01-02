"""Unit tests for actions-tool/appcast.py."""

import base64
import json
import pathlib
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

import appcast

TOOLS = pathlib.Path(__file__).resolve().parents[1]
FIXTURE_NOTES = TOOLS / "tests" / "fixtures" / "release-notes" / "9.9.9.md"
VALID_SIG = base64.b64encode(b"valid-eddsa-signature-bytes").decode("ascii")


class AppcastUpdateAndValidationTests(unittest.TestCase):
    def test_create_new_appcast_and_prepend_next_release_in_descending_order(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            out = root / "appcast.xml"

            rc = appcast.main([
                "update",
                "--output",
                str(out),
                "--version",
                "3.2.0",
                "--build",
                "173",
                "--length",
                "12345678",
                "--notes",
                str(FIXTURE_NOTES),
                "--ed-signature",
                VALID_SIG,
                "--pub-date",
                "Fri, 01 Jan 2027 12:00:00 GMT",
            ])
            self.assertEqual(rc, 0)
            items = appcast.validate_appcast_file(out)
            self.assertEqual(len(items), 1)
            self.assertEqual(items[0].short_version, "3.2.0")
            self.assertEqual(items[0].build, 173)
            self.assertEqual(items[0].min_system_version, "27.0")
            self.assertEqual(
                items[0].enclosure_url,
                "https://github.com/EhPanda-Team/EhPanda/releases/download/3.2.0/EhPanda-3.2.0.dmg",
            )
            self.assertEqual(set(items[0].localized_descriptions), {"en", "de", "ja", "ko", "zh-Hans", "zh-Hant"})

            # Check build rejects <= 173 and accepts 174
            self.assertEqual(appcast.main(["check-build", "173", str(out)]), 1)
            self.assertEqual(appcast.main(["check-build", "172", str(out)]), 1)
            self.assertEqual(appcast.main(["check-build", "174", str(out)]), 0)

            # Rejects duplicate/lower build on update
            self.assertEqual(
                appcast.main([
                    "update",
                    "--appcast",
                    str(out),
                    "--output",
                    str(out),
                    "--version",
                    "3.2.1",
                    "--build",
                    "173",
                    "--length",
                    "12345678",
                    "--notes",
                    str(FIXTURE_NOTES),
                    "--ed-signature",
                    VALID_SIG,
                ]),
                1,
            )

            # Prepending 3.2.1 (174) preserves 3.2.0 (173) in descending order
            rc2 = appcast.main([
                "update",
                "--appcast",
                str(out),
                "--output",
                str(out),
                "--version",
                "3.2.1",
                "--build",
                "174",
                "--length",
                "23456789",
                "--notes",
                str(FIXTURE_NOTES),
                "--ed-signature",
                VALID_SIG,
                "--pub-date",
                "Sat, 02 Jan 2027 12:00:00 GMT",
            ])
            self.assertEqual(rc2, 0)
            items2 = appcast.validate_appcast_file(out)
            self.assertEqual([(i.short_version, i.build) for i in items2], [("3.2.1", 174), ("3.2.0", 173)])
            ET.parse(out)

    def test_dry_run_placeholder_requires_allow_placeholder(self):
        with tempfile.TemporaryDirectory() as directory:
            out = pathlib.Path(directory) / "appcast.xml"
            rc = appcast.main([
                "update",
                "--output",
                str(out),
                "--version",
                "3.2.0",
                "--build",
                "173",
                "--length",
                "1024",
                "--notes",
                str(FIXTURE_NOTES),
                "--dry-run",
            ])
            self.assertEqual(rc, 0)
            self.assertEqual(appcast.main(["validate", str(out)]), 1)
            self.assertEqual(appcast.main(["validate", str(out), "--allow-placeholder"]), 0)

    def test_validate_catches_bad_locale_version_url_and_signature(self):
        with tempfile.TemporaryDirectory() as directory:
            out = pathlib.Path(directory) / "appcast.xml"
            appcast.main([
                "update",
                "--output",
                str(out),
                "--version",
                "3.2.0",
                "--build",
                "173",
                "--length",
                "1024",
                "--notes",
                str(FIXTURE_NOTES),
                "--ed-signature",
                VALID_SIG,
            ])
            baseline = out.read_text(encoding="utf-8")

            cases = (
                (baseline.replace('<description xml:lang="ko">', '<description xml:lang="fr">'), "xml:lang=\"ko\""),
                (baseline.replace("<sparkle:minimumSystemVersion>27.0", "<sparkle:minimumSystemVersion>15.0"), "27.0"),
                (baseline.replace("https://github.com/", "http://github.com/"), "Invalid enclosure URL"),
                (baseline.replace(VALID_SIG, "not-valid-base64!!!"), "Invalid base64"),
            )
            for mutated, pattern in cases:
                with self.subTest(pattern=pattern):
                    bad_file = pathlib.Path(directory) / "bad.xml"
                    bad_file.write_text(mutated, encoding="utf-8")
                    with self.assertRaisesRegex(appcast.AppcastError, pattern):
                        appcast.validate_appcast_file(bad_file)


class AppcastSignTests(unittest.TestCase):
    def test_sign_parses_sign_update_output_and_checks_length(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            dmg = root / "EhPanda-3.2.0.dmg"
            dmg.write_bytes(b"0123456789")
            key = root / "eddsa.key"
            key.write_text("private-key", encoding="utf-8")

            stub = root / "sign_update"
            stub.write_text(
                f'#!/bin/sh\necho \'sparkle:edSignature="{VALID_SIG}" length="10"\'\n',
                encoding="utf-8",
            )
            stub.chmod(0o755)

            payload = appcast.sign_dmg(dmg_path=dmg, ed_key_file=key, sign_update_bin=str(stub))
            self.assertEqual(json.loads(json.dumps(payload)), {"edSignature": VALID_SIG, "length": 10})

            bad_stub = root / "sign_update_bad"
            bad_stub.write_text(
                f'#!/bin/sh\necho \'sparkle:edSignature="{VALID_SIG}" length="999"\'\n',
                encoding="utf-8",
            )
            bad_stub.chmod(0o755)
            with self.assertRaisesRegex(appcast.AppcastError, "reported length 999, expected 10"):
                appcast.sign_dmg(dmg_path=dmg, ed_key_file=key, sign_update_bin=str(bad_stub))


if __name__ == "__main__":
    unittest.main()
