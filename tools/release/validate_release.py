#!/usr/bin/env python3
"""Validate the Android APK against Godot project/export metadata and optionally emit updater manifest."""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path


def read_value(pattern: str, content: str, label: str) -> str:
    match = re.search(pattern, content, re.MULTILINE)
    if not match:
        raise ValueError(f"Não foi possível ler {label}")
    return match.group(1)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", type=Path, required=True)
    parser.add_argument("--preset", type=Path, required=True)
    parser.add_argument("--apk", type=Path, required=True)
    parser.add_argument("--aapt", type=Path, required=True)
    parser.add_argument("--manifest-out", type=Path)
    parser.add_argument("--apk-url", default="")
    parser.add_argument("--notes-file", type=Path)
    parser.add_argument("--min-save", type=int, default=1)
    args = parser.parse_args()

    try:
        project = args.project.read_text(encoding="utf-8")
        preset = args.preset.read_text(encoding="utf-8")
        if not args.apk.is_file() or args.apk.stat().st_size < 1024:
            raise ValueError("APK ausente ou pequeno demais")

        project_version = read_value(r'^config/version="([^"]+)"', project, "config/version")
        preset_version = read_value(r'^version/name="([^"]+)"', preset, "version/name")
        version_code = int(read_value(r"^version/code=(\d+)", preset, "version/code"))
        package_name = read_value(r'^package/unique_name="([^"]+)"', preset, "package id")
        save_version = int(read_value(r"^const SAVE_VERSION := (\d+)", Path("src/core/Company.gd").read_text(encoding="utf-8"), "SAVE_VERSION"))

        if project_version != preset_version:
            raise ValueError(f"Versões divergentes: project.godot={project_version}, export_presets.cfg={preset_version}")
        if version_code <= 0:
            raise ValueError("version/code precisa ser positivo")
        if save_version < args.min_save:
            raise ValueError("SAVE_VERSION não pode retroceder")

        result = subprocess.run(
            [str(args.aapt), "dump", "badging", str(args.apk)],
            check=True, capture_output=True, text=True,
        )
        apk_package = read_value(r"^package: name='([^']+)'", result.stdout, "package id do APK")
        apk_code = int(read_value(r"^package:.*?versionCode='(\d+)'", result.stdout, "versionCode do APK"))
        apk_version = read_value(r"^package:.*?versionName='([^']+)'", result.stdout, "versionName do APK")
        if (apk_package, apk_code, apk_version) != (package_name, version_code, project_version):
            raise ValueError(
                "Metadados do APK divergentes: "
                f"package={apk_package}, code={apk_code}, version={apk_version}"
            )

        digest = hashlib.sha256(args.apk.read_bytes()).hexdigest()
        print(f"APK validado: {package_name} v{project_version} (code {version_code}), SHA-256 {digest}")

        if args.manifest_out:
            if not args.apk_url.startswith("https://"):
                raise ValueError("Manifesto exige URL HTTPS do APK")
            notes = args.notes_file.read_text(encoding="utf-8").splitlines()[0].strip() if args.notes_file else ""
            manifest = {
                "version": project_version,
                "code": version_code,
                "apk_url": args.apk_url,
                "sha256": digest,
                "min_save": save_version,
                "notes": notes,
            }
            args.manifest_out.parent.mkdir(parents=True, exist_ok=True)
            args.manifest_out.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
            print(f"Manifesto criado: {args.manifest_out}")
        return 0
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        print(f"ERRO: {exc}", file=sys.stderr)
        if isinstance(exc, subprocess.CalledProcessError):
            print(exc.stderr, file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
