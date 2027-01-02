"""Offline tests for actions-tool/mac-signing.sh and actions-tool/ExportOptions-macOS.plist."""

import os
import pathlib
import plistlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "actions-tool" / "mac-signing.sh"


class MacSigningTests(unittest.TestCase):
    def run_script(self, *args, env=None):
        merged = dict(os.environ)
        if env:
            merged.update(env)
        return subprocess.run(
            ["bash", str(SCRIPT), *args],
            capture_output=True,
            text=True,
            encoding="utf-8",
            env=merged,
            timeout=60,
        )

    def test_xcconfig_only_includes_mac_xcconfig_and_rejects_bad_team_ids(self):
        with tempfile.TemporaryDirectory() as directory:
            out = pathlib.Path(directory) / "mac-signing.xcconfig"
            result = self.run_script("xcconfig-only", str(out), "A1B2C3D4E5")
            self.assertEqual(result.returncode, 0, result.stderr)
            text = out.read_text(encoding="utf-8")
            self.assertIn('#include "', text)
            self.assertIn('/Config/Mac.xcconfig"', text)
            self.assertIn("DEVELOPMENT_TEAM = A1B2C3D4E5", text)
            self.assertIn("CODE_SIGN_STYLE = Manual", text)
            self.assertIn("CODE_SIGN_IDENTITY[sdk=macosx*] = Developer ID Application", text)

            for bad_team in ("", "short", "lowercase1", "A1B2C3D4E5!", "12345678901"):
                with self.subTest(team=bad_team):
                    bad = self.run_script("xcconfig-only", str(out), bad_team)
                    self.assertNotEqual(bad.returncode, 0)

    def test_export_options_only_writes_valid_developer_id_plist(self):
        with tempfile.TemporaryDirectory() as directory:
            out = pathlib.Path(directory) / "ExportOptions-macOS.plist"
            result = self.run_script("export-options-only", str(out), "TEAM123456")
            self.assertEqual(result.returncode, 0, result.stderr)
            with out.open("rb") as handle:
                parsed = plistlib.load(handle)
            self.assertEqual(parsed["destination"], "export")
            self.assertEqual(parsed["method"], "developer-id")
            self.assertEqual(parsed["signingStyle"], "manual")
            self.assertEqual(parsed["signingCertificate"], "Developer ID Application")
            self.assertEqual(parsed["teamID"], "TEAM123456")
            self.assertIs(parsed["manageAppVersionAndBuildNumber"], False)
            self.assertIs(parsed["stripSwiftSymbols"], True)

    def test_adhoc_config_writes_xcconfig_and_exports_env_without_keychain(self):
        with tempfile.TemporaryDirectory() as directory:
            tmp = pathlib.Path(directory)
            runner = tmp / "runner"
            runner.mkdir()
            github_env = tmp / "github_env"
            result = self.run_script(
                "adhoc-config",
                env={"RUNNER_TEMP": str(runner), "GITHUB_ENV": str(github_env)},
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            xcconfig = runner / "mac-adhoc.xcconfig"
            self.assertTrue(xcconfig.is_file())
            text = xcconfig.read_text(encoding="utf-8")
            self.assertIn('/Config/Mac.xcconfig"', text)
            self.assertIn("CODE_SIGN_IDENTITY[sdk=macosx*] = -", text)
            self.assertIn("CODE_SIGNING_REQUIRED = NO", text)
            self.assertEqual(
                github_env.read_text(encoding="utf-8").splitlines(),
                [f"MAC_XCCONFIG={xcconfig}"],
            )

    def test_notary_key_and_sparkle_key_use_github_output_only_and_teardown_cleans_up(self):
        with tempfile.TemporaryDirectory() as directory:
            tmp = pathlib.Path(directory)
            bin_dir = tmp / "bin"
            bin_dir.mkdir()
            stand_in = bin_dir / "security"
            stand_in.write_text('#!/bin/sh\necho "$*" >> "$SECURITY_LOG"\n', encoding="utf-8")
            stand_in.chmod(0o755)
            runner = tmp / "runner"
            runner.mkdir()
            github_env = tmp / "github_env"
            github_output = tmp / "github_output"
            env = {
                "PATH": f"{bin_dir}{os.pathsep}{os.environ['PATH']}",
                "RUNNER_TEMP": str(runner),
                "SECURITY_LOG": str(tmp / "security.log"),
                "GITHUB_ENV": str(github_env),
                "GITHUB_OUTPUT": str(github_output),
            }
            self.assertEqual(shutil.which("security", path=env["PATH"]), str(stand_in))

            pem_key = "-----BEGIN PRIVATE KEY-----\nAAA\n-----END PRIVATE KEY-----"
            bad_uuid = self.run_script(
                "notary-key",
                env={
                    **env,
                    "APP_STORE_CONNECT_NOTARY_KEY_ID": "NOTARY123",
                    "APP_STORE_CONNECT_NOTARY_ISSUER_ID": "not-a-uuid",
                    "APP_STORE_CONNECT_NOTARY_PRIVATE_KEY": pem_key,
                },
            )
            self.assertNotEqual(bad_uuid.returncode, 0)

            bad_pem = self.run_script(
                "notary-key",
                env={
                    **env,
                    "APP_STORE_CONNECT_NOTARY_KEY_ID": "NOTARY123",
                    "APP_STORE_CONNECT_NOTARY_ISSUER_ID": "12345678-1234-1234-1234-1234567890AB",
                    "APP_STORE_CONNECT_NOTARY_PRIVATE_KEY": "not-a-pem",
                },
            )
            self.assertNotEqual(bad_pem.returncode, 0)

            notary_ok = self.run_script(
                "notary-key",
                env={
                    **env,
                    "APP_STORE_CONNECT_NOTARY_KEY_ID": "NOTARY123",
                    "APP_STORE_CONNECT_NOTARY_ISSUER_ID": "12345678-1234-1234-1234-1234567890AB",
                    "APP_STORE_CONNECT_NOTARY_PRIVATE_KEY": pem_key,
                },
            )
            self.assertEqual(notary_ok.returncode, 0, notary_ok.stderr)
            notary_path = runner / "mac-signing" / "private_keys" / "AuthKey_NOTARY123.p8"
            self.assertTrue(notary_path.is_file())
            self.assertEqual(oct(notary_path.stat().st_mode & 0o777), "0o600")

            sparkle_ok = self.run_script(
                "sparkle-key",
                env={**env, "SPARKLE_EDDSA_PRIVATE_KEY": "base64-eddsa-private-key"},
            )
            self.assertEqual(sparkle_ok.returncode, 0, sparkle_ok.stderr)
            sparkle_path = runner / "mac-signing" / "private_keys" / "sparkle_eddsa.key"
            self.assertTrue(sparkle_path.is_file())
            self.assertEqual(oct(sparkle_path.stat().st_mode & 0o777), "0o600")

            self.assertFalse(github_env.exists())
            self.assertEqual(
                github_output.read_text(encoding="utf-8").splitlines(),
                [f"key_path={notary_path}", f"sparkle_key_path={sparkle_path}"],
            )

            work = runner / "mac-signing"
            keychain = runner / "mac-signing.keychain-db"
            keychain.write_text("keychain", encoding="utf-8")
            (work / "keychain").write_text(f"{keychain}\n", encoding="utf-8")
            (work / "keychains").write_text(f"{runner}/login.keychain-db\n{keychain}\n", encoding="utf-8")
            (runner / "mac-signing.xcconfig").write_text("xcconfig", encoding="utf-8")
            (runner / "mac-adhoc.xcconfig").write_text("adhoc", encoding="utf-8")
            (runner / "ExportOptions-macOS.plist").write_text("plist", encoding="utf-8")

            cleaned = self.run_script("teardown", env=env)
            self.assertEqual(cleaned.returncode, 0, cleaned.stderr)
            self.assertFalse(work.exists())
            self.assertFalse(keychain.exists())
            self.assertFalse((runner / "mac-signing.xcconfig").exists())
            self.assertFalse((runner / "mac-adhoc.xcconfig").exists())
            self.assertFalse((runner / "ExportOptions-macOS.plist").exists())
            self.assertEqual(
                (tmp / "security.log").read_text(encoding="utf-8").splitlines(),
                [
                    f"list-keychains -d user -s {runner}/login.keychain-db",
                    f"delete-keychain {keychain}",
                ],
            )
            self.assertEqual(self.run_script("teardown", env=env).returncode, 0)


if __name__ == "__main__":
    unittest.main()
