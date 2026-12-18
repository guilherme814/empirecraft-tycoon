#!/usr/bin/env bash
set -euo pipefail

APK_PATH="${1:-build/EmpireCraft.apk}"
PACKAGE_ID="com.empirecraft.tycoon"

if [[ ! -f "$APK_PATH" ]]; then
  echo "APK não encontrado: $APK_PATH" >&2
  exit 2
fi
if ! command -v adb >/dev/null 2>&1; then
  echo "ADB não encontrado. Instale Android Platform Tools e adicione adb ao PATH." >&2
  exit 2
fi

adb start-server >/dev/null
ADB=(adb)
if [[ -n "${ANDROID_SERIAL:-}" ]]; then
  ADB+=( -s "$ANDROID_SERIAL" )
  if [[ "$("${ADB[@]}" get-state 2>/dev/null || true)" != "device" ]]; then
    echo "ANDROID_SERIAL não identifica um dispositivo autorizado." >&2
    exit 3
  fi
else
  DEVICE_COUNT="$(adb devices | awk 'NR > 1 && $2 == "device" { n++ } END { print n+0 }')"
  if [[ "$DEVICE_COUNT" -eq 0 ]]; then
    echo "Nenhum dispositivo Android autorizado. Ative a depuração USB e autorize este computador." >&2
    exit 3
  fi
  if [[ "$DEVICE_COUNT" -gt 1 ]]; then
    echo "Há mais de um dispositivo conectado. Defina ANDROID_SERIAL com o serial desejado." >&2
    exit 3
  fi
fi

INSTALLED_PATH="$("${ADB[@]}" shell pm path "$PACKAGE_ID" 2>/dev/null || true)"
if [[ "$INSTALLED_PATH" == package:* ]]; then
  echo "Atualizando a instalação existente sem desinstalar; dados locais serão preservados..."
  if ! "${ADB[@]}" install -r "$APK_PATH"; then
    echo "O Android recusou a atualização. Verifique assinatura compatível e versionCode superior." >&2
    echo "Nenhum comando de desinstalação foi executado; o save existente permanece no aparelho." >&2
    exit 4
  fi
else
  echo "Instalação inicial..."
  "${ADB[@]}" install "$APK_PATH"
fi

echo "APK instalado. Abra o EmpireCraft Tycoon normalmente."
