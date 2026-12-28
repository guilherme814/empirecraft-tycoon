# Auditoria e evolução — economia, fiscalidade, concorrência e bolsa

## Escopo e estado da base

Esta auditoria parte da branch `feat/economy-ai-foundation`. A base já contém sistemas substanciais que devem ser preservados e aprofundados, em vez de substituídos por uma segunda economia paralela:

- `Economy.gd`: DRE, custos, margem, fluxo de caixa, produtos e participação.
- `Taxation.gd`: imposto sobre consumo, crédito de imposto de entrada, contribuição patronal, imposto corporativo e compensação de prejuízos.
- `Market.gd`: mercado por categoria, concorrentes, participação, arrecadação pública e preço das ações rivais.
- `RivalAI.gd`: orçamento, crédito, dívida, P&D, desenvolvimento, lançamento, marketing, contratos e dividendos dos rivais.
- `Stocks.gd`: carteira, IPO, recompra, dividendos e métricas da empresa do jogador.
- `data/tax_profiles.json` e `data/rivals.json`: parâmetros de países e perfis estratégicos.

## 1. Como os impostos devem funcionar

A simulação separa três fluxos que não podem ser confundidos:

1. **Imposto sobre consumo (VAT/IVA):** cobrado do consumidor no preço bruto, segregado da receita da empresa e posteriormente repassado ao governo, descontados créditos elegíveis de insumos.
2. **Contribuição patronal:** calculada sobre a folha, registrada como despesa operacional e paga pela empresa.
3. **Imposto corporativo:** incide sobre lucro tributável positivo após compensação de prejuízos fiscais acumulados.

### Exemplo numérico ilustrativo

Considere uma venda final de 1.170 com alíquota de consumo de 17%:

- Receita líquida: 1.000.
- Imposto de consumo destacado: 170.
- Crédito fiscal elegível de insumos: depende da base tributável e da taxa de crédito do perfil.
- Imposto de consumo a recolher: 170 menos créditos válidos.

Se a empresa tiver lucro tributável de 100.000 e alíquota corporativa de 25%, o imposto corporativo será 25.000, desde que não haja prejuízo fiscal anterior a compensar. Com prejuízo acumulado de 40.000, a base tributável seria 60.000 e o imposto, 15.000.

As taxas em `tax_profiles.json` são parâmetros de gameplay aproximados, não uma reprodução completa da legislação de cada país. O objetivo é oferecer diferenças fiscais compreensíveis e consistentes, sem alegar precisão jurídica.

### Métricas fiscais que a interface deve apresentar

- Imposto sobre consumo arrecadado, crédito utilizado e saldo a recolher.
- Contribuição patronal sobre folha.
- Lucro antes do imposto corporativo, prejuízo acumulado e lucro tributável.
- Imposto corporativo devido e efetivamente pago.
- Carga fiscal total por tipo, país e período.
- Taxa efetiva: impostos corporativos pagos / lucro antes do imposto, quando positivo.
- Arrecadação pública por país e por tipo de tributo.

**Regra contábil:** o VAT/IVA destacado não é receita nem despesa operacional; é passivo de repasse, reduzido por créditos fiscais permitidos. A contribuição patronal e o imposto corporativo são despesas da empresa. A arrecadação pública só aumenta quando há remessa efetiva, não no momento em que o imposto é apenas calculado.

## 2. Liquidez e disciplina financeira

A reserva operacional precisa ter uma regra única. A auditoria identificou que o catálogo continha reservas de 0,1 a 0,3 mês, enquanto algumas decisões já usavam piso de dois meses e outras liam o valor cru. Isso fazia decisões diferentes da mesma IA discordarem sobre quanto caixa estava livre.

Foi centralizada a política em `RivalAI.operating_reserve_months`:

- Piso: 2 meses de custos fixos.
- Faixa configurável: 2 a 12 meses.
- Reserva monetária: custos fixos mensais × meses de reserva.
- Caixa livre para decisões: máximo entre zero e caixa menos reserva.

A regra passa a ser usada em seleção de categoria, financiamento, P&D, desenvolvimento de produtos, marketing, sistemas operacionais e contratos.

### Política de alocação sugerida

A IA deve avaliar cada gasto por:
- custo inicial e recorrente;
- caixa livre após a reserva;
- receita e margem esperadas;
- risco e objetivo estratégico;
- prazo até retorno;
- efeito sobre participação e capacidade operacional.

