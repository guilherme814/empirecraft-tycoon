# EmpireCraft Tycoon — economia e vida da empresa v0.13

## Escopo
Amplia a base de economia/IA com 30 países, referências fiscais, ciclo de trabalho, estoque, experiência do cliente, críticas e notícias. Não altera o Studio nem a identidade visual.

## Países e impostos
O assistente de fundação oferece 30 países. CIT e VAT/GST são referências nacionais de 2026 compiladas das tabelas PwC, com notas de regimes, exceções e componentes locais. Uma taxa de referência não equivale à carga tributária total. Terreno, licenças, salários, burocracia, demanda e estabilidade continuam parâmetros fictícios de balanceamento.

## Funcionários
`WorkforceSimulation` mantém turnos manhã/tarde/noite, presença em dias úteis, fadiga, satisfação, saldo de férias e dias de ausência. O saldo acumula 1,67 dia por mês; férias só podem ser solicitadas dentro do saldo disponível. Os registros ficam em `CompanyState.economy.workforce`, incluídos no save existente. A folha continua contabilizada pelo livro-caixa.

## Estoque e vendas
`InventorySimulation` mantém unidades em estoque, produção acumulada, unidades vendidas e demanda perdida. A capacidade diária repõe estoque até um limite de armazém equivalente a 30 dias de capacidade por padrão. A venda consome unidades disponíveis; não há receita por unidade não entregue. Fornecedores, componentes, logística, lotes e devoluções continuam fora deste recorte.

## Feedback e críticas
`CustomerExperience` gera feedback semanal somente para produtos com vendas, avaliando qualidade, preço e atendimento da demanda. Críticas especializadas podem ser registradas com nota 1–10 e texto; avaliações de clientes usam 1–5. O histórico é limitado para preservar desempenho e saves.

## Notícias
`NewsSimulation` publica resumos semanais baseados no resultado acumulado, participação de mercado e decisões recentes de rivais. As notícias ficam no save e também aparecem no centro de notificações; não há notícias aleatórias sem evento subjacente.

## Integração e limites
A sessão expõe comandos e consultas para turnos, férias, estoque, avaliações, notícias, finanças, ações e desenvolvimento de produto. A produtividade diária da equipe agora limita a capacidade efetiva de cada SKU; presença, habilidade, fadiga e satisfação influenciam o fator de produção. O Studio pode iniciar um projeto de smartphone persistente, com cronograma por etapas, sinal e parcelas diárias de P&D, pausa por falta de capacidade/caixa e publicação automática no mercado ao concluir. O cronograma estimado também considera a capacidade de desenvolvimento da equipe. O HUD apresenta indicadores de caixa, livro-caixa, estoque, concorrentes, participação, preços e progresso de lançamento. Ainda não há fábricas físicas configuráveis, fornecedores, componentes, logística, lojas, empréstimos ou modo de construção da sede. A produtividade continua agregada e não simula equipes simultâneas por setor. O feedback é uma aproximação determinística, não análise de texto por IA. Críticas são registradas por API; não há calendário editorial/jornalistas individuais. Notícias são sínteses dos indicadores do jogo, sem integração com fatos externos.

## Fontes fiscais
- PwC Worldwide Tax Summaries — Corporate income tax rates: https://taxsummaries.pwc.com/quick-charts/corporate-income-tax-cit-rates
- PwC Worldwide Tax Summaries — VAT rates: https://taxsummaries.pwc.com/quick-charts/value-added-tax-vat-rates
- OECD Consumption Tax Trends 2026: https://doi.org/10.1787/1597a636-en
