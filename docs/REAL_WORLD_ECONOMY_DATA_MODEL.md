# Dados reais e simulação econômica — modelo de referência

## Objetivo
Adicionar uma camada de dados do mundo real ao EmpireCraft Tycoon para que localização, tributação, produtividade, salários, logística, energia, fornecedores e risco institucional influenciem decisões empresariais. Os dados reais são referências de balanceamento e cenários, não valores que devem ser copiados diretamente para cada empresa fictícia.

## Separação obrigatória: país, setor e empresa
- **País:** imposto corporativo, IVA/consumo, contribuições patronais, imposto sobre dividendos, incentivos, tarifas, energia, infraestrutura, câmbio, estabilidade regulatória e logística.
- **Setor:** produtividade de referência, intensidade de capital, margem típica, dependência de componentes, ciclo de vida e demanda.
- **Empresa:** produtividade efetiva, salários, qualidade, capacidade, eficiência, reputação, tecnologia, custos e estratégia.
Não usar “produtividade da Samsung” como se fosse uma taxa universal. Dados de empresas reais são benchmarks contextualizados por segmento, ano, moeda, escopo contábil e unidade (receita/empregado, valor adicionado/hora, unidades por linha, yield fabril etc.).

## Modelo de localização
Criar um CountryProfile versionado com:
- corporate_income_tax_rate;
- VAT/GST e regras de recuperação;
- employer_social_contribution_rate;
- withholding/dividend_tax_rate;
- customs_tariffs por categoria;
- average_industrial_wage e faixa por ocupação;
- electricity_price e confiabilidade;
- logistics_cost_index e lead_time;
- infrastructure_index;
- labor_skill_index;
- market_size e purchasing_power;
- regulatory_stability e political_risk;
- incentives e requisitos de elegibilidade;
- data_source, source_url, reference_year, effective_date, last_verified_at, confidence e notes.

Taxas devem ser armazenadas como números decimais com jurisdição, base tributável e vigência. Evitar um único campo “taxa de imposto”: imposto sobre lucro, IVA, contribuições, retenções e tarifas afetam fluxos diferentes. O modelo precisa suportar regimes especiais, deduções, prejuízos fiscais e impostos subnacionais quando aplicáveis.

## Score de localização
Apresentar um painel comparativo com:
- custo tributário efetivo estimado;
- custo total de operação;
- custo de mão de obra ajustado por produtividade;
- energia e logística;
- acesso ao mercado e fornecedores;
- risco regulatório/político;
- incentivos elegíveis;
- custo de mudança e implantação.

Não escolher automaticamente o país com menor imposto. Exibir trade-offs e cenários (conservador/base/otimista). O jogador deve poder comparar a mesma empresa e plano operacional em vários países.

## Produtividade e benchmarks
Separar:
1. produtividade macroeconômica do país (ex.: valor adicionado por hora);
2. produtividade setorial;
3. benchmark de empresa real divulgado publicamente;
4. produtividade simulada da empresa do jogador.

Normalizar benchmarks por período, moeda, inflação, número de funcionários, segmento, receita consolidada vs. segmento e terceirização. Não inferir produtividade fabril a partir apenas da receita por empregado. Quando dados não forem comparáveis, usar intervalos e notas metodológicas.

## Cálculo operacional
Custo total anual deve agregar:
- salários e encargos;
- imposto corporativo sobre lucro tributável;
- IVA/GST líquido conforme créditos e incidência;
- energia, aluguel, logística e tarifas;
- conformidade, licenças e custos administrativos;
- custo de financiamento e câmbio;
- custo de oportunidade de estar longe de clientes/fornecedores.

O lucro tributável não é simplesmente receita menos qualquer despesa: usar regras fiscais simplificadas e claramente rotuladas, com depreciação, deduções e prejuízos fiscais modelados separadamente quando a profundidade do jogo permitir.

## Interface e gráficos
Criar comparação de países com:
- mapa/seleção de país;
- barras empilhadas de custo anual por categoria;
- taxa nominal versus taxa efetiva estimada;
- linha de caixa e lucro por cenário;
- radar ou barras para infraestrutura, mão de obra, logística e risco (com escala declarada);
- explicação textual “por que custa mais/menos”;
- origem, ano e confiança de cada dado.

No painel da empresa, mostrar origem de cada custo, país de incidência, base de cálculo e efeito no caixa. Notícias podem reportar mudanças de impostos, salários, tarifas e energia apenas quando uma fonte/dado de cenário registrar a mudança.

## Governança dos dados
- Guardar snapshots de dados por campanha para que atualizações externas não alterem partidas em andamento silenciosamente.
- Permitir atualização de dataset entre campanhas e mostrar diferenças.
- Registrar fonte, data de consulta, vigência e método.
- Não preencher lacunas com valores inventados apresentados como reais.
- Usar fontes oficiais primeiro: autoridades fiscais, estatísticas nacionais, Banco Mundial, OCDE, OIT, UNIDO, IMF e relatórios anuais/filings das empresas.
- Respeitar licenças, atribuição e limites de redistribuição.
- Criar teste para garantir que a alteração de um perfil de país muda somente os componentes econômicos relacionados.

## Escopo por fases
1. Catálogo de países e dados fiscais verificáveis.
2. Comparador de localização e simulação de custo total.
3. Salários, energia, logística e infraestrutura.
4. Benchmarks setoriais e de empresas públicas.
5. Incentivos, regimes especiais, câmbio e riscos.
6. Notícias e gráficos conectados às mudanças do dataset.

## Critérios de aceite
- Toda taxa exibe jurisdição, base, fonte e vigência.
- A comparação calcula custo total, não apenas alíquota nominal.
- Benchmarks de empresa são contextualizados e nunca confundidos com produtividade do país.
- Saves preservam a versão do dataset usada na campanha.
- Gráficos reconciliam com os lançamentos contábeis.
