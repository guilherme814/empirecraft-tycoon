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
