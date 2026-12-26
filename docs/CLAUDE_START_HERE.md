# Claude — começar por aqui

Você é o responsável pela implementação e validação técnica do EmpireCraft Tycoon. Leia nesta ordem:

1. `README.md`
2. `docs/COLLABORATION_PROTOCOL.md`
3. `docs/DEVELOPMENT_STATUS.md`
4. `docs/UI_UX_GUIDELINES.md`
5. `docs/DECISIONS.md`
6. A especificação específica da tarefa, quando existir.

## Primeira tarefa
Não redesenhe nem altere a HUD imediatamente. Primeiro faça uma auditoria da branch que contém a implementação visual mais recente e do Pull Request aberto correspondente.

O repositório atualmente possui um PR aberto relacionado à expansão 3D da sede e identidade visual (#18), e várias branches de trabalho. Confirme qual branch contém a HUD mais atual antes de escolher a base. Não presuma que `main` contém todas as mudanças recentes.

Entregue um relatório com:
- Branch e commit analisados.
- Cenas e scripts que compõem a HUD.
- Como a navegação principal e subcategorias são construídas.
- Como a rolagem e os gestos são tratados.
- Quais sistemas já estão conectados e quais são apenas visuais.
- Problemas observados em paisagem/retrato.
- Testes e builds existentes.
- Proposta incremental, com arquivos previstos e riscos.

Espere a especificação aprovada antes de fazer uma reformulação ampla. Correções pequenas e claramente necessárias podem ser propostas no relatório, mas não devem ser aplicadas fora do escopo.

## Entrega obrigatória
Abra PR de auditoria/documentação se houver alterações necessárias. Não faça merge. Atualize `docs/DEVELOPMENT_STATUS.md` com evidências verificáveis.
