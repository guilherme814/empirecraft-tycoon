# Economia, fiscalidade, concorrência e mercado de capitais

> **Escopo:** este documento descreve regras e aproximações de simulação. As taxas em `data/tax_profiles.json` são parâmetros de balanceamento inspirados em estruturas fiscais conhecidas, não uma tabela legal atualizada nem cálculo contábil para uso fora do jogo.

## 1. Motor tributário

### 1.1 Impostos separados por natureza
- **Imposto sobre consumo (VAT/IVA simplificado):** está incluído no preço bruto pago pelo consumidor. O jogo separa a receita líquida do valor arrecadado por conta do governo.
- **Crédito de imposto de entrada:** uma fração elegível do imposto embutido em componentes e serviços tributáveis pode compensar o imposto sobre consumo cobrado nas vendas. O crédito não usado é carregado para o mês seguinte.
- **Contribuição patronal:** calculada sobre a folha bruta e registrada como despesa operacional dedutível.
- **Imposto corporativo:** calculado sobre o resultado tributável depois dos custos dedutíveis e da contribuição patronal. Prejuízos fiscais anteriores podem reduzir a base dos meses seguintes.
- **Retenção sobre dividendos:** descontada de dividendos recebidos de empresas concorrentes.

### 1.2 Equações

Para preço bruto com imposto incluído:

`imposto_de_saida = preco_bruto × aliquota_consumo / (1 + aliquota_consumo)`

`receita_liquida = preco_bruto − imposto_de_saida`

Crédito elegível aproximado sobre custos brutos consumidos:

`credito_entrada = custo_elegivel × aliquota_consumo / (1 + aliquota_consumo) × fracao_elegivel`

Apuração do imposto sobre consumo:

`credito_disponivel = credito_mes + credito_carregado`

`credito_usado = min(imposto_de_saida, credito_disponivel)`

`imposto_a_recolher = max(0, imposto_de_saida − credito_usado)`

`credito_carregado = max(0, credito_disponivel − credito_usado)`

Contribuição patronal:

`encargo_patronal = folha_bruta × aliquota_patronal`

Imposto corporativo:

`lucro_tributavel = max(0, lucro_antes_do_imposto − prejuizo_fiscal_compensado)`

`imposto_corporativo = lucro_tributavel × aliquota_corporativa`

Um resultado negativo aumenta o saldo de prejuízo fiscal carregável, em vez de gerar imposto corporativo negativo.

### 1.3 Separação contábil
- O imposto sobre consumo cobrado do cliente entra no caixa como valor arrecadado, mas não é receita da empresa.
- A remessa do imposto sobre consumo é movimento de caixa, não despesa operacional.
- A contribuição patronal entra na DRE como despesa operacional.
- O imposto corporativo é registrado separadamente depois do resultado antes dos impostos.
- Dividendos são distribuição de lucro e saída de financiamento, não despesa operacional.
- Empréstimos e captações de ações entram no fluxo de caixa, não como receita de vendas.

### 1.4 Dados fiscais e relatório
`Taxation.profile(country_id)` consulta `data/tax_profiles.json`; se não houver perfil, usa um padrão de segurança. `Taxation.settle_company` fecha o mês e grava o relatório em `Company.tax_report_last`.

Campos do relatório: país, imposto de saída, crédito disponível/usado/carregado, imposto de consumo recolhido, contribuição patronal, imposto corporativo, total recolhido, lucro antes do imposto, lucro tributável, prejuízo fiscal acumulado e alíquotas aplicadas.

### 1.5 Limites atuais
- A apuração é mensal e simplificada; não modela todos os regimes, exceções, créditos por tipo de fornecedor, retenções, diferenças entre estados/municípios ou regimes de caixa.
- O crédito de entrada usa COGS vendido como aproximação do custo elegível, com uma fração por país. Um modelo mais avançado deve rastrear crédito no momento da compra e estoque.
- País de origem da empresa é usado como jurisdição fiscal principal; estabelecimento e venda internacional ainda não possuem nexus fiscal separado.
- Os perfis numéricos são dados de gameplay. Não devem ser apresentados como alíquotas fiscais legais atuais.

## 2. Economia dos concorrentes

Cada rival mantém um conjunto próprio de contas mensais: receita líquida, imposto sobre consumo arrecadado, crédito de entrada, COGS, folha, despesas gerais, pesquisa, marketing, contratos, juros, imposto patronal, imposto corporativo, dívida, caixa, dividendos e prejuízo fiscal.

### 2.1 Participação de mercado
Para cada categoria, a participação de cada empresa deriva da atratividade dos produtos ativos:

`share_empresa = atratividade_dos_produtos_da_empresa / (opcao_externa + atratividade_jogador + atratividade_total_do_mercado)`

A atratividade considera qualidade, preço relativo ao preço justo, idade/obsolescência do produto e percepção da marca. O denominador inclui a opção de não comprar, o portfólio do jogador e produtos de todas as empresas rivais. As participações não são distribuídas artificialmente.

### 2.2 Foco, meta e personalidade
Cada rival recebe `primary_focus`, `goal`, `target_share`, `risk_tolerance`, `reserve_months`, `rd_ratio`, `marketing_ratio` e país de operação em `data/rivals.json`.

