# Segurança do Device Empire — arquitetura

## Objetivo e limites
O jogo é offline-first. Sem uma autoridade de servidor, o proprietário do aparelho controla o ambiente de execução e pode modificar APK, memória e arquivos locais. Não existe anti-cheat inviolável nem forma de impedir toda engenharia reversa em um cliente distribuído. A estratégia é elevar o custo do ataque, proteger dados em repouso, detectar adulterações comuns e não embutir segredos com autoridade.

## Estado auditado
- Godot 4.8, Android arm64, pacote `com.empirecraft.tycoon`.
- `export_presets.cfg` usa `encrypt_pck=false` e `encrypt_directory=false`.
- Campanha e sandbox são JSON em `user://`, com backup simples, sem autenticação criptográfica.
- O pipeline usa keystore persistente quando configurada; sem ela só gera artefato de teste.
- O manifesto OTA valida pacote, URL, SHA-256 e fingerprint declarado, mas ainda não tem assinatura assimétrica própria.
- A lógica econômica roda localmente; um cliente modificado pode alterar dinheiro, pesquisa, produção e resultados.

## Camadas
### Distribuição Android
Manter keystore de release estável e privada. Validar assinatura de cada APK publicado. Publicar APK versionado e manifesto por último. Separar builds de teste e release. Impedir downgrade e troca silenciosa de pacote/certificado.

### Manifesto OTA
Próxima etapa: assinar o JSON canônico com chave privada Ed25519/RSA mantida somente em GitHub Actions Secrets. Embutir apenas a chave pública no cliente. Verificar a assinatura antes de confiar em URL, hash, canal, versão ou notas. SHA-256 verifica integridade do download; assinatura assimétrica autentica o publicador. São controles diferentes.

### Engenharia reversa e PCK
A criptografia PCK do Godot exige templates de exportação personalizados compilados com a mesma chave AES-256. Templates oficiais pré-compilados não suportam esse fluxo. Em Android, o modo de empacotamento também precisa ser configurado e validado. A chave precisa existir no binário para descriptografar em runtime; isso dificulta extração casual, mas não é segredo inviolável. Não reutilizar a chave PCK para saves ou credenciais. Só ativar após templates próprios, testes em aparelho físico e validação de instalação/atualização.

### Saves e dados locais
Estado atual: JSON legível e backup. Próxima etapa: plugin Android nativo que gere chave AES-256 por instalação no Android Keystore, não exportável, e criptografia autenticada AES-GCM com nonce único por gravação e metadados autenticados. Migrar JSON de forma transacional: validar, fazer backup, gravar novo formato e só então marcar migração concluída. Nunca apagar o original antes de confirmar a leitura e gravação criptografadas. Campanha e sandbox continuam isolados. Em dispositivos sem suporte, preservar compatibilidade e informar que proteção forte não está ativa; hash simples ou chave hardcoded não é criptografia segura.

### Integridade e anti-tamper
Verificação de assinatura do APK e integridade eleva o custo de adulteração, mas um atacante que controla o dispositivo pode patchar a checagem. Play Integrity exige integração Android e validação de token em backend. Como o jogo é offline, não bloquear campanha por falta de rede; reservar validação remota para recursos que precisem de confiança.

### Economia
Validar dinheiro finito, estoque não negativo, quantidades limitadas, IDs válidos, transições permitidas e consistência do ledger. Recalcular valores derivados quando possível. Em single-player offline, isso melhora robustez, mas não impede modificação completa do executável.

## Gate de CI
`python3 tools/security_audit.py` bloqueia keystores/chaves privadas versionadas, tokens conhecidos e mudanças inesperadas no pacote/assinatura. É higiene do repositório, não substitui secret scanning histórico, SAST ou revisão do APK.

## Ordem segura
1. Higiene do repositório e gate CI.
2. Assinatura assimétrica do manifesto OTA e testes positivos/negativos.
3. Plugin Android Keystore + AES-GCM e migração com rollback.
4. Templates Godot personalizados + PCK encryption e teste em aparelhos reais.
5. Verificação de assinatura/integridade Android e invariantes econômicos.

Cada etapa precisa de testes automatizados e APK de teste separado. Não ativar PCK encryption nem migração de saves no canal estável antes da validação física e da confirmação de recuperação de backup.
