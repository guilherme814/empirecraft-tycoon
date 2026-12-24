#!/usr/bin/env python3
"""Registra um asset baixado (GLB, textura, áudio...) no projeto, de forma auditável.

Uso (exemplo):
  python3 -I tools/assets/intake.py --file ~/Downloads/office_chair.glb --id polyhaven_office_chair \
      --kind model --author "Poly Haven" --source-url https://polyhaven.com/a/office_chair \
      --license CC0-1.0 --license-file ~/Downloads/LICENSE.txt --dest assets/models/office

O que faz: confere a licença contra a lista permitida (CC0, CC-BY, MIT...), copia o arquivo e o texto da
licença para o repositório, calcula o SHA-256 e cria a entrada em assets/licenses/registry.json.
Depois regenera assets/licenses/registry.csv. Nada é baixado: o arquivo precisa estar no disco.
"""
import argparse
import csv
import datetime
import hashlib
import json
import os
import pathlib
import shutil
import sys

ROOT = pathlib.Path(os.environ.get("EAF_ROOT", pathlib.Path(__file__).resolve().parents[2]))
ALLOWED = {"CC0-1.0", "CC-BY-4.0", "MIT", "Apache-2.0", "BSD-3-Clause", "Zlib"}
CSV_FIELDS = ["asset_id", "nome", "autor", "fonte_url", "licenca", "data", "arquivo_licenca", "arquivos", "sha256", "uso_no_jogo"]


def sha256(p: pathlib.Path) -> str:
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def export_csv(root: pathlib.Path = ROOT) -> None:
    reg = json.loads((root / "assets/licenses/registry.json").read_text(encoding="utf-8"))
    out = root / "assets/licenses/registry.csv"
    with open(out, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(CSV_FIELDS)
        for e in reg["entries"]:
            hashes = e.get("sha256") or {}
            w.writerow([
                e["id"], e.get("description", ""), e.get("author", ""), e.get("source_url") or "",
                e.get("license", ""), e.get("date_added", ""), e.get("license_file") or "",
                ";".join(e.get("paths", [])), ";".join(f"{k}={v}" for k, v in sorted(hashes.items())),
                e.get("used_in", ""),
            ])


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--file", required=True, action="append", help="arquivo(s) a registrar (repita a opção)")
    ap.add_argument("--id", required=True)
    ap.add_argument("--kind", required=True, choices=["model", "texture", "material", "hdri", "audio", "font"])
    ap.add_argument("--description", default="")
    ap.add_argument("--author", required=True)
    ap.add_argument("--source-url", required=True, help="página do asset (não o link direto do arquivo)")
    ap.add_argument("--license", required=True)
    ap.add_argument("--license-file", required=True, help="texto da licença salvo da página/pacote")
    ap.add_argument("--attribution", default="", help="obrigatório para CC-BY")
    ap.add_argument("--dest", required=True, help="pasta dentro de assets/ onde o arquivo ficará")
    ap.add_argument("--used-in", default="", help="onde o asset será usado no jogo")
    a = ap.parse_args()

    if a.license not in ALLOWED:
        print(f"ERRO: licença não permitida: {a.license!r}. Permitidas: {sorted(ALLOWED)}")
        return 1
    if a.license == "CC-BY-4.0" and not a.attribution:
        print("ERRO: CC-BY exige --attribution")
        return 1
    if not a.source_url.startswith("https://"):
        print("ERRO: --source-url precisa ser https://")
        return 1
    dest = (ROOT / a.dest).resolve()
    if ROOT.resolve() / "assets" not in dest.parents and dest != ROOT.resolve() / "assets":
        print("ERRO: --dest precisa estar dentro de assets/")
        return 1
    lic_src = pathlib.Path(a.license_file).expanduser()
    if not lic_src.is_file() or lic_src.stat().st_size < 20:
        print("ERRO: arquivo de licença ausente ou vazio")
        return 1
    reg_path = ROOT / "assets/licenses/registry.json"
    reg = json.loads(reg_path.read_text(encoding="utf-8"))
    if any(e["id"] == a.id for e in reg["entries"]):
        print(f"ERRO: id já registrado: {a.id}")
        return 1
    dest.mkdir(parents=True, exist_ok=True)
    lic_dst = ROOT / "assets/licenses" / f"{a.id}.LICENSE.txt"
    shutil.copyfile(lic_src, lic_dst)
    paths, hashes = [], {}
    for fp in a.file:
        src = pathlib.Path(fp).expanduser()
        if not src.is_file():
            print(f"ERRO: arquivo não encontrado: {src}")
            return 1
        dst = dest / src.name
        shutil.copyfile(src, dst)
        rel = dst.relative_to(ROOT.resolve()).as_posix()
        paths.append(rel)
        hashes[rel] = sha256(dst)
    entry = {
        "id": a.id, "kind": a.kind, "description": a.description or a.id, "author": a.author,
        "source_url": a.source_url, "license": a.license,
        "license_file": lic_dst.relative_to(ROOT.resolve()).as_posix(),
        "date_added": datetime.date.today().isoformat(), "commercial_use": True, "redistribution": True,
        "paths": paths, "sha256": hashes, "used_in": a.used_in,
    }
    if a.attribution:
        entry["attribution"] = a.attribution
    reg["entries"].append(entry)
    reg_path.write_text(json.dumps(reg, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    export_csv(ROOT)
    print(f"Registrado: {a.id} ({len(paths)} arquivo(s)). Rode: python3 -I tools/assets/validate_registry.py")
    return 0


if __name__ == "__main__":
    sys.exit(main())
