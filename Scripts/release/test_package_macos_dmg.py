"""Unit tests for Scripts/release/package_macos_dmg.py."""

import json
import os
import pathlib
import plistlib
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import package_macos_dmg


def make_app_fixture(root: pathlib.Path, *, plist_overrides=None, flatten_symlink=False) -> pathlib.Path:
    app = root / "EhPanda.app"
    (app / "Contents/MacOS").mkdir(parents=True)
    (app / "Contents/MacOS/EhPanda").write_bytes(b"macho")

    sparkle_b = app / "Contents/Frameworks/Sparkle.framework/Versions/B"
    for rel in (
        "XPCServices/Downloader.xpc",
        "XPCServices/Installer.xpc",
        "Updater.app",
    ):
        (sparkle_b / rel).mkdir(parents=True)
    (sparkle_b / "Autoupdate").write_bytes(b"bin")

    current = app / "Contents/Frameworks/Sparkle.framework/Versions/Current"
    if flatten_symlink:
        current.mkdir(parents=True)
    else:
        os.symlink("B", current)

    info = {
        "CFBundleIdentifier": "app.ehpanda",
        "CFBundleShortVersionString": "3.2.0",
        "CFBundleVersion": "173",
        "EhPandaDistributionChannel": "github",
        "LSMinimumSystemVersion": "27.0",
        "SUFeedURL": "https://ehpanda.app/appcast.xml",
        "SUEnableInstallerLauncherService": True,
        "SUEnableAutomaticChecks": True,
    }
    if plist_overrides:
        info.update(plist_overrides)
    with (app / "Contents/Info.plist").open("wb") as handle:
        plistlib.dump(info, handle)
    return app


class MetadataAndStructureTests(unittest.TestCase):
    def test_valid_fixture_passes_metadata_and_sparkle_structure(self):
        with tempfile.TemporaryDirectory() as directory:
            app = make_app_fixture(pathlib.Path(directory))
            bundle_id, version, build = package_macos_dmg.verify_bundle_metadata(
                app,
                expected_version="3.2.0",
                expected_build="173",
            )
            self.assertEqual((bundle_id, version, build), ("app.ehpanda", "3.2.0", "173"))
            package_macos_dmg.verify_sparkle_structure(app)

    def test_metadata_rejects_wrong_channel_missing_feed_and_mismatched_version(self):
        cases = (
            ({"EhPandaDistributionChannel": "source"}, {}, "EhPandaDistributionChannel"),
            ({"SUFeedURL": "https://example.com/feed.xml"}, {}, "SUFeedURL"),
            ({"SUEnableInstallerLauncherService": False}, {}, "SUEnableInstallerLauncherService"),
            ({"LSMinimumSystemVersion": "15.0"}, {}, "LSMinimumSystemVersion"),
            ({}, {"expected_version": "3.3.0"}, "Expected version 3.3.0"),
            ({}, {"expected_build": "999"}, "Expected build 999"),
        )
        for overrides, kwargs, message in cases:
            with self.subTest(message=message), tempfile.TemporaryDirectory() as directory:
                app = make_app_fixture(pathlib.Path(directory), plist_overrides=overrides)
                with self.assertRaisesRegex(package_macos_dmg.PackageError, message):
                    package_macos_dmg.verify_bundle_metadata(app, **kwargs)

    def test_flattened_sparkle_current_directory_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            app = make_app_fixture(pathlib.Path(directory), flatten_symlink=True)
            with self.assertRaisesRegex(package_macos_dmg.PackageError, "must be a symlink"):
                package_macos_dmg.verify_sparkle_structure(app)


