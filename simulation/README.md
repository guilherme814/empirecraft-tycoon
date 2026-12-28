# Simulação

A camada é determinística e depende somente de `domain/`.

- `economy/economy_simulation.gd`: ciclo diário, fechamento mensal, tributos e integração entre sistemas.
- `market/market_simulation.gd`: demanda por categoria, ofertas, capacidade finita, unidades entregues e vendas perdidas.
- `ai/rival_ai.gd`: políticas de preço, posicionamento, P&D, marketing e capacidade, com reserva operacional.
- `research/research_simulation.gd`: custos, pré-requisitos, eficiência de equipe, progresso e conclusão de tecnologias.

A infraestrutura carrega os catálogos JSON e entrega os dados validados à sessão. A simulação não acessa arquivos, nós, cenas nem a interface.
