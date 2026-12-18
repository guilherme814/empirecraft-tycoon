# Pipeline de atualização e refinamento

Este documento define como uma mudança sai do desenvolvimento e chega ao APK estável.

## Três coisas diferentes

1. **Atualização do jogo (APK):** versão instalada, assinatura Android, package id, version code, hash e canal de distribuição.
2. **Migração do save:** transformação de dados locais para o novo schema, com backup e compatibilidade.
3. **Atualização de produto (OTA dentro da simulação):** evolução de firmware/software dos aparelhos fabricados pela empresa do jogador.

Esses fluxos não podem compartilhar estados ou mensagens ambíguas na interface.

## Canais

- `main`: canal estável; somente este branch pode publicar a Release `latest-build`.
- Pull requests e branches: artefatos de QA sem sobrescrever a Release estável.
- Cada build precisa identificar commit, versão, version code, canal e hash.
- Uma Release só é publicada depois de testes, exportação Android e validação do manifesto.

## Gate obrigatório de CI

1. Asset Forge: testes, validação e catálogo sincronizado.
2. Importação limpa do Godot e verificação de erros de script.
3. Testes de simulação.
4. UI smoke.
5. Bot de balanceamento em seeds definidas.
6. Validação de migração e round-trip de saves.
7. Exportação Android.
8. Inspeção do APK: arquivo não vazio, package id, version name/code, arquitetura e assinatura.
9. Geração de manifesto com SHA-256 do APK.
10. Verificação automática de coerência do manifesto.
11. Publicação apenas em `main`, com changelog e artefato versionado.

## Segurança e compatibilidade

- O hash SHA-256 detecta corrupção, mas não autentica o publicador; o pipeline futuro deve assinar o manifesto.
- APK de debug não é atualização transparente de APK de release. O Android exige assinatura compatível para atualizar por cima.
- Se a assinatura do build não for estável, a interface deve abrir a página de download e explicar que pode ser necessária desinstalação (com perda potencial de dados locais).
- Nunca sobrescrever o APK estável com build de PR.
- Nunca apagar ou migrar o save sem backup verificável.
- Se a versão do save for mais nova que a versão do jogo, recusar o carregamento sem sobrescrever o arquivo.
- O atualizador deve validar HTTPS, schema, versão, version code, URL, hash e limites de tamanho.

## Política de qualidade por feature

Cada feature deve ter:
- objetivo de gameplay explícito;
- modelo e regras em `src/core`;
- conteúdo parametrizado em `data/*.json`, quando apropriado;
- serialização e migração quando persistente;
- testes positivos, negativos, limites e regressão;
- avaliação de impacto econômico;
- validação de toque e leitura em tela pequena;
- documentação de regras e limitações.

## Evidência visual

- Uma captura ao terminar uma etapa visual completa (não a cada commit).
- Capturas devem mostrar estado funcional e dados reais, não mockup vazio.
- Comparar antes/depois para mudanças de layout.
- Manter a captura vinculada à etapa/PR para facilitar revisão.

## Status conhecido ao abrir esta política

A execução #87 do branch `feat/factory-automation` concluiu com sucesso: testes de simulação, UI smoke e exportação APK. O artefato `EmpireCraft-apk` foi produzido. A publicação em Releases foi corretamente ignorada porque a execução veio de branch/PR, não de `main`.
