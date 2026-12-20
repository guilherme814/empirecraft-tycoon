# Assinatura permanente de APKs Android

O Android só aceita atualização sobre uma instalação existente se o novo APK tiver o mesmo identificador de pacote e for assinado por um certificado compatível. O projeto usa:

- Pacote: `com.empirecraft.tycoon`
- Secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_ALIAS`, `ANDROID_KEYSTORE_PASSWORD`

## Criar a chave de lançamento

Crie uma keystore privada uma única vez em um ambiente confiável. Não a coloque no repositório, em Issues, em commits ou em arquivos públicos.

Com Java/Termux instalado:

```bash
keytool -genkeypair -v \
  -keystore device-empire-release.jks \
  -alias device-empire \
  -keyalg RSA -keysize 4096 -validity 10000
base64 -w 0 device-empire-release.jks > device-empire-release.base64
```

Guarde com segurança o arquivo `.jks`, a senha e o alias. A perda da chave impede assinar futuras atualizações compatíveis. Não gere uma nova chave para cada versão.

## Configurar o GitHub

No repositório, abra **Settings → Secrets and variables → Actions → New repository secret** e cadastre:

1. `ANDROID_KEYSTORE_BASE64`: conteúdo completo do arquivo `.base64`.
2. `ANDROID_KEYSTORE_ALIAS`: `device-empire` (ou o alias escolhido).
3. `ANDROID_KEYSTORE_PASSWORD`: senha definida na criação da keystore.

O workflow verifica se os três valores existem, valida a keystore e identifica o fingerprint SHA-256 do certificado do APK. Sem os três Secrets, ele pode gerar um APK de teste, mas não publica uma atualização oficial.

## Como o pipeline publica

- Executa testes e smoke test antes da exportação Android.
- Exige keystore persistente para publicar.
- Confere o certificado e calcula SHA-256 e tamanho do APK.
- Publica um APK com nome versionado, sem apagar arquivos antigos.
- Atualiza `version.json` por último, para que o manifesto não aponte para um APK ainda não enviado.

## Migração de instalações antigas

Builds de depuração assinados com keystores efêmeras não podem ser atualizados com uma nova chave. Se a instalação atual foi assinada por uma chave temporária já perdida, o Android recusará a substituição. **Não desinstale antes de proteger os saves.** A chave permanente passa a proteger as próximas atualizações depois que a migração inicial for resolvida.
