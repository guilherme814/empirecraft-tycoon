import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from security_audit import audit


class SecurityAuditTests(unittest.TestCase):
    def test_private_key_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            preset = root / "export_presets.cfg"
            preset.write_text(
                'package/unique_name="com.empirecraft.tycoon"\n'
                'package/signed=true\n',
                encoding="utf-8",
            )
            key = root / "leaked.pem"
            key.write_text(
                "-----BEGIN " + "RSA PRIVATE KEY-----\nsecret",
                encoding="utf-8",
            )

            errors, _warnings = audit(root, [preset, key])
            self.assertTrue(any("leaked.pem" in error for error in errors))

    def test_keystore_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            preset = root / "export_presets.cfg"
            preset.write_text(
                'package/unique_name="com.empirecraft.tycoon"\n'
                'package/signed=true\n',
                encoding="utf-8",
            )
            key = root / "release.jks"
            key.write_bytes(b"not a real keystore")

            errors, _warnings = audit(root, [preset, key])
            self.assertTrue(any("release.jks" in error for error in errors))

    def test_pck_warns_until_custom_templates_exist(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            preset = root / "export_presets.cfg"
            preset.write_text(
                'package/unique_name="com.empirecraft.tycoon"\n'
                'package/signed=true\n'
                "encrypt_pck=false\n",
                encoding="utf-8",
            )

            errors, warnings = audit(root, [preset])
            self.assertEqual(errors, [])
            self.assertTrue(any("PCK" in warning for warning in warnings))


if __name__ == "__main__":
    unittest.main()
