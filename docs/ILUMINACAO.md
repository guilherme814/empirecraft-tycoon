# Iluminação (Fase 2, parte 1)

Objetivo: abandonar o visual azulado e chegar a um ambiente corporativo natural.
Toda a regra de cor e energia mora em `project/lighting_profile.gd` (`LightingProfile`,
dados puros, sem autoload); `scenes/demo/visual_demo.gd` e `world/kit/building.gd` só aplicam.

## Causa do azul (diagnóstico)
- O céu (azul) alimentava 100% da luz ambiente.
- As luzes internas eram ~7500 K (0,85–0,88 / 0,92–0,94 / 1,0).
- A luz de preenchimento e a névoa eram azuladas; a noite era azul saturado.
- O carpete já era cinza neutro: o problema era a luz, não o material.

## O que mudou
| Item | Antes | Agora |
|---|---|---|
| Ambiente | 100% céu | cor neutra (0,86/0,85/0,83) misturada com o céu (35% dia, 30% noite) |
| Sol | branco-azulado | 5600 K de dia; a noite tende a azul lunar fraco (energia 1,25 → 0,14) |
| Preenchimento | azul (0,82/0,88/1,0) | 6500 K (branco); só sobe à noite, e só nos personagens |
| Luzes internas | ~7500 K | **3500–4500 K** por ambiente (tabela abaixo) |
| Contraste / saturação | 1,06 / 1,10 | 1,04 / 1,00 |
| Sombras | fixas | suaves por perfil (tabela abaixo) |

### Luzes por ambiente (`LightingProfile.rooms()`)
| id | K | energia | obs. |
|---|---|---|---|
| recepcao | 3500 | 1,9 | |
| showroom | 3800 | 1,45 | |
| reuniao | 4500 | 1,15 | |
| escritorio_a…d | 4200 | 1,25 | alcance 10 |
| andar_a / andar_b | 4200 | 1,25 | andar superior |

O perfil Econômico cria só as 4 primeiras luzes. Cada luz liga e desliga sozinha:
`Building.set_room_light(id, on)` / `room_light_on(id)`. Ainda **não há botão na interface**
(entra na Fase 5).

### Sombras suaves (`LightingProfile.shadows(level)`)
| perfil | filtro | desfoque | opacidade |
|---|---|---|---|
| Econômico | 1 | 1,0 | 1,00 |
| Equilibrado | 2 | 1,5 | 0,84 |
| Alto | 4 | 2,0 | 0,78 |

## Medição (razão azul/vermelho médio; 1,0 = neutro; sombras = 30% mais escuros da parte baixa)
| Cena | antes | depois |
|---|---|---|
| Escritório, dia | 1,333 (sombras 1,783) | 0,934 (0,991) |
| Escritório, noite | 1,416 (sombras 7,654) | 0,687 (0,832) |
| Fachada, dia | 1,136 (1,335) | 1,014 (1,092) |
| Recepção, dia | 1,093 (0,877) | 0,869 (0,646) |
| Recepção, noite | 0,556 | 0,557 |

Capturas em 1400×630, renderizador por software (xvfb). Não vale como medição de celular.

## Testes
`tests/unit/test_lighting.gd`: faixa de 3500–4500 K, luz interna quente, independência entre
ambientes, noite, Econômico com menos luzes, e ambiente efetivo com B/R ≤ 1,10 de dia e ≤ 1,3 à noite.
Mutação feita: escritorio_a a 7000 K e `ambient_sky = 1.0` reprovam os testes.

## Limites conhecidos
- Iluminação indireta **aproximada** (ambiente neutro + opacidade de sombra). Não há GI assada:
  LightmapGI não roda no CI sem tela.
- Reflexos e vidro "ajustados por distância" e materiais PBR: **parte 2**.
- Dia/noite ainda é o botão existente com transição suave; não está ligado ao relógio do jogo.
- Faixas de LED do teto continuam brancas puras e não acompanham as luzes por ambiente.
- Os dias ficaram mais claros (o teto do escritório quase branco) e a noite do escritório é
  quente e um pouco escura; os valores de K e energia são escolhas provisórias minhas.
- Não foi visto em celular real.