| Meta | Objetivo econômico | Comportamento predominante |
|---|---|---|
| `profitability` | Maximizar lucro e margem | Evitar projetos de baixa contribuição e defender rentabilidade |
| `market_dominance` | Alcançar participação-alvo | Investir mais no segmento principal, aceitar margem menor quando há oportunidade |
| `innovation` | Diferenciar por tecnologia | Priorizar P&D e produtos de maior qualidade, aceitando mais risco |
| `ecosystem` | Ampliar ecossistema e contratos | Investir em integração, licenças e produtos complementares |
| `cash_preservation` | Proteger liquidez | Manter reserva mais alta e limitar despesas discricionárias |

A IA prioriza o foco principal, mas pode comparar categorias secundárias que já façam parte de seu catálogo de foco. A meta de participação aumenta a pontuação de uma oportunidade quando a empresa está abaixo do objetivo e reduz o incentivo quando já atingiu a meta.

### 2.3 Orçamento e reservas
- A reserva operacional é o número de meses configurado multiplicado pelos custos fixos mensais estimados.
- Gastos discricionários só podem usar caixa acima da reserva.
- Pesquisa e marketing são limitados por caixa disponível e por uma proporção da receita mensal.
- Projetos novos só começam quando custo de desenvolvimento cabe no caixa disponível depois da reserva.
- Contratos, licenças e atualização de sistemas também respeitam a reserva.
- Se não houver liquidez, a empresa reduz contratações, corta equipe, pausa marketing/P&D ou acumula folha a pagar.

### 2.4 Financiamento, dívida e aumento de capital
- A linha de crédito é limitada pelo porte financeiro: menor entre 20% do valor de mercado e o maior entre três meses de receita e oito meses de custos fixos.
- Os juros são modelados a 1,2% ao mês como parâmetro de jogo; são pagos em caixa quando possível e capitalizados quando não há liquidez.
- Caixa livre acima da reserva pode amortizar até 35% do excedente em principal da dívida.
- Empresas em crescimento com crédito quase esgotado podem emitir até 4% das ações existentes por rodada, respeitando limite de 49% de free float.
- Novas ações aumentam caixa e número de ações; o valor por ação reflete a diluição.
- A empresa não distribui dividendos enquanto houver dívida ou folha em atraso.

Esses limites são parâmetros de simulação, não regras de crédito reais.

## 3. Ações e valorização

### 3.1 Ações das concorrentes
- O valor patrimonial de mercado das concorrentes passa a representar valor do acionista após descontar dívida do valor empresarial estimado.
- O preço por ação usa `equity_value / shares_outstanding`, com atualização diária gradual, fator macroeconômico e choque/ruído limitado.
- `public_pct` define o free float disponível para compra; a compra é rejeitada quando excede ações públicas disponíveis.
- A emissão de ações aumenta as ações em circulação, eleva a participação pública e dilui a participação proporcional anterior.

### 3.2 Dividendos
- O pagamento depende de lucro positivo, caixa acima da reserva e ausência de dívida/folha em atraso.
- A razão de distribuição varia por objetivo estratégico do rival.
- O dividendo por ação é o total aprovado dividido pelas ações em circulação.
- O jogador recebe dividendos líquidos da retenção configurada no perfil fiscal do país da empresa investida.

### 3.3 Indicadores de bolsa
`Stocks.metrics` expõe valor de mercado, preço da ação, ações em circulação, free float, lucro por ação, P/L, dividend yield, dívida, dívida/valor patrimonial e dividendos pagos/recebidos.

## 4. Métricas a acompanhar no balanceamento

| Área | Métricas | Sinais de problema |
|---|---|---|
| Fiscal | Receita líquida, impostos arrecadados, crédito, imposto corporativo, carga total | Imposto negativo, duplicado ou não conciliado |
| Caixa | Runway, caixa livre, dívida, atrasos de folha | Gastos discricionários invadindo reserva |
| Mercado | Share por categoria, share ponderado, perda/ganho mensal | Uma empresa dominando tudo sem motivo |
| IA | Gastos por objetivo, lançamentos, foco, ações escolhidas | Rivais com perfis indistinguíveis |
| Ações | Capitalização, preço, free float, P/L, dividend yield | Valor por ação desconectado de caixa/lucro/dívida |

## 5. Validação e próximos passos

Testes necessários: vendas brutas/líquidas, IVA e créditos de entrada, prejuízo fiscal, folha, imposto corporativo, reconciliação caixa/DRE, migração de saves, participação de mercado, proteção de reserva, inadimplência, emissão/diluição de ações, compra dentro do free float e dividendos líquidos de retenção.

Próximas evoluções para alcançar uma simulação mais profunda: rastrear imposto de entrada por lote/fornecedor e estoque; separar fiscalidade por local de venda e estabelecimento; implementar balanço patrimonial completo; modelar dívida com vencimentos/covenants; acompanhar investidores externos além do free float; e calibrar perfis/estratégias com muitas seeds e vários anos simulados.

## 6. Definição de pronto

Os sistemas só devem ser marcados como concluídos após: importação limpa, suíte completa de simulação, testes fiscais/mercado, smoke test de interface, save/load compatível, testes multi-seed de vários anos, ausência de criação gratuita de recursos, e relatórios de CI sem falhas. A integração visual de dashboards fiscais, participação de mercado e bolsa permanece uma etapa separada.