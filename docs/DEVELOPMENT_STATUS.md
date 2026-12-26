# Estado compartilhado do desenvolvimento

> Atualizar este arquivo ao concluir cada tarefa. Não marcar como concluído sem evidência.

## Prioridade atual
Estabelecer a colaboração e preparar a próxima fase de revisão da navegação/HUD mobile, sem reescrever os sistemas existentes.

## Fila de trabalho
| ID | Área | Estado | Responsável | Evidência |
|---|---|---|---|---|
| COL-001 | Protocolo ChatGPT/Claude/GitHub | Em configuração | ChatGPT | Este conjunto de documentos |
| UI-001 | Auditoria da navegação HUD atual | Aguardando inspeção da branch de trabalho | Claude | PR com mapa de cenas/controles e capturas |
| UI-002 | Especificação de navegação mobile | Planejamento | ChatGPT | `docs/specs/mobile-navigation.md` |
| UI-003 | Implementação incremental da navegação | Não iniciada | Claude | PR separado após aprovação da especificação |
| QA-001 | Validação Android em aparelho físico | Pendente | Responsável pelo projeto | Capturas, FPS/memória e observações do aparelho |

## Regras de atualização
- Usar estados: Não iniciada, Planejamento, Em andamento, Bloqueada, Em revisão, Aprovada, Concluída.
- Incluir link de PR/commit/build na coluna Evidência.
- Descrever claramente o que não foi testado.
- Não considerar uma tela concluída se apenas o visual existir; as ações devem estar ligadas aos sistemas reais.
- Não afirmar teste em Xiaomi 12 sem execução real nesse aparelho.

## Próxima entrega esperada de Claude
1. Identificar a branch atual que contém a HUD mais recente e o PR correspondente.
2. Mapear cenas, scripts e componentes responsáveis pela navegação.
3. Identificar por que a barra/rolagem atual dificulta o uso no toque.
4. Apresentar proposta técnica de baixo risco antes de alterar a arquitetura.
5. Anexar capturas de paisagem e retrato, se suportadas pelo projeto.
