# Aplicação

Casos de uso que coordenam domínio, simulação e infraestrutura. É a API entre cenas/mundo/UI e regras do jogo.

## Sessão da campanha

GameSession é a porta de entrada para fundação, relógio, pausa/velocidade, RH, jornadas, férias, pesquisa, lançamentos, marketing, inventário, finanças, mercado, rivais e analytics.

StudioSession coordena a criação de smartphones sem mover regras de avaliação para a interface.

## Regras

- Telas não devem mudar CompanyState diretamente.
- Métodos cmd_* validam e executam alterações; métodos query_* retornam dados para apresentação.
- Não mover cálculos de domínio para componentes da HUD.
- Dependências permitidas: domain/, simulation/ e serviços específicos de infrastructure/.
