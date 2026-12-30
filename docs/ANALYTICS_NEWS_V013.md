# Analytics, reputação e notícias — v0.13.0

## Objetivo

Transformar a camada de gestão do EmpireCraft Tycoon em um centro de inteligência empresarial legível, bonito e causal. O jogador precisa entender não apenas os números atuais, mas por que mudaram, de onde veio cada entrada/saída e qual decisão pode alterar a tendência.

Esta especificação parte da arquitetura econômica da branch `economy/ai-v012`. Ela não altera `main`, não substitui o livro-caixa e não autoriza duplicar a simulação dentro da interface.

## Princípios obrigatórios

1. **Uma fonte de verdade:** gráficos consultam snapshots e registros persistidos da simulação; nunca calculam uma segunda economia.
2. **Causalidade:** cada indicador deve apontar para eventos que o explicam (venda, salário, imposto, marketing, P&D, investimento, evento mundial).
3. **Histórico consistente:** dados mensais e diários precisam sobreviver a save/load e migração.
4. **Sem números inventados:** quando não há histórico suficiente, mostrar “dados insuficientes” e o intervalo disponível.
5. **Mobile-first:** cartões legíveis em telas estreitas, gráficos com toque, legendas curtas e sem excesso de informação simultânea.
6. **Desempenho:** agregar dados antigos por dia/semana/mês; não redesenhar nem recalcular a simulação a cada frame.
7. **Acessibilidade:** não depender apenas de cor; usar rótulos, sinais, valores e padrões visuais.

## Navegação proposta

Criar uma área **Inteligência** com quatro páginas:

- **Visão geral:** saúde financeira, fãs, reputação, vendas, participação e alertas.
- **Finanças:** receitas, despesas, lucro, caixa, runway, margem e composição de custos.
- **Marca e público:** fãs, reputação, consciência de marca, satisfação, retenção e conversão.
- **Notícias:** feed editorial com acontecimentos mundiais, tecnologia, concorrentes e notícias da própria empresa.

A central de notificações continua para lembretes operacionais. Notícias são conteúdo editorial com contexto, impacto e ligação para a página relacionada; não devem ser apenas uma cópia das notificações.

## Catálogo de gráficos

### Visão geral

1. **Resumo financeiro:** receita, despesas e lucro operacional por período (linhas ou barras agrupadas).
2. **Caixa disponível:** saldo final por dia/mês, com faixa de reserva operacional e marcações de eventos extraordinários.
3. **Público e marca:** fãs e reputação em duas séries normalizadas/legendas separadas; não misturar unidades no mesmo eixo sem explicitar escala.
4. **Mercado:** participação por categoria ao longo do tempo, com opção de selecionar categoria.
5. **Desempenho comercial:** unidades vendidas, receita e vendas perdidas; alternar métrica para evitar eixos incompatíveis.

### Finanças

- Entradas por origem: vendas, royalties, investimentos e outras receitas.
- Saídas por destino: folha, produção/COGS, marketing, P&D, operação, impostos, juros e dividendos.
- Lucro bruto e operacional; margem percentual.
- Fluxo de caixa: saldo inicial + entradas - saídas = saldo final.
- Runway estimado em meses, sempre acompanhado da premissa usada.
- Ponto de equilíbrio e distância até ele.
- Bolsa: valor de mercado, preço de ação e dividendos em série própria, sem somar valorização acionária à receita operacional.

### Marca e público

- Total de fãs e variação líquida por período.
- Novos fãs, fãs perdidos e saldo líquido.
- Reputação (escala explícita, por exemplo 0–100) e histórico de mudanças.
- Consciência de marca, satisfação e conversão, quando esses sistemas fornecerem dados reais.
- Aquisição por origem (campanha, lançamento, evento, orgânico), apenas quando a origem for registrada.
- Comparação com concorrentes somente quando as métricas forem comparáveis e existentes.

## Contrato de dados

Adicionar um serviço de leitura, por exemplo `AnalyticsService`, que recebe a sessão/estado e devolve DTOs imutáveis para a interface.

Estruturas mínimas sugeridas:

- `MetricSample`: `day`, `period`, `metric_id`, `value`, `unit`, `source`.
- `LedgerEntry`: reaproveitar o livro-caixa atual; acrescentar categoria/subcategoria e referência causal quando necessário.
- `AudienceDelta`: `day`, `new_fans`, `lost_fans`, `net_fans`, `cause_id`, `source_id`.
- `BrandSnapshot`: `day`, `reputation`, `awareness`, `satisfaction` (campos opcionais até existirem na simulação).
- `NewsItem`: `id`, `day`, `category`, `headline`, `summary`, `body`, `source_name`, `impact_metrics`, `related_entity_id`, `read`, `importance`.

Não tornar campos opcionais em zeros silenciosos. Um valor ausente deve ser representado como indisponível, não como zero.

## Modelo de causalidade

Todo evento que altera um indicador importante deve emitir um registro de impacto:

- Venda/entrega: receita, unidades, custo variável e participação.
- Folha/contratação: despesa de pessoal e capacidade.
- Marketing: despesa, alcance, consciência, aquisição e conversão, se modelados.
- P&D: investimento, progresso e eventual efeito tecnológico.
- Impostos: saída de caixa e resultado líquido.
- Lançamento rival: preço/qualidade relativa, demanda e participação afetadas.
- Evento mundial: categorias e indicadores afetados, magnitude e duração.

