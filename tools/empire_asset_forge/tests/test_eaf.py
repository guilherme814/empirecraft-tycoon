"""Testes do Empire Asset Forge. Rodar: python3 -m unittest discover -s tools/empire_asset_forge/tests"""
import datetime as dt
import json
import struct
import sys
import tempfile
import unittest
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import eaf  # noqa: E402

TODAY = dt.date(2026, 12, 13)


def make_png(w: int, h: int) -> bytes:
    def chunk(t: bytes, d: bytes) -> bytes:
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    raw = b"".join(b"\x00" + b"\x80" * w for _ in range(h))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 0, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")


def make_glb(tris: int = 12, materials: int = 1, tex: int = 0, required=None, version: int = 2) -> bytes:
    png = make_png(tex, tex) if tex else b""
    js = {
        "asset": {"version": "2.0"},
        "accessors": [{"count": tris * 3}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0}, "material": m % max(materials, 1)} for m in range(max(materials, 1))]}],
        "nodes": [{"mesh": 0}],
        "materials": [{} for _ in range(materials)],
    }
    # cada primitiva usa o mesmo accessor, então os triângulos se multiplicam pelas primitivas
    if tex:
        js["bufferViews"] = [{"buffer": 0, "byteOffset": 0, "byteLength": len(png)}]
        js["images"] = [{"bufferView": 0, "mimeType": "image/png"}]
    if required:
        js["extensionsRequired"] = required
    body = json.dumps(js).encode()
    body += b" " * (-len(body) % 4)
    binary = png + b"\x00" * (-len(png) % 4)
    out = struct.pack("<II", len(body), 0x4E4F534A) + body
    if binary:
        out += struct.pack("<II", len(binary), 0x004E4942) + binary
    return struct.pack("<III", 0x46546C67, version, 12 + len(out)) + out


