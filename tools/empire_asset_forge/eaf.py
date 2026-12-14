#!/usr/bin/env python3
"""Empire Asset Forge (EAF) — catálogo, validação e relatório de assets externos.

O EAF roda FORA do jogo. Ele não baixa nada e não toca na simulação: só registra de onde
cada arquivo veio, confere licença, formato e orçamento (triângulos/texturas) e gera o
manifesto que o jogo lê (assets/manifests/game_catalog.json). Só entra no jogo o que estiver
"approved" e sem erros.

Uso (da raiz do repositório):
  python3 tools/empire_asset_forge/eaf.py init
  python3 tools/empire_asset_forge/eaf.py add ARQUIVO --id office_desk_01 --name "Mesa" \
      --category office --author "Fulano" --url https://... --license CC0-1.0 --proof licenca.txt
  python3 tools/empire_asset_forge/eaf.py validate
  python3 tools/empire_asset_forge/eaf.py approve office_desk_01
  python3 tools/empire_asset_forge/eaf.py export
  python3 tools/empire_asset_forge/eaf.py report
Só biblioteca padrão do Python 3.9+.
"""
from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import re
import shutil
import struct
import sys
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import urlparse

HERE = Path(__file__).resolve().parent
DEFAULT_ROOT = HERE.parents[1]

SCHEMA = 1
STATUSES = ("pending", "approved", "rejected")
ID_RE = re.compile(r"^[a-z][a-z0-9_]{2,63}$")
MODEL_EXT = {".glb", ".gltf"}
IMAGE_EXT = {".png", ".webp"}
AUDIO_EXT = {".ogg", ".wav"}
HARD_TEXTURE_CAP = 2048          # nunca acima disso (memória de GPU no celular)
HARD_TRI_FACTOR = 3              # acima de 3x o orçamento vira erro
MAX_BYTES_ERROR = 25 * 1024 * 1024
WARN_BYTES = {"model": 8 * 1024 * 1024, "image": 4 * 1024 * 1024, "audio": 2 * 1024 * 1024}
# Extensões glTF que o Godot 4.2 não lê: o modelo importaria vazio.
UNSUPPORTED_GLTF_EXT = {"KHR_draco_mesh_compression", "EXT_meshopt_compression"}


@dataclass(frozen=True)
class Category:
    folder: str
    exts: frozenset
    kind: str            # model | image | audio
    tri_budget: int | None
    tex_budget: int | None


CATEGORIES: dict[str, Category] = {
    "device": Category("assets/models/devices", frozenset(MODEL_EXT), "model", 30000, 2048),
    "component": Category("assets/models/devices/components", frozenset(MODEL_EXT), "model", 30000, 2048),
    "office": Category("assets/models/office", frozenset(MODEL_EXT), "model", 10000, 1024),
    "store": Category("assets/models/stores", frozenset(MODEL_EXT), "model", 10000, 1024),
    "factory": Category("assets/models/factory", frozenset(MODEL_EXT), "model", 10000, 1024),
    "texture": Category("assets/textures", frozenset(IMAGE_EXT), "image", None, 2048),
    "audio": Category("assets/audio/library", frozenset(AUDIO_EXT), "audio", None, None),
}

# Licenças aceitas. attribution=True → precisa constar nos créditos do jogo.
LICENSES: dict[str, dict] = {
    "CC0-1.0": {"attribution": False},
    "CC-BY-4.0": {"attribution": True},
    "CC-BY-3.0": {"attribution": True},
    "MIT": {"attribution": True},
    "Apache-2.0": {"attribution": True},
    "BSD-3-Clause": {"attribution": True},
    "Zlib": {"attribution": False},
    "Original": {"attribution": False},   # obra própria do projeto
}
BLOCKED_PREFIXES = {
    "CC-BY-NC": "uso comercial proibido",
    "CC-BY-ND": "obras derivadas proibidas (modelos precisam ser otimizados)",
    "CC-BY-SA": "ShareAlike obrigaria abrir os demais assets",
    "GPL": "copyleft", "AGPL": "copyleft", "LGPL": "copyleft",
}


@dataclass
class Issue:
    level: str   # erro | aviso
    msg: str

    def __str__(self) -> str:
        return f"{self.level}: {self.msg}"


