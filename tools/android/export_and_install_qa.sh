#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
APK_PATH="${1:-$ROOT/build/EmpireCraft-qa.apk}"
VERSION_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/empirecraft-tycoon/qa_version_code"
PRESET="$ROOT/export_presets.cfg"
TEMP_PRESET="$(mktemp)"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot não encontrado. Defina GODOT_BIN com o executável Godot 4.2.1." >&2
  exit 2
fi
mkdir -p "$(dirname "$VERSION_FILE")" "$(dirname "$APK_PATH")"
QA_KEYSTORE="${EMPIRECRAFT_QA_KEYSTORE:-$HOME/.android/debug.keystore}"
QA_ALIAS="${EMPIRECRAFT_QA_KEYSTORE_ALIAS:-androiddebugkey}"
QA_PASS="${EMPIRECRAFT_QA_KEYSTORE_PASSWORD:-android}"
if [[ -z "${GODOT_ANDROID_KEYSTORE_DEBUG_PATH:-}" ]]; then
  mkdir -p "$(dirname "$QA_KEYSTORE")"
  if [[ ! -f "$QA_KEYSTORE" ]]; then
    if ! command -v keytool >/dev/null 2>&1; then
      echo "keytool não encontrado. Instale um JDK 17 para gerar a chave QA local." >&2
      exit 2
    fi
    keytool -genkey -v -keystore "$QA_KEYSTORE" -storepass "$QA_PASS" -alias "$QA_ALIAS" \
      -keypass "$QA_PASS" -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=EmpireCraft QA,O=Open Testing,C=BR"
  fi
  export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$QA_KEYSTORE"
  export GODOT_ANDROID_KEYSTORE_DEBUG_USER="$QA_ALIAS"
  export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="$QA_PASS"
fi
cp "$PRESET" "$TEMP_PRESET"
restore_preset() { cp "$TEMP_PRESET" "$PRESET"; rm -f "$TEMP_PRESET"; }
trap restore_preset EXIT

CURRENT_CODE="$(grep -m1 '^version/code=' "$PRESET" | cut -d= -f2)"
LAST_CODE=0
if [[ -f "$VERSION_FILE" ]]; then LAST_CODE="$(cat "$VERSION_FILE")"; fi
NEXT_CODE=$(( CURRENT_CODE > LAST_CODE ? CURRENT_CODE + 1 : LAST_CODE + 1 ))
if [[ "$NEXT_CODE" -ge 2100000000 ]]; then
  echo "Limite de versionCode do Android atingido." >&2
  exit 2
fi
python3 - "$PRESET" "$NEXT_CODE" <<'PY'
from pathlib import Path
import re, sys
path = Path(sys.argv[1])
code = sys.argv[2]
text = path.read_text(encoding="utf-8")
updated, count = re.subn(r"(?m)^version/code=\d+$", f"version/code={code}", text, count=1)
if count != 1:
    raise SystemExit("Não foi possível atualizar version/code no preset Android")
path.write_text(updated, encoding="utf-8")
PY

"$GODOT_BIN" --headless --path "$ROOT" --export-debug Android "$APK_PATH"
test -s "$APK_PATH"
printf '%s\n' "$NEXT_CODE" > "$VERSION_FILE"
restore_preset
trap - EXIT
bash "$ROOT/tools/android/install_qa.sh" "$APK_PATH"