class SigningAndEntitlementsTests(unittest.TestCase):
    def test_inside_out_signing_order_never_uses_deep_and_preserves_xpc_entitlements(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            app = make_app_fixture(root)
            entitlements = root / "EhPanda-macOS.entitlements"
            entitlements.write_text("<plist/>", encoding="utf-8")

            cmds = package_macos_dmg.build_inside_out_signing_commands(
                app,
                identity="Developer ID Application: Test",
                entitlements_path=entitlements,
                keychain="/tmp/test.keychain-db",
            )
            self.assertEqual(len(cmds), 6)
            expected_suffixes = [
                "Downloader.xpc",
                "Installer.xpc",
                "Autoupdate",
                "Updater.app",
                "Sparkle.framework",
                "EhPanda.app",
            ]
            for cmd, suffix in zip(cmds, expected_suffixes):
                self.assertNotIn("--deep", cmd)
                self.assertIn("--options", cmd)
                self.assertIn("runtime", cmd)
                self.assertIn("--timestamp", cmd)
                self.assertTrue(cmd[-1].endswith(suffix), cmd)

            self.assertIn("--preserve-metadata=entitlements", cmds[0])
            self.assertIn("--preserve-metadata=entitlements", cmds[1])
            self.assertIn("--entitlements", cmds[5])
            self.assertIn(str(entitlements), cmds[5])

    def test_entitlements_validation_enforces_sandbox_and_mach_lookup_exceptions(self):
        good_app = {
            "com.apple.security.app-sandbox": True,
            "com.apple.security.temporary-exception.mach-lookup.global-name": [
                "app.ehpanda-spks",
                "app.ehpanda-spki",
            ],
        }
        good_installer = {"com.apple.security.network.client": True}
        package_macos_dmg.validate_app_and_installer_entitlements(
            good_app,
            good_installer,
            bundle_id="app.ehpanda",
        )

        with self.assertRaisesRegex(package_macos_dmg.PackageError, "get-task-allow"):
            package_macos_dmg.validate_app_and_installer_entitlements(
                {**good_app, "com.apple.security.get-task-allow": True},
                good_installer,
                bundle_id="app.ehpanda",
            )

        with self.assertRaisesRegex(package_macos_dmg.PackageError, "app.ehpanda-spki"):
            package_macos_dmg.validate_app_and_installer_entitlements(
                {
                    "com.apple.security.app-sandbox": True,
                    "com.apple.security.temporary-exception.mach-lookup.global-name": ["app.ehpanda-spks"],
                },
                good_installer,
                bundle_id="app.ehpanda",
            )

        with self.assertRaisesRegex(package_macos_dmg.PackageError, "Installer.xpc"):
            package_macos_dmg.validate_app_and_installer_entitlements(
                good_app,
                {"com.apple.security.app-sandbox": True},
                bundle_id="app.ehpanda",
            )


class ParsingAndManifestTests(unittest.TestCase):
    def test_notarytool_submission_parser(self):
        status, sid = package_macos_dmg.parse_notarytool_submission(
            json.dumps({"id": "sub-123", "status": "Accepted"})
        )
        self.assertEqual((status, sid), ("Accepted", "sub-123"))

        status, sid = package_macos_dmg.parse_notarytool_submission(
            json.dumps({"id": "sub-456", "status": "Invalid"})
        )
        self.assertEqual((status, sid), ("Invalid", "sub-456"))

    def test_hdiutil_mount_point_parser(self):
        sample = plistlib.dumps({
            "system-entities": [
                {"dev-entry": "/dev/disk4"},
                {"dev-entry": "/dev/disk4s1", "mount-point": "/Volumes/EhPanda"},
            ]
        }).decode("utf-8")
        self.assertEqual(package_macos_dmg.parse_hdiutil_mount_point(sample), pathlib.Path("/Volumes/EhPanda"))

    def test_write_checksums_and_manifest_records_exact_sha256_and_sizes(self):
        with tempfile.TemporaryDirectory() as directory:
            out = pathlib.Path(directory)
            dmg = out / "EhPanda-3.2.0.dmg"
            zip_file = out / "EhPanda-3.2.0.zip"
            dmg.write_bytes(b"dmg-payload")
            zip_file.write_bytes(b"zip-payload-1234")

            sha_file, manifest_file = package_macos_dmg.write_checksums_and_manifest(
                output_dir=out,
                version="3.2.0",
                build="173",
                bundle_id="app.ehpanda",
                signing_mode="adhoc",
                dry_run=True,
                dmg_path=dmg,
                zip_path=zip_file,
            )

            sha_lines = sha_file.read_text(encoding="utf-8").splitlines()
            self.assertEqual(len(sha_lines), 2)
            self.assertTrue(sha_lines[0].endswith("  EhPanda-3.2.0.dmg"))
            self.assertTrue(sha_lines[1].endswith("  EhPanda-3.2.0.zip"))

            manifest = json.loads(manifest_file.read_text(encoding="utf-8"))
            self.assertEqual(manifest["version"], "3.2.0")
            self.assertEqual(manifest["build"], "173")
            self.assertTrue(manifest["dryRun"])
            self.assertEqual(manifest["artifacts"]["dmg"]["size"], len(b"dmg-payload"))
            self.assertEqual(manifest["artifacts"]["zip"]["size"], len(b"zip-payload-1234"))

    def test_package_release_dry_run_with_mocked_runner(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            app = make_app_fixture(root)
            out = root / "out"
            ent = root / "App.entitlements"
            ent.write_text("<plist/>", encoding="utf-8")

            recorded = []

            def fake_runner(cmd, *, _check=True):
                recorded.append(list(cmd))
                if cmd[0] == "otool" and cmd[1] == "-l":
                    return subprocess.CompletedProcess(cmd, 0, "path @executable_path/../Frameworks\n", "")
                if cmd[0] == "otool" and cmd[1] == "-L":
                    return subprocess.CompletedProcess(cmd, 0, "@rpath/Sparkle.framework/Versions/B/Sparkle\n", "")
                if cmd[0] == "ditto" and "-c" in cmd:
                    pathlib.Path(cmd[-1]).write_bytes(b"zip-bytes")
                if cmd[0] == "zipinfo":
                    symlink_line = (
                        "lrwxr-xr-x 2.0 unx 1 bX defN 27-Jan-01 00:00 "
                        "EhPanda.app/Contents/Frameworks/Sparkle.framework/Versions/Current\n"
                    )
                    return subprocess.CompletedProcess(cmd, 0, symlink_line, "")
                if cmd[0] == "hdiutil" and cmd[1] == "create":
                    pathlib.Path(cmd[-1]).write_bytes(b"dmg-bytes")
                return subprocess.CompletedProcess(cmd, 0, "", "")

            args = package_macos_dmg.parse_args([
                "--app",
                str(app),
                "--output-dir",
                str(out),
                "--signing-mode",
                "adhoc",
                "--entitlements",
                str(ent),
                "--dry-run",
            ])
            result = package_macos_dmg.package_release(args, runner=fake_runner)
            self.assertTrue(pathlib.Path(result["dmg"]).is_file())
            self.assertTrue(pathlib.Path(result["zip"]).is_file())
            self.assertFalse(any(c[0] == "codesign" for c in recorded))
            self.assertFalse(any(c[0] == "xcrun" for c in recorded))


if __name__ == "__main__":
    unittest.main()
