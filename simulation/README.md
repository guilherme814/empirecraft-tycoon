# Simulação

A camada é determinística e depende somente de domain/. Não conhece cenas, UI, arquivos ou recursos de apresentação.

## Módulos

- economy/: ciclo diário, fechamento mensal, tributos e coordenação dos sistemas.
- market/: demanda por categoria, ofertas, capacidade finita, unidades entregues, receita e vendas perdidas.
- ai/: posicionamento, preço, P&D, marketing, capacidade e reserva dos concorrentes.
- research/: custos, pré-requisitos, eficiência de equipe e conclusão de tecnologias.
- product/: cronograma persistente, parcelas de P&D, pausas e lançamento.
- customer/: avaliações e feedback determinístico a partir das vendas.
- news/: notícias semanais baseadas em eventos da própria campanha.
- analytics/: snapshots históricos diários derivados do livro-caixa e do estado da empresa.

## Ordem diária

A sessão fecha o mês anterior quando necessário, avança a data, processa pesquisa, despesas e marketing, calcula a jornada da equipe, desenvolve/fabrica produtos, aloca vendas, atualiza feedback/concorrência/notícias e captura o snapshot analítico.

## Analytics

Snapshots são idempotentes por dia e limitados a 1.095 pontos. A projeção dos gráficos fica no domínio (CompanyAnalytics), não nesta camada. Impostos corporativos e contribuição patronal são registrados separadamente no fechamento mensal.
