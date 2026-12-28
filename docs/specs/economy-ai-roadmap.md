# Economia e IA — plano de evolução técnica

## Base auditada
Base da branch: `feature/empresa-viva-polimento` (commit `8e99783ec44b4990df2c4e0f2f45e24a0be8923d`).

A auditoria inicial encontrou sistemas existentes que devem ser preservados e aprofundados:
- `src/core/Economy.gd`: DRE, fluxo de caixa, preço/custo, análise por produto, oferta/demanda e resultado diário.
- `src/core/Market.gd`: demanda por categoria, tendências, macroeconomia, confiança, cadeia de suprimentos, percepção de marca, concorrentes e notícias.
- `src/core/RivalAI.gd`: decisões mensais de rivais, contratação/demissão, P&D, pipeline de produtos, lançamentos, reação competitiva, sistemas operacionais e contratos.
- `src/core/Company.gd`: estado econômico da empresa, caixa, folha, aluguel, despesas, receitas, contratações, pesquisa e operações.
- `src/core/Rules.gd`: parâmetros de balanceamento.
- `data/countries.json` e `data/rivals.json`: dados de países e perfis de concorrentes.
- `tests/bot_balance.gd`: simulação automatizada de estratégia por múltiplas sementes.

Esta branch não deve substituir os sistemas acima por uma segunda implementação paralela. O trabalho é auditar, corrigir inconsistências, ampliar profundidade e criar testes de regressão.

## Objetivo de produto
Criar uma simulação de empresas de tecnologia moderna em que decisões de localização, contratação, produto, preço, pesquisa, produção, marketing e financiamento tenham consequências interligadas. A IA deve competir de forma plausível, possuir estratégias distintas e reagir ao jogador sem vantagens artificiais.

## Economia — módulos e requisitos

### 1. Fundação financeira
- Separar claramente lucro contábil, fluxo de caixa, ativos, passivos e patrimônio.
- DRE mensal com receita bruta, custos variáveis, margem bruta, despesas operacionais, EBITDA/resultado operacional, juros, impostos e lucro líquido.
- Fluxo de caixa com operações, investimento e financiamento.
- Livro-razão por evento, categoria, data e entidade, sem contabilizar empréstimo como receita nem CAPEX como despesa operacional imediata.
- Reconciliação: saldo inicial + entradas - saídas = saldo final.
- Prevenir dupla contabilização em vendas, estoque, salários, impostos e obras.

### 2. Países e cidades
A escolha do país/cidade deve afetar:
- Imposto corporativo, imposto sobre folha e consumo quando aplicável.
- Burocracia/licenças e tempo/custo de abertura.
- Aluguel/terreno, salários, energia, logística e custo de importação.
- Tamanho e poder de compra do mercado, demanda por categorias e concorrência.
- Incentivos, subsídios, estabilidade, risco cambial e acesso a fornecedores.
- Não reduzir países a um único multiplicador. Exibir os fatores que compõem o custo e a oportunidade.
- Dados devem ser aproximados e identificados como abstrações de gameplay, não aconselhamento ou retrato fiscal em tempo real.

### 3. Mercado e demanda
- Demanda por segmento, faixa de preço, região e perfil de consumidor.
- Elasticidade-preço e substituição entre produtos.
- Qualidade, reputação, ecossistema, marketing, disponibilidade, avaliações e suporte influenciam escolha.
- Ciclos macroeconômicos, inflação, juros, câmbio, escassez e tendências afetam procura e custos.
- Concorrentes dividem demanda real; não criar vendas gratuitas.
- Registrar demanda atendida, perdida, estoque, backlog e market share.

### 4. Operações e escala
- Custo unitário por componentes, mão de obra, energia, logística, defeitos, garantia e escala.
- Capacidade, utilização, gargalos, prazo, estoque e capital de giro.
- Produção própria versus terceirizada, fornecedores, contratos e risco de ruptura.
- Custos de qualidade, devoluções, recalls e reputação.

### 5. Finanças estratégicas
- Empréstimos com principal, juros, prazo, parcelas e covenants simplificados.
- Investidores/rodadas, diluição, valuation e controle, quando ativados no modo avançado.
- Fluxo de caixa projetado, ponto de equilíbrio, runway e alertas de insolvência.
- Falência gradual e recuperável quando fizer sentido, com consequências transparentes.

## IA competitiva — arquitetura alvo

### 1. Perfil e personalidade
Cada rival possui:
- Arquétipo: premium, volume, inovador, integrado, especialista ou software/ecossistema.
- Horizonte de planejamento, tolerância a risco, agressividade, disciplina financeira e foco em P&D.
- Capacidades e limitações persistentes: caixa, dívida, equipe, tecnologia, reputação, capacidade e portfólio.
- Memória curta de eventos e memória estratégica de decisões relevantes.

