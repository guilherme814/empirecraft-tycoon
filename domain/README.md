# Domínio

Responsável pelo estado e pelas regras puras do jogo. Não depende de cenas, nós, UI, arquivos, rede ou autoloads; a camada pode ser testada em headless.

## Módulos

- company/: campanha, identidade, fundação e persistência do estado.
- hr/: candidatos, contratação, escalas, turnos, jornada, folha, férias, satisfação e produtividade.
- economy/: livro-caixa, métricas financeiras, reservas e mercado de ações.
- product/: catálogos, avaliação de produto, engenharia e plano de desenvolvimento.
- analytics/: projeções para KPIs e séries dos gráficos; recebe dados históricos e não executa simulação.
- updates/: versão semântica, catálogo de releases e validação de metadados.

## Contratos

- Dinheiro usa dólares inteiros e passa pelo EconomyLedger.
- Novas informações persistentes entram em CompanyState ou em CompanyState.economy com compatibilidade de saves.
- O domínio não conhece a HUD; apresentação acessa somente comandos/consultas da aplicação.
- Cálculos analíticos precisam expor unidade, período e fonte de cada métrica.