class ForgeCase(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.forge = eaf.Forge(self.root, today=TODAY)
        self.forge.init()
        self.src = self.root / "src"
        self.src.mkdir()
        self.proof = self.src / "licenca.txt"
        self.proof.write_text("CC0 1.0 Universal - cópia da página de origem")

    def tearDown(self):
        self._tmp.cleanup()

    def add(self, name="office_desk_01", data=None, category="office", license_name="CC0-1.0", proof=True, **kw):
        f = self.src / (name + ".glb")
        f.write_bytes(data if data is not None else make_glb())
        return self.forge.add(f, asset_id=name, name="Mesa de teste", category=category, author="Autora Teste",
                              url="https://exemplo.com/mesa", license_name=license_name,
                              proof=self.proof if proof else None, **kw)

    def errors(self, issues):
        return [i.msg for i in issues if i.level == "erro"]


class TestInspection(unittest.TestCase):
    def test_glb_stats(self):
        js = {"asset": {"version": "2.0"}, "accessors": [{"count": 300}], "nodes": [{"mesh": 0}, {"mesh": 0}],
              "meshes": [{"primitives": [{"attributes": {"POSITION": 0}}]}]}
        stats, issues = eaf.gltf_stats(js, b"", None)
        self.assertEqual(stats["triangles"], 200)   # a malha é usada por 2 nós
        self.assertEqual(issues, [])

    def test_image_dims(self):
        self.assertEqual(eaf.png_dims(make_png(64, 32)), (64, 32))
        self.assertIsNone(eaf.png_dims(b"nao e png"))

    def test_webp_vp8x(self):
        b = b"RIFF" + struct.pack("<I", 22) + b"WEBPVP8X" + struct.pack("<I", 10) + b"\x00" * 4
        b += (511).to_bytes(3, "little") + (255).to_bytes(3, "little")
        self.assertEqual(eaf.webp_dims(b), (512, 256))


class TestLifecycle(ForgeCase):
    def test_init_is_idempotent_and_valid_empty(self):
        self.assertEqual(self.forge.init(), [])
        res = self.forge.validate_all()
        self.assertTrue(res["ok"])
        self.assertEqual(res["total"], 0)

    def test_add_validate_approve_export(self):
        item = self.add()
        self.assertEqual(item["status"], "pending")
        self.assertTrue((self.root / item["file"]).is_file())
        ok, issues = self.forge.approve("office_desk_01")
        self.assertTrue(ok, issues)
        ok, res = self.forge.export()
        self.assertTrue(ok)
        game = json.loads(self.forge.game_catalog_path.read_text(encoding="utf-8"))
        self.assertEqual(game["assets"]["office_desk_01"]["path"], "res://assets/models/office/office_desk_01.glb")
        self.assertIn("Autora Teste", self.forge.credits_path.read_text(encoding="utf-8"))

    def test_pending_is_not_exported(self):
        self.add()
        ok, _ = self.forge.export()
        self.assertTrue(ok)
        game = json.loads(self.forge.game_catalog_path.read_text(encoding="utf-8"))
        self.assertEqual(game["assets"], {})

    def test_hash_drift_fails_approved(self):
        item = self.add()
        self.forge.approve("office_desk_01")
        (self.root / item["file"]).write_bytes(make_glb(tris=99))
        res = self.forge.validate_all()
        self.assertFalse(res["ok"])
        self.assertTrue(any("hash diverge" in m for m in self.errors(res["results"][0]["issues"])))
        # reaprovar depois de revisar atualiza o hash
        ok, _ = self.forge.approve("office_desk_01")
        self.assertTrue(ok)
        self.assertTrue(self.forge.validate_all()["ok"])

    def test_reject_moves_file(self):
        item = self.add()
        self.forge.reject("office_desk_01", "licença duvidosa")
        self.assertFalse((self.root / item["file"]).exists())
        self.assertTrue((self.root / "tools/empire_asset_forge/rejected/office_desk_01.glb").exists())
        self.assertTrue(self.forge.validate_all()["ok"])
        with self.assertRaises(ValueError):
            self.forge.approve("office_desk_01")

    def test_duplicate_id_and_orphan_file(self):
        self.add()
        with self.assertRaises(ValueError):
            self.add()
        (self.root / "assets/models/office/solto.glb").write_bytes(make_glb())
        res = self.forge.validate_all()
        self.assertTrue(any("fora do catálogo" in i.msg for i in res["catalog_issues"]))
        self.assertTrue(res["ok"])   # órfão é aviso, não erro


class TestRules(ForgeCase):
    def approve_errors(self, aid):
        ok, issues = self.forge.approve(aid)
        self.assertFalse(ok)
        return self.errors(issues)

    def test_unknown_and_blocked_licenses(self):
        self.add("a_unknown", license_name="Licenca-Qualquer")
        self.assertTrue(any("não está na lista" in m for m in self.approve_errors("a_unknown")))
        self.add("b_nc", license_name="CC-BY-NC-4.0")
        self.assertTrue(any("bloqueada" in m for m in self.approve_errors("b_nc")))

    def test_missing_proof_and_no_commercial_and_no_redistribution(self):
        self.add("c_noproof", proof=False)
        self.assertTrue(any("cópia da licença" in m for m in self.approve_errors("c_noproof")))
        self.add("d_nc", commercial=False)
        self.assertTrue(any("uso comercial" in m for m in self.approve_errors("d_nc")))
        self.add("e_noredist", redistribution=False)
        self.assertTrue(any("redistribuição" in m for m in self.approve_errors("e_noredist")))

    def test_original_work_needs_no_proof(self):
        self.add("f_own", license_name="Original", proof=False)
        ok, issues = self.forge.approve("f_own")
        self.assertTrue(ok, issues)

    def test_bad_glb_and_unsupported_extension(self):
        self.add("g_trunc", data=make_glb()[:-4])
        self.assertTrue(any("truncado" in m for m in self.approve_errors("g_trunc")))
        self.add("h_draco", data=make_glb(required=["KHR_draco_mesh_compression"]))
        self.assertTrue(any("Draco" in m or "draco" in m for m in self.approve_errors("h_draco")))
        self.add("i_junk", data=b"isto nao e um glb de verdade, so lixo")
        self.assertTrue(self.approve_errors("i_junk"))

    def test_budgets(self):
        self.add("j_heavy", data=make_glb(tris=40000))           # 4x o orçamento de 'office' → erro
        self.assertTrue(any("triângulos" in m for m in self.approve_errors("j_heavy")))
        self.add("k_mid", data=make_glb(tris=15000))             # acima do orçamento, abaixo do limite duro → aviso
        ok, issues = self.forge.approve("k_mid")
        self.assertTrue(ok)
        self.assertTrue(any(i.level == "aviso" and "triângulos" in i.msg for i in issues))
        self.add("l_bigtex", data=make_glb(tex=4096))
        self.assertTrue(any("limite duro" in m for m in self.approve_errors("l_bigtex")))

    def test_wrong_folder_and_extension_for_category(self):
        item = self.add("m_dev", category="device")
        data = self.forge.load()
        entry = self.forge.find(data, "m_dev")
        entry["category"] = "office"            # mexe só na categoria: agora a pasta não bate
        issues, _ = self.forge.validate_entry(entry)
        self.assertTrue(any("deve ficar em" in m for m in self.errors(issues)))
        entry["file"] = "../fora.glb"
        issues, _ = self.forge.validate_entry(entry)
        self.assertTrue(any("relativo" in m for m in self.errors(issues)))

    def test_path_traversal_proof(self):
        self.add("n_trav")
        data = self.forge.load()
        data["assets"][0]["license"]["proof"] = "../../etc/passwd"
        issues, _ = self.forge.validate_entry(data["assets"][0])
        self.assertTrue(any("assets/licenses" in m for m in self.errors(issues)))

    def test_future_date(self):
        self.add("o_future")
        data = self.forge.load()
        data["assets"][0]["license"]["verified_on"] = "2027-01-01"
        issues, _ = self.forge.validate_entry(data["assets"][0])
        self.assertTrue(any("futuro" in m for m in self.errors(issues)))


class TestCli(ForgeCase):
    def test_cli_flow(self):
        f = self.src / "tex_wall.png"
        f.write_bytes(make_png(256, 256))
        r = lambda *a: eaf.main(["--root", str(self.root), *a])
        self.assertEqual(r("add", str(f), "--id", "tex_wall", "--name", "Parede", "--category", "texture",
                           "--author", "Autor", "--url", "https://exemplo.com/p", "--license", "CC-BY-4.0",
                           "--proof", str(self.proof)), 0)
        self.assertEqual(r("approve", "tex_wall"), 0)
        self.assertEqual(r("validate"), 0)
        self.assertEqual(r("export"), 0)
        self.assertEqual(r("report"), 0)
        self.assertTrue((self.root / "tools/empire_asset_forge/reports/latest.md").is_file())
        self.assertEqual(r("approve", "nao_existe"), 2)
        game = json.loads(self.forge.game_catalog_path.read_text(encoding="utf-8"))
        self.assertTrue(game["credits"][0]["attribution_required"])   # CC-BY exige crédito


if __name__ == "__main__":
    unittest.main()