def err(msg: str) -> Issue:
    return Issue("erro", msg)


def warn(msg: str) -> Issue:
    return Issue("aviso", msg)


# ───────────────────────── inspeção de arquivos ─────────────────────────

def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def png_dims(b: bytes) -> tuple[int, int] | None:
    if b[:8] != b"\x89PNG\r\n\x1a\n" or len(b) < 24:
        return None
    w, h = struct.unpack(">II", b[16:24])
    return w, h


def jpeg_dims(b: bytes) -> tuple[int, int] | None:
    if b[:2] != b"\xff\xd8":
        return None
    i = 2
    while i + 9 < len(b):
        if b[i] != 0xFF:
            i += 1
            continue
        marker = b[i + 1]
        if marker in (0xC0, 0xC1, 0xC2):
            h, w = struct.unpack(">HH", b[i + 5:i + 9])
            return w, h
        if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7:
            i += 2
            continue
        i += 2 + struct.unpack(">H", b[i + 2:i + 4])[0]
    return None


def webp_dims(b: bytes) -> tuple[int, int] | None:
    if b[:4] != b"RIFF" or b[8:12] != b"WEBP" or len(b) < 30:
        return None
    kind = b[12:16]
    if kind == b"VP8X":
        return 1 + int.from_bytes(b[24:27], "little"), 1 + int.from_bytes(b[27:30], "little")
    if kind == b"VP8 ":
        return struct.unpack("<H", b[26:28])[0] & 0x3FFF, struct.unpack("<H", b[28:30])[0] & 0x3FFF
    if kind == b"VP8L":
        bits = int.from_bytes(b[21:25], "little")
        return (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
    return None


def image_dims(b: bytes) -> tuple[int, int] | None:
    return png_dims(b) or jpeg_dims(b) or webp_dims(b)


def gltf_stats(js: dict, binary: bytes, base: Path | None) -> tuple[dict, list[Issue]]:
    """Triângulos, materiais e maior textura de um glTF já carregado (só olha o JSON)."""
    issues: list[Issue] = []
    if str(js.get("asset", {}).get("version", "")) != "2.0":
        issues.append(err("glTF não é versão 2.0"))
    bad = UNSUPPORTED_GLTF_EXT & set(js.get("extensionsRequired", []))
    if bad:
        issues.append(err(f"extensão glTF exigida que o Godot 4.2 não suporta: {', '.join(sorted(bad))}"))

    accessors = js.get("accessors", [])
    meshes = js.get("meshes", [])

    def count_of(idx) -> int:
        return int(accessors[idx].get("count", 0)) if isinstance(idx, int) and 0 <= idx < len(accessors) else 0

    def tris_of_mesh(m: dict) -> int:
        total = 0
        for p in m.get("primitives", []):
            mode = p.get("mode", 4)
            n = count_of(p["indices"]) if "indices" in p else count_of(p.get("attributes", {}).get("POSITION"))
            total += n // 3 if mode == 4 else max(n - 2, 0) if mode in (5, 6) else 0
        return total

    mesh_nodes = [n["mesh"] for n in js.get("nodes", []) if isinstance(n.get("mesh"), int)]
    if mesh_nodes:
        tris = sum(tris_of_mesh(meshes[i]) for i in mesh_nodes if 0 <= i < len(meshes))
    else:
        tris = sum(tris_of_mesh(m) for m in meshes)
    used = {p["material"] for m in meshes for p in m.get("primitives", []) if "material" in p}

    max_tex = 0
    views = js.get("bufferViews", [])
    for img in js.get("images", []):
        data = b""
        if "bufferView" in img and 0 <= img["bufferView"] < len(views):
            v = views[img["bufferView"]]
            off = int(v.get("byteOffset", 0))
            data = binary[off:off + int(v.get("byteLength", 0))]
        elif base is not None and isinstance(img.get("uri"), str) and not img["uri"].startswith("data:"):
            p = (base.parent / img["uri"]).resolve()
            if p.is_file() and base.parent.resolve() in p.parents:
                data = p.read_bytes()
        dims = image_dims(data) if data else None
        if dims:
            max_tex = max(max_tex, *dims)
    stats = {"triangles": tris, "materials": len(used), "max_texture": max_tex,
             "meshes": len(meshes), "images": len(js.get("images", []))}
    return stats, issues


def inspect_model(path: Path) -> tuple[dict, list[Issue]]:
    raw = path.read_bytes()
    if path.suffix.lower() == ".gltf":
        try:
            return gltf_stats(json.loads(raw.decode("utf-8")), b"", path)
        except (ValueError, UnicodeDecodeError) as e:
            return {}, [err(f"glTF ilegível: {e}")]
    if len(raw) < 20:
        return {}, [err("GLB pequeno demais para ser válido")]
    magic, version, length = struct.unpack_from("<III", raw, 0)
    if magic != 0x46546C67:
        return {}, [err("cabeçalho não é GLB (faltando 'glTF')")]
    issues: list[Issue] = []
    if version != 2:
        issues.append(err(f"GLB versão {version}; o jogo usa glTF 2.0"))
    if length != len(raw):
        issues.append(err("tamanho no cabeçalho difere do arquivo (download truncado?)"))
    clen, ctype = struct.unpack_from("<II", raw, 12)
    if ctype != 0x4E4F534A or 20 + clen > len(raw):
        return {}, issues + [err("GLB sem bloco JSON válido")]
    try:
        js = json.loads(raw[20:20 + clen].decode("utf-8"))
    except (ValueError, UnicodeDecodeError) as e:
        return {}, issues + [err(f"JSON do GLB inválido: {e}")]
    binary = b""
    off = 20 + clen
    if off + 8 <= len(raw):
        blen, btype = struct.unpack_from("<II", raw, off)
        if btype == 0x004E4942:
            binary = raw[off + 8:off + 8 + blen]
    stats, more = gltf_stats(js, binary, None)
    return stats, issues + more


def inspect_image(path: Path) -> tuple[dict, list[Issue]]:
    dims = image_dims(path.read_bytes())
    if not dims:
        return {}, [err("imagem ilegível ou formato não reconhecido (use PNG ou WebP)")]
    return {"width": dims[0], "height": dims[1], "max_texture": max(dims)}, []


def inspect_audio(path: Path) -> tuple[dict, list[Issue]]:
    head = path.read_bytes()[:12]
    ext = path.suffix.lower()
    if ext == ".ogg" and head[:4] != b"OggS":
        return {}, [err("arquivo .ogg sem cabeçalho OggS")]
    if ext == ".wav" and not (head[:4] == b"RIFF" and head[8:12] == b"WAVE"):
        return {}, [err("arquivo .wav sem cabeçalho RIFF/WAVE")]
    return {}, []


# ───────────────────────── o Forge ─────────────────────────

class Forge:
    def __init__(self, root: Path = DEFAULT_ROOT, today: dt.date | None = None):
        self.root = Path(root).resolve()
        self.eaf = self.root / "tools" / "empire_asset_forge"
        self.catalog_path = self.eaf / "catalog" / "assets.json"
        self.game_catalog_path = self.root / "assets" / "manifests" / "game_catalog.json"
        self.credits_path = self.root / "docs" / "CREDITS_ASSETS.md"
        self.today = today or dt.date.today()

    # ── catálogo ──
    def load(self) -> dict:
        if not self.catalog_path.is_file():
            return {"schema": SCHEMA, "repo_public": True, "assets": []}
        data = json.loads(self.catalog_path.read_text(encoding="utf-8"))
        if isinstance(data, list):            # aceita o formato simples do plano
            data = {"schema": SCHEMA, "repo_public": True, "assets": data}
        data.setdefault("schema", SCHEMA)
        data.setdefault("repo_public", True)
        data.setdefault("assets", [])
        return data

    def save(self, data: dict) -> None:
        self.catalog_path.parent.mkdir(parents=True, exist_ok=True)
        data["assets"] = sorted(data["assets"], key=lambda a: a.get("id", ""))
        self.catalog_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    def find(self, data: dict, asset_id: str) -> dict | None:
        return next((a for a in data["assets"] if a.get("id") == asset_id), None)

    # ── validação de um item ──
    def validate_entry(self, item: dict, repo_public: bool = True, as_approved: bool = False) -> tuple[list[Issue], dict]:
        issues: list[Issue] = []
        stats: dict = {}
        aid = item.get("id", "")
        for key in ("id", "name", "category", "file", "license"):
            if not item.get(key):
                issues.append(err(f"campo obrigatório ausente: {key}"))
        if aid and not ID_RE.match(aid):
            issues.append(err("id inválido (use snake_case minúsculo, 3 a 64 caracteres, começando por letra)"))
        status = item.get("status", "pending")
        if status not in STATUSES:
            issues.append(err(f"status inválido: {status}"))
        cat = CATEGORIES.get(item.get("category", ""))
        if item.get("category") and not cat:
            issues.append(err(f"categoria desconhecida: {item['category']} (válidas: {', '.join(CATEGORIES)})"))

        issues += self._check_license(item, repo_public)
        if not item.get("file"):
            return issues, stats

        rel = Path(str(item["file"]))
        if rel.is_absolute() or ".." in rel.parts:
            return issues + [err("caminho do arquivo deve ser relativo e dentro do projeto")], stats
        path = (self.root / rel).resolve()
        if self.root not in path.parents:
            return issues + [err("arquivo fora do projeto")], stats
        if cat:
            if not str(rel.as_posix()).startswith(cat.folder + "/"):
                issues.append(err(f"arquivo deve ficar em {cat.folder}/ para a categoria '{item['category']}'"))
            if rel.suffix.lower() not in cat.exts:
                issues.append(err(f"extensão {rel.suffix or '(nenhuma)'} não permitida em '{item['category']}' (aceitas: {', '.join(sorted(cat.exts))})"))
        if not path.is_file():
            return issues + [err(f"arquivo não encontrado: {rel.as_posix()}")], stats

        size = path.stat().st_size
        stats["bytes"] = size
        if size == 0:
            return issues + [err("arquivo vazio")], stats
        if size > MAX_BYTES_ERROR:
            issues.append(err(f"arquivo com {size / 1048576:.1f} MB; limite duro de {MAX_BYTES_ERROR // 1048576} MB"))
        kind = cat.kind if cat else "model"
        if size > WARN_BYTES[kind]:
            issues.append(warn(f"arquivo grande ({size / 1048576:.1f} MB); confira se compensa no celular"))

        digest = sha256(path)
        stats["sha256"] = digest
        if item.get("sha256") and item["sha256"] != digest:
            issues.append(err("hash diverge do catálogo: o arquivo mudou desde a aprovação (rode 'approve' de novo depois de revisar)"))
        elif not item.get("sha256"):
            issues.append(err("sem hash registrado (rode 'approve')") if (status == "approved" or as_approved) else warn("sem hash ainda"))

        inspector = {"model": inspect_model, "image": inspect_image, "audio": inspect_audio}[kind]
        info, found = inspector(path)
        issues += found
        stats.update(info)
        if cat:
            issues += self._check_budget(item, cat, stats)
        return issues, stats

    def _check_license(self, item: dict, repo_public: bool) -> list[Issue]:
        out: list[Issue] = []
        lic = item.get("license")
        if not isinstance(lic, dict):
            return out if not item.get("license") else [err("campo 'license' deve ser um objeto")]
        name = str(lic.get("license_name", "")).strip()
        for key in ("author", "license_name", "source_url", "verified_on"):
            if not str(lic.get(key, "")).strip():
                out.append(err(f"licença incompleta: {key}"))
        if lic.get("commercial_use") is not True:
            out.append(err("uso comercial não confirmado (commercial_use deve ser true)"))
        if repo_public and lic.get("redistribution_allowed") is not True:
            out.append(err("redistribuição não confirmada; o repositório é público e o APK embute o arquivo"))
        if name:
            blocked = next((why for p, why in BLOCKED_PREFIXES.items() if name.upper().startswith(p)), None)
            if blocked:
                out.append(err(f"licença {name} bloqueada: {blocked}"))
            elif name not in LICENSES:
                out.append(err(f"licença '{name}' não está na lista do EAF; revise o texto e cadastre em LICENSES antes de usar"))
        url = str(lic.get("source_url", "")).strip()
        if url and name != "Original":
            u = urlparse(url)
            if u.scheme not in ("http", "https") or not u.netloc:
                out.append(err("source_url deve ser um link http(s) da página do recurso"))
        if lic.get("verified_on"):
            try:
                d = dt.date.fromisoformat(str(lic["verified_on"]))
                if d > self.today:
                    out.append(err("verified_on está no futuro"))
            except ValueError:
                out.append(err("verified_on deve estar no formato AAAA-MM-DD"))
        if name != "Original":
            proof = lic.get("proof")
            if not proof:
                out.append(err("falta cópia da licença/página de origem (license.proof dentro de assets/licenses/)"))
            else:
                p = (self.root / str(proof)).resolve()
                if ".." in Path(str(proof)).parts or not str(Path(str(proof)).as_posix()).startswith("assets/licenses/"):
                    out.append(err("license.proof deve ficar em assets/licenses/"))
                elif not p.is_file() or p.stat().st_size == 0:
                    out.append(err(f"arquivo de prova da licença não encontrado ou vazio: {proof}"))
        return out

    def _check_budget(self, item: dict, cat: Category, stats: dict) -> list[Issue]:
        out: list[Issue] = []
        tris = stats.get("triangles")
        if cat.tri_budget and tris is not None:
            if tris > cat.tri_budget * HARD_TRI_FACTOR:
                out.append(err(f"{tris} triângulos; muito acima do orçamento de {cat.tri_budget} para '{item.get('category')}'"))
            elif tris > cat.tri_budget:
                out.append(warn(f"{tris} triângulos; orçamento inicial é {cat.tri_budget} (otimize ou meça no aparelho)"))
        if stats.get("materials", 0) > 3:
            out.append(warn(f"{stats['materials']} materiais; prefira 1 a 3 por objeto"))
        tex = stats.get("max_texture", 0)
        if tex > HARD_TEXTURE_CAP:
            out.append(err(f"textura de {tex}px; o limite duro é {HARD_TEXTURE_CAP}px"))
        elif cat.tex_budget and tex > cat.tex_budget:
            out.append(warn(f"textura de {tex}px; orçamento inicial para '{item.get('category')}' é {cat.tex_budget}px"))
        declared = (item.get("optimization") or {}).get("texture_max_size")
        if declared and tex > int(declared):
            out.append(warn(f"textura de {tex}px acima do declarado no manifesto ({declared}px)"))
        return out

    # ── validação do catálogo inteiro ──
    def validate_all(self, strict: bool = False) -> dict:
        data = self.load()
        results, ids = [], {}
        catalog_issues: list[Issue] = []
        for item in data["assets"]:
            aid = item.get("id", "")
            ids[aid] = ids.get(aid, 0) + 1
        for aid, n in ids.items():
            if n > 1:
                catalog_issues.append(err(f"id duplicado no catálogo: {aid} ({n}x)"))
        failed = 0
        for item in data["assets"]:
            status = item.get("status", "pending")
            if status == "rejected":
                results.append({"id": item.get("id"), "status": status, "issues": [], "stats": {}})
                continue
            issues, stats = self.validate_entry(item, data.get("repo_public", True))
            has_err = any(i.level == "erro" for i in issues)
            if has_err and (status == "approved" or strict):
                failed += 1
            results.append({"id": item.get("id"), "status": status, "issues": issues, "stats": stats})
        # arquivos soltos nas pastas de modelos/texturas/áudio que o catálogo não conhece
        known = {Path(str(a.get("file", ""))).as_posix() for a in data["assets"]}
        for cat in CATEGORIES.values():
            base = self.root / cat.folder
            if not base.is_dir():
                continue
            for f in sorted(base.rglob("*")):
                rel = f.relative_to(self.root).as_posix()
                if f.is_file() and f.suffix.lower() in cat.exts and rel not in known:
                    catalog_issues.append(warn(f"arquivo fora do catálogo (sem licença registrada): {rel}"))
        catalog_issues = list({i.msg: i for i in catalog_issues}.values())
        ok = failed == 0 and not any(i.level == "erro" for i in catalog_issues)
        return {"ok": ok, "failed": failed, "results": results, "catalog_issues": catalog_issues,
                "total": len(data["assets"])}

    # ── ações ──
    def init(self) -> list[str]:
        made = []
        dirs = ["assets/models/devices/components", "assets/models/office", "assets/models/stores",
                "assets/models/factory", "assets/textures", "assets/audio/library", "assets/licenses",
                "assets/manifests", "tools/empire_asset_forge/catalog", "tools/empire_asset_forge/incoming",
                "tools/empire_asset_forge/approved", "tools/empire_asset_forge/rejected",
                "tools/empire_asset_forge/reports"]
        for d in dirs:
            p = self.root / d
            fresh = not p.exists()
            p.mkdir(parents=True, exist_ok=True)
            if not any(p.iterdir()):          # pasta vazia some do git sem o .gitkeep
                (p / ".gitkeep").write_text("")
                fresh = True
            if fresh:
                made.append(d)
        if not self.catalog_path.is_file():
            self.save({"schema": SCHEMA, "repo_public": True, "assets": []})
            made.append("catalog/assets.json")
        if not self.game_catalog_path.is_file():
            self.write_game_catalog(self.load())
            made.append("assets/manifests/game_catalog.json")
        return made

    def add(self, src: Path, *, asset_id: str, name: str, category: str, author: str, url: str,
            license_name: str, proof: Path | None, commercial: bool = True, redistribution: bool = True,
            texture_max: int | None = None, notes: str = "") -> dict:
        data = self.load()
        if self.find(data, asset_id):
            raise ValueError(f"já existe um asset com id {asset_id}")
        cat = CATEGORIES.get(category)
        if not cat:
            raise ValueError(f"categoria desconhecida: {category}")
        src = Path(src)
        if not src.is_file():
            raise ValueError(f"arquivo não encontrado: {src}")
        dest_rel = Path(cat.folder) / (asset_id + src.suffix.lower())
        dest = self.root / dest_rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        if dest.exists():
            raise ValueError(f"destino já existe: {dest_rel.as_posix()}")
        shutil.copy2(src, dest)
        proof_rel = ""
        if proof:
            proof = Path(proof)
            if not proof.is_file():
                dest.unlink()
                raise ValueError(f"arquivo de prova da licença não encontrado: {proof}")
            lic_dir = self.root / "assets" / "licenses"
            lic_dir.mkdir(parents=True, exist_ok=True)
            pdest = lic_dir / f"{asset_id}_licenca{proof.suffix.lower() or '.txt'}"
            shutil.copy2(proof, pdest)
            proof_rel = pdest.relative_to(self.root).as_posix()
        item = {
            "id": asset_id, "name": name, "category": category,
            "file": dest_rel.as_posix(), "format": dest.suffix.lower().lstrip("."),
            "license": {"author": author, "source_url": url, "license_name": license_name,
                        "commercial_use": commercial, "redistribution_allowed": redistribution,
                        "verified_on": self.today.isoformat(), "proof": proof_rel},
            "optimization": {"target": "android", "lod": False,
                             "texture_max_size": texture_max or (cat.tex_budget or 0)},
            "status": "pending", "sha256": sha256(dest),
        }
        if notes:
            item["notes"] = notes
        data["assets"].append(item)
        self.save(data)
        return item

    def approve(self, asset_id: str) -> tuple[bool, list[Issue]]:
        data = self.load()
        item = self.find(data, asset_id)
        if not item:
            raise ValueError(f"asset não encontrado: {asset_id}")
        if item.get("status") == "rejected":
            raise ValueError("asset rejeitado; cadastre de novo com 'add'")
        # Reaprovar é como se atualiza o hash depois de uma troca revisada do arquivo.
        trial = dict(item)
        trial.pop("sha256", None)
        issues, stats = self.validate_entry(trial, data.get("repo_public", True), as_approved=True)
        issues = [i for i in issues if "sem hash" not in i.msg]
        if any(i.level == "erro" for i in issues):
            return False, issues
        item["sha256"] = stats["sha256"]
        item["status"] = "approved"
        item["approved_on"] = self.today.isoformat()
        item.pop("reject_reason", None)
        self.save(data)
        return True, issues

    def reject(self, asset_id: str, reason: str) -> None:
        data = self.load()
        item = self.find(data, asset_id)
        if not item:
            raise ValueError(f"asset não encontrado: {asset_id}")
        path = self.root / str(item.get("file", ""))
        if path.is_file():
            target = self.eaf / "rejected" / path.name
            shutil.move(str(path), str(target))
            item["rejected_file"] = target.relative_to(self.root).as_posix()
        item["status"] = "rejected"
        item["reject_reason"] = reason
        self.save(data)

    def write_game_catalog(self, data: dict) -> dict:
        assets, credits = {}, []
        for a in sorted((a for a in data["assets"] if a.get("status") == "approved"), key=lambda a: a["id"]):
            lic = a["license"]
            assets[a["id"]] = {"name": a["name"], "category": a["category"], "path": "res://" + a["file"],
                               "credit": f"{a['name']} — {lic['author']} ({lic['license_name']})"}
            credits.append({"id": a["id"], "name": a["name"], "author": lic["author"],
                            "license": lic["license_name"], "url": lic["source_url"],
                            "attribution_required": LICENSES.get(lic["license_name"], {}).get("attribution", True)})
        out = {"schema": SCHEMA, "assets": assets, "credits": credits}
        self.game_catalog_path.parent.mkdir(parents=True, exist_ok=True)
        self.game_catalog_path.write_text(json.dumps(out, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        lines = ["# Créditos de assets externos", "",
                 "Gerado pelo Empire Asset Forge (`python3 tools/empire_asset_forge/eaf.py export`). Não edite à mão.", ""]
        if credits:
            lines += ["| Asset | Autor | Licença | Origem |", "|---|---|---|---|"]
            for c in credits:
                lines.append(f"| {c['name']} | {c['author']} | {c['license']} | {c['url']} |")
        else:
            lines.append("Nenhum asset externo aprovado até agora.")
        self.credits_path.parent.mkdir(parents=True, exist_ok=True)
        self.credits_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return out

    def export(self) -> tuple[bool, dict]:
        res = self.validate_all()
        if not res["ok"]:
            return False, res
        self.write_game_catalog(self.load())
        return True, res

    def report(self) -> tuple[Path, Path, dict]:
        res = self.validate_all()
        rep = self.eaf / "reports"
        rep.mkdir(parents=True, exist_ok=True)
        counts = {s: 0 for s in STATUSES}
        for r in res["results"]:
            counts[r["status"]] = counts.get(r["status"], 0) + 1
        md = [f"# Relatório do Empire Asset Forge — {self.today.isoformat()}", "",
              f"Resultado: **{'APROVADO' if res['ok'] else 'REPROVADO'}** · {res['total']} itens "
              f"({counts['approved']} aprovados, {counts['pending']} pendentes, {counts['rejected']} rejeitados)", ""]
        for i in res["catalog_issues"]:
            md.append(f"- Catálogo — {i}")
        for r in res["results"]:
            tag = "OK" if not any(i.level == "erro" for i in r["issues"]) else "ERROS"
            md.append(f"\n## {r['id']} — {r['status']} — {tag}")
            s = r["stats"]
            if s:
                md.append("Triângulos: {} · Materiais: {} · Maior textura: {}px · Tamanho: {:.2f} MB".format(
                    s.get("triangles", "—"), s.get("materials", "—"), s.get("max_texture", "—"), s.get("bytes", 0) / 1048576))
            md += [f"- {i}" for i in r["issues"]]
        mdp, jp = rep / "latest.md", rep / "latest.json"
        mdp.write_text("\n".join(md) + "\n", encoding="utf-8")
        jp.write_text(json.dumps(res, ensure_ascii=False, indent=2, default=lambda o: {"level": o.level, "msg": o.msg}) + "\n", encoding="utf-8")
        return mdp, jp, res


# ───────────────────────── linha de comando ─────────────────────────

def print_validation(res: dict) -> None:
    for i in res["catalog_issues"]:
        print(f"[CATÁLOGO] {i}")
    for r in res["results"]:
        errors = [i for i in r["issues"] if i.level == "erro"]
        if r["status"] == "rejected":
            print(f"[REJEITADO] {r['id']}")
        elif errors:
            print(f"[REPROVADO] {r['id']} ({r['status']})")
        else:
            print(f"[OK] {r['id']} ({r['status']}) SHA256={r['stats'].get('sha256', '')[:12]}")
        for i in r["issues"]:
            print(f"    - {i}")
    approved = sum(1 for r in res["results"] if r["status"] == "approved" and not any(i.level == "erro" for i in r["issues"]))
    print(f"Resultado: {'OK' if res['ok'] else 'FALHOU'} — {res['total']} itens, {approved} aprovados válidos, {res['failed']} com erro")


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="eaf", description="Empire Asset Forge — catálogo e validação de assets")
    p.add_argument("--root", default=str(DEFAULT_ROOT), help="raiz do projeto (padrão: este repositório)")
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("init", help="cria pastas e catálogo vazio")
    ls = sub.add_parser("list", help="lista o catálogo")
    ls.add_argument("--status", choices=STATUSES)
    ls.add_argument("--category", choices=list(CATEGORIES))
    v = sub.add_parser("validate", help="valida o catálogo (falha se algum aprovado tiver erro)")
    v.add_argument("--strict", action="store_true", help="pendentes com erro também reprovam")
    a = sub.add_parser("add", help="registra um arquivo novo como pendente")
    a.add_argument("file")
    a.add_argument("--id", required=True)
    a.add_argument("--name", required=True)
    a.add_argument("--category", required=True, choices=list(CATEGORIES))
    a.add_argument("--author", required=True)
    a.add_argument("--url", required=True, help="página do recurso (ou 'local' se for obra própria)")
    a.add_argument("--license", required=True, dest="license_name")
    a.add_argument("--proof", help="cópia da licença/página de origem (txt, pdf, png)")
    a.add_argument("--no-commercial", action="store_true")
    a.add_argument("--no-redistribution", action="store_true")
    a.add_argument("--texture-max", type=int)
    a.add_argument("--notes", default="")
    ap = sub.add_parser("approve", help="valida e aprova (grava o hash)")
    ap.add_argument("id")
    rj = sub.add_parser("reject", help="rejeita e move o arquivo para rejected/")
    rj.add_argument("id")
    rj.add_argument("--reason", required=True)
    sub.add_parser("export", help="gera o catálogo do jogo e os créditos (só aprovados)")
    sub.add_parser("report", help="grava reports/latest.md e latest.json")
    return p


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    forge = Forge(Path(args.root))
    try:
        if args.cmd == "init":
            made = forge.init()
            print("Criado: " + ", ".join(made) if made else "Nada a criar; estrutura já existe.")
        elif args.cmd == "list":
            for a in forge.load()["assets"]:
                if args.status and a.get("status") != args.status:
                    continue
                if args.category and a.get("category") != args.category:
                    continue
                print(f"{a.get('id'):<32} {a.get('category'):<10} {a.get('status', 'pending'):<9} {a.get('license', {}).get('license_name', '?')}")
        elif args.cmd == "validate":
            res = forge.validate_all(strict=args.strict)
            print_validation(res)
            return 0 if res["ok"] else 1
        elif args.cmd == "add":
            proof = Path(args.proof) if args.proof else None
            item = forge.add(Path(args.file), asset_id=args.id, name=args.name, category=args.category,
                             author=args.author, url=args.url, license_name=args.license_name, proof=proof,
                             commercial=not args.no_commercial, redistribution=not args.no_redistribution,
                             texture_max=args.texture_max, notes=args.notes)
            print(f"Registrado como pendente: {item['id']} -> {item['file']}\nPróximo passo: eaf.py validate && eaf.py approve {item['id']}")
        elif args.cmd == "approve":
            ok, issues = forge.approve(args.id)
            for i in issues:
                print(f"  - {i}")
            print(f"{'Aprovado' if ok else 'NÃO aprovado'}: {args.id}")
            return 0 if ok else 1
        elif args.cmd == "reject":
            forge.reject(args.id, args.reason)
            print(f"Rejeitado: {args.id}")
        elif args.cmd == "export":
            ok, res = forge.export()
            if not ok:
                print_validation(res)
                print("Exportação cancelada: corrija os erros acima.")
                return 1
            print(f"Exportado: {forge.game_catalog_path.relative_to(forge.root).as_posix()} e docs/CREDITS_ASSETS.md")
        elif args.cmd == "report":
            mdp, jp, res = forge.report()
            print(f"Relatório: {mdp.relative_to(forge.root).as_posix()} ({'APROVADO' if res['ok'] else 'REPROVADO'})")
            return 0 if res["ok"] else 1
    except (ValueError, OSError) as e:
        print(f"Erro: {e}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
