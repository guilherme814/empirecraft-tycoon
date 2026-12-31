# Fluxo de dados: jornadas, economia e central analítica

## Responsabilidades por camada

| Camada | Arquivos | Responsabilidade |
|---|---|---|
| Regras de jornada | `domain/hr/work_schedule.gd` | Turnos, escala semanal, horas/dia, horas semanais, fadiga e adicionais salariais |
| Estado de workforce | `domain/hr/workforce_simulation.gd` | Presença diária, férias, descanso, satisfação, fadiga, horas realizadas e eficiência |
| Folha e contratação | `domain/hr/hr_rules.gd` | Contratos, contratações, demissões e folha mensal efetiva |
| Comandos | `application/game_session.gd` | API única para alterar jornada e consultar relatórios da equipe |
| Simulação diária | `simulation/economy/economy_simulation.gd` | Ordem de processamento e conexão entre workforce, P&D, produção, mercado e IA |
| Livro-caixa | `domain/economy/economy_ledger.gd` | Fonte única para entradas, custos, impostos e despesas |
| Snapshots | `simulation/analytics/analytics_simulation.gd` | Consolidação diária idempotente de movimentos já contabilizados e estado da campanha |
| Métricas | `domain/analytics/company_analytics.gd` | Janelas de análise, KPIs, razões e séries para os gráficos |
| Visualização | `presentation/analytics/analytics_chart.gd`, `analytics_dashboard.gd` | Desenho dos gráficos, seleção de períodos, grupos e navegação |

## Jornadas da equipe

- Turnos: dia (07:00–15:00), tarde/noite (15:00–23:00) e madrugada (23:00–07:00).
- Escalas: 4×3, 5×2, 6×1 e 7×0.
- Carga horária configurável: 6, 8, 10 ou 12 horas por dia.
- Descansos são calculados por funcionário com deslocamento semanal determinístico; escalas diferentes podem distribuir presença por dia.
- Habilidade, turno, horas contratadas, presença, fadiga e satisfação alteram a eficiência produtiva.
- A folha usa 40 horas por semana como base de balanceamento do jogo. Horas adicionais e adicional noturno entram como componentes explícitos do salário estimado. É uma regra de simulação configurável, não uma declaração de conformidade legal para todos os países.
- Férias consomem saldo, pausam presença e contribuem para recuperar fadiga.

## Ordem de um dia de simulação

1. Antes de mudar a data, a simulação fecha o mês anterior quando necessário.
2. A data avança e os pagamentos recorrentes de folha são lançados.
3. Pesquisa, despesas operacionais e orçamento de marketing são processados.
4. Workforce calcula jornada, presença, fadiga, satisfação e produtividade.
5. Desenvolvimento de produto e produção usam a capacidade da equipe.
6. O mercado aloca demanda, registra unidades entregues, receita e CMV.
7. Experiência do cliente e ações de concorrentes são processadas.
8. O snapshot analítico do dia é gravado no mesmo estado da campanha.

## Precisão dos gráficos

- Receitas, custos, salários e tributos vêm de transações do `EconomyLedger`.
- Imposto corporativo e contribuição patronal são campos mensais separados; o gráfico exibe cada parcela e o total.
- Carga tributária efetiva = impostos pagos no período ÷ receita do mesmo período × 100.
- Margem líquida = resultado líquido do mês ÷ receita do mesmo mês × 100.
- Caixa é o saldo do `CompanyState`; fluxo de caixa usa deltas das transações, não lucro contábil.
- Participação de mercado usa unidades efetivamente vendidas pelo jogador / unidades efetivamente vendidas no mercado.
- Estoque e produção vêm dos produtos ativos no inventário.
- Produtividade, horas e presença vêm do snapshot de workforce do próprio dia.
- Séries diárias são idempotentes: uma nova gravação do mesmo dia atualiza o ponto em vez de duplicá-lo.
- Histórico diário é limitado a 1.095 pontos (três anos); os fechamentos mensais retêm até 36 meses para que o filtro Tudo cubra o mesmo horizonte.

## Regras de manutenção

- Não calcular tributos, margens ou custos de novo dentro de `presentation/`.
- Não alimentar gráficos com números hardcoded, médias de períodos incompatíveis ou projeções apresentadas como realizados.
- Gráficos com escalas diferentes devem ser separados; não misturar moeda, percentual e headcount no mesmo eixo.
- Novas séries precisam de teste numérico, teste de persistência e identificação clara da unidade.
- Quando um tipo de gráfico não tem dados, mostrar estado vazio. Não fabricar valores para preencher a visualização.