Nenhuma decisão de expansão deve ignorar salários, fornecedores, juros ou impostos já comprometidos.

## 3. Estratégia dos concorrentes

Cada concorrente deve possuir um foco primário e um objetivo de negócio. Os objetivos não são intercambiáveis:

| Objetivo | Preferência | Comportamento e custo |
|---|---|---|
| Rentabilidade | margem e retorno | reduz projetos de baixo retorno e preserva caixa |
| Dominação | participação no segmento principal | aceita margem menor, investe em capacidade e marketing, mas respeita liquidez |
| Inovação | diferenciação tecnológica | aumenta P&D e tolera retorno mais demorado |
| Ecossistema | serviços e integração | busca licenças, fornecedores e produtos complementares |
| Preservação de caixa | sobrevivência | reduz expansão e distribui pouco ou nenhum dividendo |

### Ciclo de decisão esperado

1. Atualizar participação por categoria, caixa, dívida e pipeline.
2. Calcular reserva operacional e caixa realmente livre.
3. Avaliar oportunidades apenas nas categorias permitidas pelo foco.
4. Pontuar tamanho do mercado, diferença tecnológica, margem, participação atual e distância até a meta.
5. Escolher uma ação compatível com o orçamento.
6. Executar a ação e registrar custo, motivo e resultado.
7. Medir o resultado no fechamento mensal e ajustar o plano.

O foco primário deve receber preferência, mas não deve obrigar uma empresa insolvente a investir. Uma oportunidade secundária pode vencer quando a categoria principal estiver saturada ou economicamente inviável.

### Competição por participação

A participação deve resultar da atratividade relativa de produtos, preço, qualidade, reputação, envelhecimento, marketing e disponibilidade. A IA deve acompanhar:
- participação total e por categoria;
- distância até a meta;
- evolução mensal e tendência;
- margem estimada no segmento;
- reação a lançamentos rivais;
- custo de conquistar participação adicional.

**Implementado nesta etapa:** cada produto rival tem um teto diário de atendimento derivado de equipe, escala financeira, tipo de empresa, número de categorias e linhas ativas, com ajuste por complexidade da categoria. A procura teórica é dividida entre marcas e depois limitada por essa capacidade. Unidades não atendidas ficam registradas como vendas perdidas. A participação oficial usa unidades efetivamente entregues no último mês; a participação por atratividade permanece exposta separadamente como participação potencial.

**Limites atuais:** a capacidade ainda é uma aproximação de produção diária; não é uma fábrica com fila de ordens, estoque físico, fornecedores, lead time e logística por SKU. Esses componentes continuam sendo uma fase posterior. Royalties e contratos B2B entram na receita tributável do fornecedor e na despesa do comprador, mas ainda usam uma simplificação fiscal: o IVA/VAT específico dessas operações transfronteiriças não é apurado separadamente. O IVA/VAT sobre venda ao consumidor continua apurado e liquidado pelo mecanismo fiscal já existente.

## 4. Ações e mercado de capitais

O sistema existente já oferece carteira do jogador, IPO, recompra, preço, histórico e dividendos. A evolução deve reforçar a consistência econômica:

- IPO: a empresa vende uma fração do capital e recebe caixa líquido de custos de emissão.
- Emissão subsequente: aumenta o número de ações, capta caixa e dilui os acionistas existentes.
- Recompra: usa caixa da empresa e reduz a parcela pública.
- Dividendos: distribuem lucro disponível; não são custo operacional.
- Ações rivais: preço reage ao valor empresarial, lucro, dívida, macroeconomia, notícias e choques.
- Risco: prejuízos, endividamento, diluição, recalls e perda de mercado devem pressionar a avaliação.

### Indicadores

| Indicador | Interpretação |
|---|---|
| Valor de mercado | preço negociado por ação × ações em circulação |
| Lucro por ação (EPS) | lucro atribuível aos acionistas / ações |
| P/L | preço por ação / lucro por ação positivo |
| Dividend yield | dividendo mensal recente anualizado / valor de mercado do free float |
| Dívida/valor | dívida financeira / valor de mercado |
| Free float | percentual negociável no mercado |
| Retorno total | valorização + dividendos − custos |

