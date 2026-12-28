# Economia e IA — base v0.12.0

## Escopo desta entrega
A economia foi portada para a arquitetura em camadas da v0.12.0. Nenhum script da interface ou do Smartphone Studio é alterado.

- `domain/economy`: livro-caixa, métricas financeiras e bolsa.
- `simulation/market`: alocação de demanda, vendas realizadas, capacidade e procura não atendida.
- `simulation/ai`: políticas rivais determinísticas com reserva de caixa.
- `simulation/research`: custos, pré-requisitos, antecipação e progresso de P&D.
- `simulation/economy`: relógio operacional, despesas, tributos e fechamento mensal.
- `infrastructure/world/economy_data_loader.gd`: leitura e validação dos dados JSON.

## Regras principais
1. Receita do jogador só existe quando uma unidade é vendida e entregue; custo de mercadoria acompanha as unidades vendidas.
2. Cada oferta tem capacidade diária finita. A demanda não atendida é registrada como venda perdida.
3. Participação de mercado usa unidades realizadas, não intenção/atratividade.
4. A IA rival decide semanalmente, sem aleatoriedade, e não pode gastar o caixa reservado a dois meses de folha e custos fixos.
5. A empresa paga despesas operacionais diariamente, folha no início do mês e tributos no fechamento.
6. IPO limita free float a 49%; dividendos e recompra respeitam reserva operacional. Ações não são receita operacional.
7. P&D exige pré-requisitos, equipe de pesquisa, caixa e tecnologia antecipável para o ano corrente.

## Integração do Studio
O comando `GameSession.cmd_publish_product` publica uma oferta pronta com categoria, qualidade, preço, custo e capacidade. O Studio v0.12 ainda mantém `Iniciar Desenvolvimento` desativado, portanto os produtos só entram no mercado quando o futuro fluxo de protótipo/produção chamar esse comando. A base já inclui categorias de smartphone e microfone.

## Limites assumidos
- Oferta e procura são agregadas por categoria; não há fornecedores, estoque físico, lotes, logística, devoluções ou ordens de compra nesta fatia.
- A demanda diária e os perfis concorrentes são dados fictícios de balanceamento.
- A formação de preço das ações é uma reavaliação fundamentalista mensal simplificada, não uma bolsa com livro de ordens, investidores individuais ou negociação em tempo real.
- A tributação usa taxas fictícias e configuráveis; não representa legislação de um país real.
- P&D atual usa equipe e calendário já existentes. Condições de laboratório ainda não estão implementadas.
- A conclusão de uma pesquisa passa a existir no estado persistido; a disponibilidade de componentes do Studio ainda segue o seu mecanismo temporal atual e precisará consumir explicitamente a lista de tecnologias pesquisadas numa integração futura.
- Os valores de demanda, preços, custos e impostos são parâmetros iniciais para testes de balanceamento, não valores finais.
