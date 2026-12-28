# Parâmetros de balanceamento — economia, marketing, IA e imprensa

> **Natureza dos números:** os valores abaixo são propostas iniciais de design e metas de calibração, não dados fiscais reais nem parâmetros já aplicados ao jogo. Só devem virar constantes de gameplay após simulações com múltiplas seeds e validação de diversão/dificuldade.

## 1. Princípios de economia
1. O dinheiro só entra por vendas, contratos, royalties, investimento ou financiamento explicitamente registrados.
2. Empréstimo aumenta caixa e passivo; não é receita operacional.
3. Investimento em ativos não deve ser confundido com despesa operacional recorrente.
4. Toda decisão de gasto deve mostrar custo imediato, recorrência, risco e impacto estimado.
5. O jogador precisa conseguir entender por que a empresa ganhou ou perdeu dinheiro.

### Metas de experiência (propostas)
| Indicador | Faixa-alvo inicial | Motivo |
|---|---:|---|
| Reserva de caixa recomendada | 2–4 meses de custos fixos | Evita que um evento aleatório encerre a partida |
| Alerta de runway | abaixo de 3 meses | Dá tempo para reduzir custos ou financiar |
| Estado crítico | abaixo de 1 mês ou caixa negativo | Sinaliza risco iminente de insolvência |
| Margem de contribuição positiva | obrigatória para break-even finito | Evita ponto de equilíbrio enganoso |
| Horizonte do forecast | 12 meses | Permite comparar curto e médio prazo |
| Cenários financeiros | conservador, base e otimista | Expõe incerteza em vez de prometer precisão |

O módulo atual FinanceInsights calcula runway, ponto de equilíbrio, projeção linear e saúde financeira. O próximo passo é substituir a projeção linear por calendário de recebíveis/pagáveis, dívida, sazonalidade e capital de giro, mantendo compatibilidade.

## 2. Marketing: decisão antes de gastar
- Selecionar produto, canal, região, duração e orçamento diário.
- Mostrar custo total e desembolso inicial.
- Mostrar aumento previsto de awareness e sua incerteza.
- Mostrar unidades incrementais, receita incremental, lucro incremental e ROI estimados.
- Alertar quando a campanha consome a reserva de caixa.
- Permitir comparar campanha curta/intensa com campanha longa/moderada.

| Métrica | Faixa inicial | Motivo |
|---|---:|---|
| Duração selecionável | 3–90 dias (já aplicada) | Campanhas táticas e estratégicas |
| Reserva operacional padrão | 2 meses de folha + aluguel | Proteção de liquidez |
| Cenário de ROI | pessimista/base/otimista | Reduz falsa confiança da estimativa |
| Retorno mínimo sugerido | ROI estimado acima de 0% | Campanha deve ao menos pagar o custo no cenário base |
| Aviso de baixa confiança | amostra de vendas pequena | Evita extrapolar EMA instável |

Marketing.estimate_return é uma aproximação baseada em vendas médias e margem unitária. Não deve ser apresentado como garantia, atribuição causal ou promessa de vendas.

## 3. IA concorrente: personalidade com limites reais
| Arquétipo | Prioridade | Comportamento esperado | Risco |
|---|---|---|---|
| Premium | qualidade e reputação | preço alto, P&D consistente, menos lançamentos | perder volume |
| Volume | escala e custo | preço competitivo, capacidade e eficiência | margem apertada |
| Inovadora | tecnologia | investimento em P&D e produtos diferenciados | caixa volátil |
| Integrada | ecossistema | contratos, software e hardware complementares | custo de integração |
| Conservadora | caixa e sobrevivência | reserva alta, menos dívida, expansão lenta | perder oportunidades |

### Restrições invioláveis
- A IA nunca pode gastar mais do que possui ou ignorar custos de manutenção.
- Toda ação deve respeitar prazo, equipe, capacidade e pré-requisitos.
- A IA não conhece informações ocultas do jogador.
- A reação a um lançamento deve ter atraso plausível e variar conforme personalidade.
- Uma estratégia ruim pode causar prejuízo, perda de mercado e falência.

### Métricas para simulações
- Taxa de sobrevivência em 12, 24 e 36 meses.
- Caixa médio e percentis 10/50/90.
- Lucro líquido, margem e dívida.
- Participação de mercado por categoria.
- Cadência de lançamentos e nível tecnológico.
- Frequência de decisões inviáveis (meta: zero).
- Distância comportamental entre arquétipos.

Não calibrar a IA por uma única partida. Rodar pelo menos 30 seeds por configuração, comparar os mesmos cenários e guardar resultados em CSV/relatório de CI.

## 4. Notícias: jornal do mundo simulado
- Categorias: mercado, empresa, tecnologia, crise e macroeconomia.
- Toda manchete precisa apontar para um evento real do estado simulado.
- A notícia não cria dinheiro, vendas, pesquisa ou reputação sem consequência explícita do evento.
- Impactos na percepção pública devem ser limitados, registrados e explicáveis.
- O feed deve ser cronológico, pesquisável e filtrável.
- Briefing deve separar fatos, indicadores e interpretação editorial.

## 5. Plano de implementação priorizado
| Prioridade | Entrega | Critério de conclusão |
|---|---|---|
| P0 | Auditoria do ledger e reconciliação do caixa | saldo inicial + entradas − saídas = saldo final |
| P0 | Testes de regressão financeiros | cobrir vendas, folha, aluguel, impostos, dívida e CAPEX |
| P1 | Forecast por vencimento e sazonalidade | projeção mensal reproduzível e sem mutar estado |
| P1 | Marketing em três cenários | premissas e incerteza visíveis na UI |
| P1 | Memória estratégica dos rivais | decisões registradas com motivo, custo e resultado |
| P1 | Testes estatísticos de arquétipos | diferenças consistentes entre perfis em 30+ seeds |
| P2 | Segmentação de consumidor e elasticidade | preço/qualidade/canal alteram demanda de forma testável |
| P2 | Jornal com filtros e impacto rastreável | cada manchete ligada a evento identificável |
| P2 | Painéis visuais e tutorial contextual | jogador entende custo, risco e consequência |

## 6. Definição de pronto
- Contrato de dados documentado e testes de limites/regressão.
- Nenhuma duplicação da fonte de verdade nem criação de recursos sem transação.
- Logs úteis para depuração.
- Workflow completo e smoke test da interface aprovados.
- Integração com telas existentes ou tarefa visual explicitamente aberta.
- Branch isolada até validação; não mesclar automaticamente na main.