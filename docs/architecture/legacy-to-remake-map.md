# Mapa de integração: jogo legado → remake EmpireCraft Tycoon

## Decisão de arquitetura

O jogo original continua preservado em `main`. O remake é a implementação de referência para novas funcionalidades. As branches antigas que alteram `src/` representam sistemas úteis do jogo anterior, mas não devem ser mescladas diretamente no remake: isso criaria duas implementações de domínio e acoplaria UI/simulação de arquiteturas diferentes.

**Regra de migração:** portar comportamento, regras e dados validados; não copiar páginas, singletons, cenas ou serviços antigos literalmente. Cada recurso precisa de um dono único no remake, comandos/consultas em `application/`, estado persistente no domínio e testes em `tests/`.

## Mapa de funcionalidades legadas

| Origem | Capacidade histórica | Destino no remake | Estado de integração |
|---|---|---|---|
| PR #1 | Componentes de hardware, estimativas e engenharia de dispositivos | `domain/product/`, `data/products/`, `application/studio_session.gd`, `presentation/studio/` | Studio de smartphones e custos já existe; tablets, notebooks e famílias de componentes ainda pendentes |
| PR #2 | Automação de fábricas, logística, operação de lojas e clientes | `simulation/production/`, `simulation/logistics/`, `simulation/retail/`, `world/factory/`, `world/store/` | Próxima integração. Ainda não há fábricas físicas, cadeia de fornecedores ou rede de lojas no remake |
| PR #3 | Ecossistema tecnológico, componentes e pipeline de atualização | `simulation/research/`, `domain/technology/`, `application/update_manager.gd`, `domain/updates/` | Pesquisa tecnológica e centro de versões existem; automação de componentes e instalação OTA não estão concluídas |
| PR #16 | Redesign da interface de gestão | `presentation/hud/`, `presentation/menu/`, `presentation/analytics/` | HUD Liquid Glass e central analítica foram integradas ao fluxo de navegação |
| PR #17 | Biblioteca de modelos de escritório gerados com Blender | `assets/models/office/`, `tools/blender/`, `world/office/` | Requer inventário de GLB, licenças, origem, métricas e adaptação ao sistema de qualidade do remake |
| PR #18 | Escritório 3D, identidade visual, fachada, cenas e branding | `world/office/`, `assets/branding/`, `presentation/menu/` | Sede 3D demonstrativa e identidade existem; expansão física modular/construção ainda pendente |
| PR #20 | Economia, finanças, impostos, bolsa, marketing, newsroom e rival AI | `domain/economy/`, `simulation/economy/`, `simulation/ai/`, `simulation/news/`, `presentation/analytics/` | Livro-caixa, impostos, ações, IA concorrente, marketing, notícias e análises já têm base no remake |

## Módulos canônicos do remake

- **Empresa e campanha:** `domain/company/` e `application/game_session.gd`.
- **Pessoas e jornadas:** `domain/hr/work_schedule.gd`, `domain/hr/workforce_simulation.gd`, `domain/hr/hr_rules.gd`.
- **Finanças e impostos:** `domain/economy/` e `simulation/economy/economy_simulation.gd`.
- **Mercado e concorrência:** `simulation/market/` e `simulation/ai/rival_ai.gd`.
- **Produto e lançamento:** `domain/product/`, `application/studio_session.gd`, `simulation/product/`.
- **Notícias e feedback:** `simulation/news/` e `simulation/customer/`.
- **Analytics:** snapshots em `simulation/analytics/`, projeções em `domain/analytics/`, renderização em `presentation/analytics/`.
- **Atualização:** manifesto e catálogo em `domain/updates/`, coordenação em `application/update_manager.gd`, estado e transporte em `infrastructure/updates/`.

## Contratos de migração

1. Um único `CompanyState` por campanha; não criar um segundo objeto de empresa para recursos legados.
2. Simulações recebem `CompanyState` e catálogos já carregados. Não acessam a interface ou arquivos.
3. Valores monetários passam pelo `EconomyLedger`; não duplicar lançamentos em caixa, histórico e gráficos.
4. Histórico analítico é uma projeção de movimentos já registrados. Gráficos nunca estimam eventos nem escrevem no estado.
5. Recursos visuais são importados só após validar licença, formato, escala, draw calls, tamanho e uso nos perfis Eco/Equilibrado/Alto.
6. Dados persistidos novos entram em `CompanyState.economy` com schema/migração e teste de round-trip.
7. Cada portabilidade da antiga `src/` deve remover/aposentar o caminho antigo da feature no build do remake; manter dois motores em paralelo não é aceito.

## Próxima ordem de integração

1. Fechar e validar a fatia economia + workforce + analytics.
2. Portar catálogo de engenharia de hardware e completar famílias de produtos no Studio.
3. Implementar compra de componentes, fornecedores, estoque de matérias-primas e logística.
4. Implantar fábrica como entidade física que consome materiais e capacidade, conectada aos funcionários e ao mercado.
5. Implantar rede de lojas, locais, funcionários, estoque, vendas e custos próprios.
6. Ligar sede modular, salas, postos, níveis e custos aos departamentos da empresa.
7. Só então habilitar release OTA completo, migração de saves e pacote Android assinado.

## Estado desta documentação

Este mapa define a estratégia de integração; ele não declara os sistemas legados como portados. A tabela de status deve ser atualizada junto com código e testes, nunca apenas com telas ou protótipos visuais.
