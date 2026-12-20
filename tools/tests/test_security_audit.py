import tempfile, unittest, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from security_audit import audit
class SecurityAuditTests(unittest.TestCase):
 def test_private_key_rejected(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d); preset=root/"export_presets.cfg"
   preset.write_text('package/unique_name="com.empirecraft.tycoon"\npackage/signed=true\n')
   key=root/"leaked.pem"; key.write_text("-----BEGIN RSA PRIVATE KEY-----\nsecret")
   errors,_=audit(root,[preset,key]); self.assertTrue(any("leaked.pem" in x for x in errors))
 def test_keystore_rejected(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d); preset=root/"export_presets.cfg"
   preset.write_text('package/unique_name="com.empirecraft.tycoon"\npackage/signed=true\n')
   key=root/"release.jks"; key.write_bytes(b"not a real keystore")
   errors,_=audit(root,[preset,key]); self.assertTrue(any("release.jks" in x for x in errors))
 def test_pck_warns_until_custom_templates_exist(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d); preset=root/"export_presets.cfg"
   preset.write_text('package/unique_name="com.empirecraft.tycoon"\npackage/signed=true\nencrypt_pck=false\n')
   errors,warnings=audit(root,[preset]); self.assertEqual(errors,[])
   self.assertTrue(any("PCK" in x for x in warnings))
if __name__=="__main__": unittest.main()
