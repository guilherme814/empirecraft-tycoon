#!/usr/bin/env python3
"""Autoteste do fluxo de registro: cria um projeto temporário, registra um GLB falso, adultera e confere as reprovações."""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
REPO = HERE.parents[1]


def run(env_root, *args):
    env = dict(os.environ, EAF_ROOT=str(env_root))
    return subprocess.run([sys.executable, "-I", *args], env=env, capture_output=True, text=True)


def main() -> int:
    fails = []
    with tempfile.TemporaryDirectory() as td:
        root = pathlib.Path(td) / "proj"
        (root / "assets/licenses").mkdir(parents=True)
        (root / "assets/catalog").mkdir(parents=True)
        shutil.copy(REPO / "assets/catalog/sources.json", root / "assets/catalog/sources.json")
        (root / "assets/licenses/registry.json").write_text(json.dumps({"version": 1, "entries": []}), encoding="utf-8")
        glb = pathlib.Path(td) / "cadeira.glb"
        glb.write_bytes(b"glTF" + b"\0" * 64)
        lic = pathlib.Path(td) / "LICENSE.txt"
        lic.write_text("CC0 1.0 Universal - texto de teste da licença", encoding="utf-8")
        base = ["--file", str(glb), "--id", "teste_cadeira", "--kind", "model", "--author", "Autor Teste",
                "--source-url", "https://exemplo.org/a/cadeira", "--license", "CC0-1.0", "--license-file", str(lic),
                "--dest", "assets/models/office"]
        r = run(root, str(HERE / "intake.py"), *base)
        if r.returncode != 0:
            fails.append("registro válido foi recusado: " + r.stdout + r.stderr)
        r = run(root, str(HERE / "validate_registry.py"))
        if r.returncode != 0:
            fails.append("registro válido não passou na validação: " + r.stdout)
        r = run(root, str(HERE / "intake.py"), *base)
        if r.returncode == 0:
            fails.append("id duplicado foi aceito")
        bad = [a if a != "CC0-1.0" else "CC-BY-NC-4.0" for a in base]
        bad[bad.index("teste_cadeira")] = "teste_nc"
        if run(root, str(HERE / "intake.py"), *bad).returncode == 0:
            fails.append("licença NC foi aceita")
        (root / "assets/models/office/cadeira.glb").write_bytes(b"glTF" + b"\1" * 64)
        r = run(root, str(HERE / "validate_registry.py"))
        if r.returncode == 0 or "SHA-256" not in r.stdout:
            fails.append("arquivo adulterado não foi detectado")
    if fails:
        print("AUTOTESTE DO REGISTRO: FALHOU")
        for f in fails:
            print(" -", f)
        return 1
    print("AUTOTESTE DO REGISTRO: OK (5 cenários)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