### 2. Decisão em camadas
- Estratégia trimestral/mensal: segmentos, países, posicionamento, orçamento e metas.
- Tática mensal/semanal: contratar, pesquisar, desenvolver, precificar, produzir, negociar, expandir ou reduzir.
- Execução diária: atualizar vendas, custos, estoque e eventos com operações leves.
- Utility scoring para comparar ações por valor esperado, risco, caixa, prazo, capacidade e compatibilidade com personalidade.
- Máquina de estados ou behavior tree para executar planos com pré-condições, interrupções e fallback.

### 3. Concorrência justa
- IA só pode gastar recursos que possui e respeitar tempo, capacidade, salários, custos e regras do mundo.
- Nenhum dinheiro, tecnologia ou produto concedido sem evento/sistema explícito.
- Concorrentes podem errar, atrasar, ficar endividados, perder reputação, falir ou mudar de estratégia.
- Reagir ao jogador com atraso e informação plausível, sem conhecer dados ocultos.
- Estratégias diferenciadas e identificáveis em preços, cadência de lançamento, qualidade, marketing e investimento.

### 4. Decisões explicáveis
Registrar para debug e notícias:
- Ação escolhida.
- Alternativas consideradas.
- Pontuação/razão resumida.
- Restrições que eliminaram alternativas.
- Resultado posterior e aprendizado/ajuste.

## Performance mobile
- Simulação econômica em ticks agregados; não executar cada rival em alta frequência.
- Atualizar decisões estratégicas em intervalos maiores; cachear indicadores de mercado.
- Evitar alocações e iterações desnecessárias em cada frame.
- Separar simulação determinística da apresentação visual.
- Mesma lógica para mobile e desktop; qualidade visual não deve alterar resultados econômicos.
- Seeds reproduzíveis para testes e relatórios.

## Plano incremental de implementação

### Fase A — Auditoria e invariantes
1. Mapear todos os pontos de mutação de dinheiro, ledger, caixa e estoque.
2. Documentar ciclo de dia/mês e ordem de processamento.
3. Rodar bot_balance com seeds e durações variadas.
4. Criar testes de reconciliação financeira e ausência de dinheiro criado.
5. Medir custo por dia/mês com diferentes números de rivais.

### Fase B — Correções econômicas
1. Corrigir divergências DRE/fluxo de caixa.
2. Garantir impostos, salários, aluguel, custo de produção e juros em momentos corretos.
3. Adicionar projeção financeira e alertas.
4. Criar testes para falência, margem, empréstimo e capital de giro.

### Fase C — Países e mercado
1. Auditar dados atuais de países e origens.
2. Criar modelo explícito de custos e oportunidades por país/cidade.
3. Integrar câmbio, tributos abstratos, burocracia e demanda.
4. Adicionar elasticidade e segmentação da demanda.
5. Validar balanceamento com cenários comparáveis.

### Fase D — IA rival
1. Auditar o RivalAI atual e listar decisões já implementadas.
2. Extrair avaliação de ações para um componente de decisão testável.
3. Adicionar orçamento, horizonte, risco e personalidade.
4. Incluir planejamento de portfólio, expansão regional e resposta competitiva.
5. Implementar explicabilidade e testes de comportamento por arquétipo.

### Fase E — Balanceamento
- Rodar múltiplas seeds e estratégias (conservadora, agressiva, premium, baixo custo).
- Medir sobrevivência, lucro, caixa, market share, ritmo de lançamentos e dispersão entre rivais.
- Procurar estratégias dominantes e ciclos de inflação/deflação.
- Não ajustar números com base em uma única partida.

## Critérios de aceitação
- Testes financeiros cobrem reconciliação, DRE, caixa, empréstimos, impostos, salários, CAPEX, estoque e falência.
- Testes determinísticos reproduzem resultados com a mesma seed.
- Rivais não gastam abaixo de zero nem lançam sem completar pipeline/custos.
- Arquétipos apresentam comportamento estatisticamente distinto em simulações.
- A IA não consulta informações futuras nem dados ocultos do jogador.
- Bot de balanceamento executa vários anos e seeds sem erros.
- Nenhuma regressão em sistemas existentes de produto, equipe, loja, pesquisa e produção.
- Relatório de CI inclui comandos e resultados reais; não declarar teste não executado.

## Limites desta etapa
Este documento registra arquitetura e critérios. Nenhuma regra econômica ou comportamento de IA foi alterado ainda. A implementação deve seguir em commits pequenos, com testes e revisão.
