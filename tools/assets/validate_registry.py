#!/usr/bin/env python3
"""Valida o catálogo e o registro de licenças.

Regras:
- toda entrada do registro tem campos obrigatórios;
- licenças bloqueadas (NC, ND, SA, GPL, desconhecida, proprietária) reprovam;
- entradas 'Original' dispensam URL; as demais exigem source_url e cópia da licença;
- todo arquivo de modelo/textura/áudio/fonte sob assets/ precisa estar coberto por uma entrada;
- caminhos citados nas entradas precisam existir.
Uso: python3 -I tools/assets/validate_registry.py
"""
import hashlib
import json
import pathlib
import sys

import importlib.util
import os

ROOT = pathlib.Path(os.environ.get("EAF_ROOT", pathlib.Path(__file__).resolve().parents[2]))
BLOCKED = ("NC", "ND", "SA", "GPL")
ALLOWED = {"Original", "CC0-1.0", "CC-BY-4.0", "MIT", "Apache-2.0", "BSD-3-Clause", "Zlib"}
REQUIRED = ["id", "kind", "description", "author", "license", "date_added", "commercial_use", "redistribution", "paths"]
ASSET_EXT = {".glb", ".gltf", ".png", ".jpg", ".jpeg", ".webp", ".ogg", ".wav", ".mp3", ".ttf", ".otf", ".exr", ".hdr"}


def main() -> int:
    errors: list[str] = []
    reg = json.loads((ROOT / "assets/licenses/registry.json").read_text(encoding="utf-8"))
    json.loads((ROOT / "assets/catalog/sources.json").read_text(encoding="utf-8"))
    covered: list[pathlib.Path] = []
    ids = set()
    for e in reg["entries"]:
        eid = e.get("id", "?")
        for k in REQUIRED:
            if k not in e:
                errors.append(f"{eid}: campo obrigatório ausente: {k}")
        if eid in ids:
            errors.append(f"{eid}: id duplicado")
        ids.add(eid)
        lic = str(e.get("license", ""))
        if lic not in ALLOWED:
            errors.append(f"{eid}: licença não permitida: {lic!r}")
        if any(tok in lic.split("-") for tok in BLOCKED):
            errors.append(f"{eid}: licença com restrição: {lic}")
        if e.get("commercial_use") is not True or e.get("redistribution") is not True:
            errors.append(f"{eid}: uso comercial e redistribuição precisam estar confirmados")
        if lic != "Original":
            if not e.get("source_url"):
                errors.append(f"{eid}: source_url obrigatório para asset de terceiros")
            lf = e.get("license_file")
            if not lf or not (ROOT / lf).exists():
                errors.append(f"{eid}: cópia da licença ausente (license_file)")
            if lic == "CC-BY-4.0" and not e.get("attribution"):
                errors.append(f"{eid}: CC-BY exige texto de atribuição")
        for p in e.get("paths", []):
            pp = ROOT / p
            if not pp.exists():
                errors.append(f"{eid}: caminho inexistente: {p}")
            covered.append(pp)
        # integridade: arquivo de terceiros alterado depois do registro reprova até nova revisão
        for rel, want in (e.get("sha256") or {}).items():
            fp = ROOT / rel
            if fp.is_file() and hashlib.sha256(fp.read_bytes()).hexdigest() != want:
                errors.append(f"{eid}: SHA-256 diferente do registrado: {rel} (revisar e registrar de novo)")
        if lic != "Original" and not e.get("sha256"):
            errors.append(f"{eid}: asset de terceiros precisa de sha256 (use tools/assets/intake.py)")
    for f in (ROOT / "assets").rglob("*"):
        if f.is_file() and f.suffix.lower() in ASSET_EXT:
            if not any(f == c or c in f.parents for c in covered):
                errors.append(f"arquivo sem registro de licença: {f.relative_to(ROOT)}")
    # o CSV (formato do plano) precisa refletir o JSON
    spec = importlib.util.spec_from_file_location("eaf_intake", pathlib.Path(__file__).with_name("intake.py"))
    intake = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(intake)
    csv_path = ROOT / "assets/licenses/registry.csv"
    old = csv_path.read_text(encoding="utf-8") if csv_path.exists() else ""
    intake.export_csv(ROOT)
    new = csv_path.read_text(encoding="utf-8")
    if old != new:
        errors.append("registry.csv estava desatualizado (foi regenerado; faça commit)")
    if errors:
        print("REGISTRO DE LICENÇAS: FALHOU")
        for er in errors:
            print(" -", er)
        return 1
    print(f"REGISTRO DE LICENÇAS: OK ({len(reg['entries'])} entradas)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
