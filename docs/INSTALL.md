# Instalação e atualização

## Android
1. Baixe o APK da release oficial: https://github.com/guilherme814/empirecraft-tycoon/releases/tag/latest-build
2. Abra o APK no navegador ou gerenciador de arquivos.
3. Se o Android bloquear, toque em Configurações no aviso e habilite **Permitir desta fonte** para o aplicativo que está abrindo o APK.
4. Volte ao instalador e confirme.

## Atualizações sem conflito
O Android só instala uma atualização sobre o aplicativo existente quando **package name**, **assinatura** e **versionCode** são compatíveis. O pacote oficial é `com.empirecraft.tycoon`. Cada atualização deve aumentar `version/code` em `export_presets.cfg` e `Rules.VERSION_CODE`.

**A chave de assinatura precisa ser persistente entre builds.** Configure os GitHub Actions Secrets:
- `ANDROID_KEYSTORE_BASE64`: keystore de lançamento codificada em Base64.
- `ANDROID_KEYSTORE_ALIAS`: alias da chave.
- `ANDROID_KEYSTORE_PASSWORD`: senha da keystore/chave.

Sem esses secrets, o workflow gera apenas um APK de teste como artefato e **não substitui a release de atualização**, evitando publicar APKs assinados com chaves temporárias incompatíveis.

> Se uma versão anterior foi instalada com uma chave temporária de CI, ela não pode ser atualizada com uma chave nova. Não desinstale sem antes exportar/guardar os saves: a desinstalação pode apagar os dados privados do aplicativo.

## Desenvolver
- Godot 4.8.
- Codespaces/Linux: `bash scripts/setup-dev.sh` e depois `bash scripts/check.sh`.
- Termux: edite o código e dê push; o GitHub Actions testa e gera o APK.

## Assinatura permanente
Consulte [docs/ANDROID_SIGNING.md](ANDROID_SIGNING.md) para criar e guardar a keystore e configurar os três Secrets necessários à publicação de atualizações compatíveis.
