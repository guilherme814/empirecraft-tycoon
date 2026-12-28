# Arquitetura integrada — Economia, Marketing, IA e Notícias

## Estado da implementação

Esta branch acrescenta camadas analíticas e de decisão aos sistemas que já existiam na base. A intenção é manter uma única simulação autoritativa: os módulos de insights não duplicam caixa, vendas ou mercado.

## Economia

### Fonte de verdade
- `Company`: saldo, ledger, custos, dívida, folha, produtos e operações.
- `Economy`: DRE, fluxo de caixa, margens, produtos e balanço de oferta/demanda.
- `FinanceInsights`: indicadores derivados e projeções sem mutar o estado.

API de `FinanceInsights`:
- `cash_runway(cash, monthly_burn)`: meses de caixa pelo ritmo de queima.
- `break_even_revenue(fixed_costs, contribution_margin)`: receita necessária para cobrir custos fixos.
- `project_cash(cash, monthly_net_flow, months)`: trajetória de saldo em cenários lineares.
- `health(cash, monthly_revenue, monthly_costs, debt)`: margem, runway, endividamento e alerta.
- `validate_ledger(ledger)`: resumo do resultado líquido por categorias.

Projeções lineares são cenários simplificados, não substituem previsão mensal com sazonalidade, vencimentos e capital de giro.

## Marketing

### Fonte de verdade
- `Marketing`: canais, regiões, afinidade, consciência de marca e campanhas reais.
- Campanhas continuam debitando o ledger pela rotina diária existente.
- `Marketing.estimate_return` estima contribuição incremental usando vendas médias e margem unitária observada.
- `Marketing.affordable_daily_budget` calcula um teto que preserva uma reserva de custos fixos.

O ROI é uma estimativa contrafactual simplificada: não modela atribuição perfeita, saturação de público por região, canibalização entre produtos ou mudanças de preço. A interface deve rotular isso como estimativa.

## Inteligência artificial

### Fonte de verdade
- `Market`: concorrentes, demanda, produtos, macroeconomia e percepção.
- `RivalAI`: ciclo mensal, orçamento, contratação, P&D, pipeline, lançamento, contratos e reação.
- `RivalStrategy`: pontuação explicável de categoria, seleção de ação e limite de investimento.

A seleção de categoria considera tamanho do mercado, densidade competitiva, lacuna tecnológica, caixa, custo estimado e tolerância a risco. A pontuação escolhe uma oportunidade; não cria recursos. O ciclo RivalAI existente ainda controla gastos e tempo de desenvolvimento.

## Notícias

### Fonte de verdade
- `Market.publish`: registra o fato, altera percepção quando aplicável e guarda o histórico.
- `Media`: pontuação crítica, rankings, eventos macro e chamadas editoriais.
- `Newsroom`: consulta feed cronológico, busca textual e briefing macro.
- `Media.headlines` delega ao feed da Newsroom para manter compatibilidade com telas existentes.

Notícias devem ser consequência de fatos de simulação. Não usar notícia como mecanismo oculto de conceder vendas, caixa ou tecnologia.

## Integração sugerida na interface
- Finanças: usar `Economy.current(company)`, `Economy.last_month(company)` e `FinanceInsights.health(...)`.
- Campanha: exibir `Marketing.preview(...)` e `Marketing.estimate_return(...)` antes de confirmar gasto.
- Concorrência: mostrar o plano/log do rival e manter pontuação detalhada disponível apenas em debug.
- Jornal: usar `Newsroom.feed(market, kind, limit)`, `search` e `briefing`.

## Testes
O script `tests/economy_ai_systems.gd` cobre projeção de caixa, runway, ponto de equilíbrio, pontuação de ação, rejeição de ação sem recursos e feed/busca de notícias. O workflow executa esse script após importar o projeto e antes do smoke test da UI.

## Limitações conhecidas / próxima validação
- O modelo fiscal por país/cidade ainda depende dos multiplicadores e dados atuais de fundação; precisa de uma camada regional mais detalhada.
- A previsão de caixa atual é linear e deve evoluir para fluxo por vencimento, dívida e sazonalidade.
- ROI de marketing é estimativa, não causalidade real.
- A IA tem planejamento mensal existente e ganhou pontuação explícita de categoria; expansão regional, orçamento consolidado e memória estratégica mais longa permanecem evolução posterior.
- A validação final depende do resultado real do GitHub Actions.
