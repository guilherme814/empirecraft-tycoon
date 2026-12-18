# Automação industrial

A fábrica própria agora pode receber até três níveis de automação. A progressão é opcional e não altera automaticamente contratos de terceirização.

| Nível | Capacidade | Multiplicador de custo | Manutenção adicional/mês | Investimento |
|---|---:|---:|---:|---:|
| 0 | 1,00× | 1,00× | 0 | — |
| 1 | 1,25× | 0,98× | 1.800 | 45.000 |
| 2 | 1,60× | 0,94× | 5.000 | 140.000 |
| 3 | 2,10× | 0,89× | 12.000 | 420.000 |

Os multiplicadores de capacidade afetam a capacidade diária usada por `Logistics.quote()`, portanto reduzem o tempo de produção e a espera da fila. O multiplicador de custo afeta apenas a produção própria. A manutenção é somada ao aluguel mensal da empresa.

A automação exige uma fábrica própria. O investimento é registrado como CAPEX; a manutenção entra nas despesas operacionais mensais. O nível fica salvo em `Company.factory_automation`. Saves anteriores à versão 16 carregam com nível 0.

A funcionalidade não altera a capacidade, o custo ou os prazos dos fabricantes terceirizados. A interface de Operações mostra nível, capacidade efetiva, eficiência de custo, manutenção e o próximo investimento.
