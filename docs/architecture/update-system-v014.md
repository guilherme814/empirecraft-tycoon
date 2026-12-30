# Atualizações e novidades — v0.14

## Objetivo
Um centro confiável para versões, notas de lançamento, comunicados, eventos e diários de desenvolvimento. O sistema não deve bloquear o boot, adulterar saves de campanha ou executar conteúdo recebido da rede.

## Arquitetura
- `SemanticVersion`: comparação SemVer 2.0.0, incluindo versões de pré-lançamento.
- `ReleaseCatalog`: contrato e validação do manifesto.
- `UpdateStateStore`: preferências, estado lido/não lido, ETag, cache e backoff em `user://updates`.
- `UpdateManager`: autoload persistente que valida fallback local, consulta HTTPS em segundo plano e mantém o último manifesto válido.
- `ReleaseCenter`: interface compartilhada pelo menu e pela HUD.
- `data/updates/manifest.json`: manifesto inicial e fallback offline.

## Contrato e canais
O manifesto é versionado por `schema_version` e identifica `product_id`. Publica a versão mínima suportada, canais `stable` e `beta`, links de releases e itens editoriais. Cada item tem ID imutável, tipo, canal, versão, data, título, resumo, corpo, prioridade e tags. Pacotes futuros podem declarar plataforma, arquitetura, URL, SHA-256 e tamanho.

## Ciclo de verificação
1. Carregar primeiro o manifesto embutido.
2. Abrir o menu sem esperar por rede.
3. Fazer GET HTTPS assíncrono para URL fixada no projeto.
4. Usar ETag/304 quando existir cache local válido.
5. Validar o conteúdo inteiro antes de substituir o catálogo.
6. Guardar cache atomicamente e preservar o cache anterior em falhas.
7. Verificar automaticamente no máximo a cada seis horas; usar backoff exponencial após erro.
8. Exibir status offline e continuar usando o feed local.

## Segurança
- Manifesto remoto usa HTTPS e origem GitHub Raw fixada; redirects ficam desativados.
- A página de atualização e URLs de pacotes são limitadas ao domínio oficial de releases deste repositório.
- SHA-256 e tamanho são validados no manifesto para permitir uma futura fase de download verificado.
- Esta versão não baixa nem instala executáveis. O botão abre a página oficial. No Android, instalar exige o fluxo e a confirmação do sistema.
- O manifesto nunca fornece scripts, patches executáveis, GDScript ou comandos a rodar.

## Persistência e privacidade
O centro mantém canal, IDs lidos, timestamp, ETag, contador de falhas e cache público. Esses dados ficam em arquivos separados da campanha, não alteram saves e não enviam dados do jogador ou da empresa.

## Limites e próximos estágios
Ainda não existe downloader de APK, instalador Android próprio, assinatura criptográfica adicional do manifesto, rollout gradual ou migração automática de save por versão. Essas capacidades só devem entrar com política de distribuição, assinatura, checksum verificado e testes específicos.


## Endurecimento de pacotes — fase de preparação

O catálogo agora oferece seleção determinística por plataforma e arquitetura e uma rotina de verificação dos bytes recebidos: tamanho exato e SHA-256. Um descriptor que não corresponda ao alvo não deve ser usado; não há fallback silencioso entre arquiteturas específicas. A API de domínio não executa, extrai nem instala o conteúdo.

### Fluxo de instalação Android (ainda não ativado)

1. Obter descriptor validado do canal escolhido.
2. Baixar para arquivo temporário privado, com limite de tamanho e timeout.
3. Calcular SHA-256 sobre o arquivo completo e comparar tamanho/hash do manifesto.
4. Confirmar que o pacote é APK compatível e que sua assinatura Android é do mesmo certificado de assinatura da instalação atual.
5. Só então solicitar instalação pelo Package Installer do Android, com consentimento do usuário e permissões apropriadas.
6. Manter o jogo e os saves intactos se download, verificação ou instalação falhar; nunca apagar a versão funcional antes da confirmação do sistema.

**Importante:** SHA-256 detecta corrupção/adulteração somente se o manifesto confiável também for autêntico. HTTPS e domínio fixado protegem o transporte/origem, mas não substituem assinatura criptográfica do manifesto. A próxima etapa de produção deve assinar o manifesto no pipeline de release (chave privada fora do repositório e dos APKs) e verificar a assinatura com chave pública embutida no app. A chave privada não pode ser colocada no cliente, no Git ou em logs. Até a verificação Ed25519 estar implementada e testada, o manifesto remoto não deve ser descrito como criptograficamente assinado.

### Proteção do aplicativo (defesa em profundidade)

- Validar assinatura do APK com o mecanismo do Android; atualizar somente sobre instalação assinada pelo mesmo certificado.
- Usar Android Keystore para segredos específicos da instalação; nunca embutir segredo global no APK.
- Não tratar ofuscação, criptografia de PCK ou verificações locais como barreira absoluta contra engenharia reversa.
- Separar telemetria de integridade de dados de campanha; coletar o mínimo necessário e não bloquear o modo offline por falha de rede.
- Detectar builds modificadas e registrar estado de integridade para diagnóstico, sem alegar que isso impede toda cópia ou patch.
- Saves futuros podem usar autenticação criptográfica para detectar corrupção, mas não devem depender de uma chave global recuperável do binário.

### Critérios de aceite antes de habilitar instalação

Testar hash correto/incorreto, tamanho incorreto, URL externa, pacote de arquitetura errada, assinatura de certificado divergente, download interrompido, armazenamento insuficiente, versão igual/mais antiga, rollback, atualização beta para stable, migração de save, cancelamento pelo usuário e recuperação após falha. Nenhum APK deve ser baixado ou instalado automaticamente nesta fase.