O feed de notícias consome esses eventos. Não deve inventar consequências narrativas que não existam no estado da simulação.

## Regras dos gráficos

- Eixos sempre nomeados com unidade e intervalo temporal visível.
- Tooltip/toque mostra data, valor formatado e variação contra período anterior.
- Legenda clicável para ligar/desligar séries.
- Seletores: 7 dias, 30 dias, 90 dias, 1 ano e histórico completo (somente quando houver dados).
- Linha de tendência deve ser identificada como média/estimativa, nunca confundida com dado real.
- Comparação de períodos deve usar intervalos equivalentes.
- Valores monetários seguem a moeda configurada no jogo.
- Séries com unidades diferentes ficam em gráficos separados ou usam eixos explicitamente identificados.
- Gráficos vazios exibem orientação útil e não eixos falsos.
- Não usar animações pesadas; transições curtas e respeitar o perfil de qualidade Android.

## Direção visual

- Estilo coerente com o HUD Liquid Glass já existente: painéis translúcidos, hierarquia tipográfica forte, contraste alto e acentos controlados.
- Um gráfico principal por cartão, com título, frase de interpretação e valor atual.
- Layout responsivo: uma coluna em telefone; duas colunas em telas maiores; gráficos financeiros detalhados em largura total.
- Paleta semântica consistente, mas reforçada por texto/ícones: positivo, negativo, neutro e projeção.
- Evitar dashboards cheios de mini-gráficos ilegíveis. Priorizar leitura e comparação.
- Implementar componente reutilizável de gráfico nativo Godot (Control + draw primitives) ou solução equivalente já presente no projeto; não adicionar dependência pesada sem medição.
- Suportar toque, foco e navegação por teclado/controle.

## Notícias: experiência e conteúdo

Categorias:
- Mundo e economia
- Tecnologia
- Concorrência
- Sua empresa
- Mercado financeiro

Cada notícia deve conter:
- manchete curta e específica;
- resumo de uma ou duas frases;
- data do jogo;
- origem identificada (simulação, empresa rival ou evento mundial);
- impacto mensurável quando houver;
- link interno para o indicador, produto, rival ou campanha relacionada.

Filtros: todas, não lidas, categoria e importância. Ordenação cronológica por padrão, com destaque editorial para acontecimentos relevantes. Notícias repetidas devem ser agrupadas/atualizadas quando representam o mesmo evento contínuo.

Exemplos de manchetes geradas a partir de eventos reais:
- “Custos de componentes pressionam a margem dos fabricantes” — mostrar quais custos subiram e a variação.
- “A campanha amplia a base de fãs” — mostrar gasto, novos fãs e custo de aquisição.
- “Concorrente lança aparelho premium” — mostrar preço, qualidade e categoria, e a alteração observada na participação.
- “Lucro operacional recua apesar do aumento das vendas” — explicar a contribuição de custos e margem.

## Validação e testes

### Unidade
- Reconciliação do caixa: saldo inicial + entradas - saídas = saldo final.
- Soma das categorias de receita/despesa reconcilia com o livro-caixa.
- Fãs: fãs iniciais + novos - perdidos = fãs finais.
- Reputação permanece nos limites definidos e cada delta tem origem válida.
- Eventos geram uma única notícia, sem duplicação em load/replay.
- Métricas indisponíveis não viram zero.
- Seletores de período retornam datas e amostras corretas.

### Integração
- Simular campanhas, vendas, folha, impostos, P&D, lançamentos rivais e crises.
- Confirmar que os gráficos refletem os eventos após fechamento de dia/mês.
- Salvar/carregar e comparar séries antes/depois (round-trip).
- Migrar saves antigos sem fabricar histórico retroativo.
- Verificar que abrir o dashboard não altera a simulação.

### UI e Android
- UI smoke em resoluções estreitas e largas.
- Teste de toque em tooltips, filtros e legendas.
- Medir tempo de abertura, CPU e memória com histórico longo.
- Validar escalas, truncamento, rolagem e contraste.

## Ordem de implementação

1. Auditar os campos existentes no estado, livro-caixa, mercado, reputação e marketing; documentar gaps.
2. Implementar snapshots e agregação histórica com persistência/migração.
3. Construir componentes de gráfico reutilizáveis e testar escalas/formatadores.
4. Entregar Finanças com reconciliação do livro-caixa.
5. Entregar Marca e público após confirmar quais métricas já existem; não inventar fãs/satisfação.
6. Ligar eventos causais ao feed editorial.
7. Entregar Notícias com filtros, leitura e links internos.
8. Integrar a visão geral e realizar balanceamento de longo prazo.

## Critérios de aceite

- O jogador consegue explicar cada entrada e saída de caixa olhando a composição e os eventos relacionados.
- Receita, despesas, lucro e saldo reconciliam com o livro-caixa.
- Fãs e reputação têm histórico, variação e causas verificáveis.
- Notícias são geradas por acontecimentos reais da simulação e apontam para seus impactos.
- Nenhum gráfico apresenta dados fictícios como dados medidos.
- Interface é legível em Android e mantém desempenho com histórico extenso.
- Todos os testes de simulação, persistência, UI smoke e exportação Android passam antes de considerar a atualização concluída.
