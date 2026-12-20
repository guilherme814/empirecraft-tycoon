#!/usr/bin/env python3
"""Static security gate for Device Empire's source repository."""
from __future__ import annotations
import re, subprocess, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
FORBIDDEN_SUFFIXES = {".jks", ".keystore", ".p12", ".pfx", ".p8"}
SECRET_PATTERNS = [
 re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
 re.compile(rb"\bgh[pousr]_[A-Za-z0-9]{20,}\b"),
 re.compile(rb"\bgithub_pat_[A-Za-z0-9_]{30,}\b"),
 re.compile(rb"\bAKIA[0-9A-Z]{16}\b"),
 re.compile(rb"AIza[0-9A-Za-z_-]{30,}"),
]
def tracked_files(root=ROOT):
 try:
  out=subprocess.run(["git","ls-files","-z"],cwd=root,check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
  return [root/n for n in out.stdout.decode("utf-8","replace").split("\0") if n and (root/n).is_file()]
 except (OSError,subprocess.CalledProcessError):
  return [p for p in root.rglob("*") if p.is_file() and ".git" not in p.parts]
def audit(root=ROOT,files=None):
 errors=[]; warnings=[]
 files=tracked_files(root) if files is None else files
 for path in files:
  rel=path.relative_to(root).as_posix()
  if path.suffix.lower() in FORBIDDEN_SUFFIXES:
   errors.append(f"material de chave/keystore versionado: {rel}"); continue
  if path.suffix.lower() in {".png",".jpg",".jpeg",".webp",".apk",".aab",".zip"}: continue
  try: data=path.read_bytes()
  except OSError: continue
  if any(p.search(data) for p in SECRET_PATTERNS):
   errors.append(f"possível segredo/chave privada em: {rel}")
 preset=root/"export_presets.cfg"
 if not preset.is_file(): errors.append("export_presets.cfg ausente")
 else:
  cfg=preset.read_text(encoding="utf-8",errors="replace")
  if 'package/unique_name="com.empirecraft.tycoon"' not in cfg: errors.append("identificador Android do pacote mudou inesperadamente")
  if "package/signed=true" not in cfg: errors.append("assinatura Android não habilitada")
  if "encrypt_pck=false" in cfg: warnings.append("PCK não criptografado: requer templates Godot personalizados; não ativar com templates oficiais.")
 return errors,warnings
def main():
 errors,warnings=audit()
 for w in warnings: print("AVISO:",w)
 for e in errors: print("ERRO:",e)
 if errors: print(f"SECURITY AUDIT FAILED: {len(errors)} problema(s)"); return 1
 print(f"SECURITY AUDIT PASSED (avisos informativos: {len(warnings)})"); return 0
if __name__=="__main__": sys.exit(main())