A capitalização de mercado usa preço negociado × ações em circulação; o valor empresarial estimado fica separado. O dividend yield usa o último pagamento mensal anualizado dividido pelo valor negociado do free float, não o total histórico acumulado nem o valor de 100% do capital. Dividendos e recompras são limitados ao caixa acima de dois meses de folha e aluguel. IPO e recompra rejeitam percentuais inválidos e não podem ultrapassar 49% de free float. Não usar apenas lucro de um mês para valorar empresas; suavizar resultados e apresentar horizonte anualizado, mas sinalizar quando houver pouco histórico. Retenções na fonte de dividendos devem ser registradas na arrecadação pública por país.

## 5. Identidade visual dos concorrentes

Foi criado o arquivo `data/brand_logos.json` com 14 marcas: Apple, Samsung, Google, Microsoft, Xiaomi, Huawei, Sony, Intel, NVIDIA, Nintendo, Nothing, OnePlus, Lenovo e Valve. Cada marca recebe símbolo geométrico vetorial, paleta, placa, textura e estilo tipográfico próprios. As formas são interpretações originais para o jogo, não reprodução oficial de marcas registradas.

`Identity.brand_logo(name)` entrega a definição à `LogoView`, que é usada no ranking e nos cartões da bolsa. A identidade customizável do jogador continua independente do catálogo dos concorrentes.

## 6. Testes e critérios de aceite

### Fiscalidade
- Venda bruta = receita líquida + imposto destacado.
- Imposto a recolher nunca fica negativo.
- Crédito fiscal não pode exceder imposto devido sem ser carregado para frente.
- Prejuízo fiscal é carregado e compensado antes do imposto corporativo.
- Arrecadação pública só contabiliza remessas pagas.
- A soma por país/tipo deve reconciliar com o total público.

### Concorrentes
- Nenhum gasto invade a reserva operacional mínima.
- Mesma seed produz o mesmo resultado.
- Objetivos diferentes produzem decisões observavelmente diferentes.
- Foco primário é respeitado sem bloquear oportunidades alternativas válidas.
- Dívida, juros, folha, P&D e marketing afetam caixa e lucro uma única vez.
- Empresa em crise reduz investimento, contratações e dividendos.
- Participação por categoria e total permanece entre 0% e 100%.
- Vendas rivais entregues nunca excedem o teto diário de capacidade.
- Participação efetiva é calculada a partir das unidades entregues e separada da participação potencial.

### Bolsa
- Compra não excede ações disponíveis no free float.
- Emissão aumenta caixa e ações em circulação, com diluição proporcional.
- Recompra reduz caixa e free float.
- Dividendos não são deduzidos do lucro operacional.
- Distribuição e recompra preservam a reserva de caixa operacional.
- Preço, EPS, P/L e dividend yield usam a mesma base de ações e free float.

### Identidade
- Todas as 14 marcas têm símbolos vetoriais válidos e únicos.
- Ranking e cartões da bolsa reutilizam o mesmo catálogo de marca.

## 7. Próximas etapas prioritárias

| Prioridade | Entrega | Critério |
|---|---|---|
| P0 | Unificar reserva mínima da IA | todas as decisões usam a mesma regra |
| P0 | Testes fiscais e de liquidez | casos positivos, negativos e limites cobertos |
| P1 | Fábrica rival com inventário, fila e lead time | unidades vendidas nunca excedem estoque disponível |
| P1 | Afinar capacidade rival por planta, SKU e fornecedores | diferenciar falta de produção, de componentes e de distribuição |
| P1 | Memória de estratégia por concorrente | medir decisão, custo, retorno e mudança de plano |
| P1 | Valoração e diluição de ações | reconciliação de ações e capitalização |
| P2 | Cenários macroeconômicos | juros, inflação, desemprego e confiança afetam custos e demanda |
| P2 | Painel fiscal e bolsa | métricas explicáveis e histórico consultável |
| P2 | Simulações estatísticas | ao menos 30 seeds por cenário de balanceamento |

## Definição de pronto

A economia só será considerada pronta após reconciliação do caixa e do resultado, testes de tributação e dívida, simulação de concorrentes com restrições reais de capacidade, validação de participação por vendas, consistência de ações/dividendos e aprovação do workflow completo. A existência de classes ou telas isoladas não é critério suficiente.
