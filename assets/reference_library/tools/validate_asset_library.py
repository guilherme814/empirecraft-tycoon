#!/usr/bin/env python3
"""Validate a local 3D reference-asset library without modifying game assets."""
from __future__ import annotations
import csv, json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "catalog.json"
CREDITS = ROOT / "ASSET_CREDITS.csv"
ALLOWED = {".glb", ".gltf", ".obj", ".fbx", ".blend", ".png", ".jpg", ".jpeg", ".webp", ".svg", ".exr", ".hdr"}
BAD_LICENSE = {"unknown", "unlicensed", "nc", "nd", "cc-by-nc", "cc-by-nd", "all-rights-reserved"}

def main() -> int:
    errors, warnings = [], []
    if not CATALOG.exists():
        errors.append("catalog.json ausente")
        data = {"assets": []}
    else:
        try: data = json.loads(CATALOG.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"catalog.json inválido: {exc}")
            data = {"assets": []}
    assets = data.get("assets", [])
    seen = set()
    for item in assets:
        asset_id = item.get("id", "")
        rel = item.get("path", "")
        if not asset_id or asset_id in seen: errors.append(f"id ausente/duplicado: {asset_id}")
        seen.add(asset_id)
        if not rel: errors.append(f"{asset_id}: path ausente"); continue
        path = (ROOT / rel).resolve()
        if ROOT.resolve() not in path.parents: errors.append(f"{asset_id}: path fora da biblioteca"); continue
        if not path.is_file(): errors.append(f"{asset_id}: arquivo não encontrado: {rel}"); continue
        if path.suffix.lower() not in ALLOWED: warnings.append(f"{asset_id}: extensão não reconhecida")
        if item.get("source_type") == "external" and str(item.get("license", "unknown")).lower() in BAD_LICENSE:
            errors.append(f"{asset_id}: licença ausente ou incompatível")
        if item.get("source_type") == "original" and not item.get("author"):
            errors.append(f"{asset_id}: asset original sem autor/crédito")
    if CREDITS.exists():
        with CREDITS.open(encoding="utf-8", newline="") as f:
            for row_num, row in enumerate(csv.DictReader(f), start=2):
                if not all(row.get(k, "").strip() for k in ("file", "author", "source_url", "license")):
                    errors.append(f"ASSET_CREDITS.csv linha {row_num}: campos obrigatórios incompletos")
    else: errors.append("ASSET_CREDITS.csv ausente")
    for msg in warnings: print("WARN:", msg)
    for msg in errors: print("ERROR:", msg)
    print(f"Resumo: {len(assets)} assets catalogados; {len(errors)} erros; {len(warnings)} avisos.")
    return 1 if errors else 0

if __name__ == "__main__":
    sys.exit(main())
