# Iluminação (Fase 2, partes 1 e 2)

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
- Iluminação indireta **aproximada** (ambiente neutro + rebote quente do piso + opacidade de sombra). Não há GI assada:
  LightmapGI não roda no CI sem tela.
- Os dias ficaram mais claros (o teto do escritório quase branco) e a noite do escritório é
  quente e um pouco escura; os valores de K e energia são escolhas provisórias minhas.
- Não foi visto em celular real.

---

# Parte 2 (v0.17.0): vidro por distância, PBR, rebote, LEDs e relógio do dia

## Relógio do dia (`domain/common/day_cycle.gd`, `DayCycle`)
- O jogo conta **dias** (3 s cada a 1x) e não tem hora. O relógio visual é separado: um dia inteiro dura
  `CYCLE_SECONDS = 240 s` a 1x, **acelera com a velocidade do jogo e para na pausa**.
- Botão de hora: **Dia** (16:00 fixo) → **Noite** (23:00 fixo, com time-lapse até lá) → **Auto** (`Auto HH:MM`).
- Amanhecer 5:30–7:30 e anoitecer 17:30–19:30, suaves (`night_factor`). Luz dourada perto do nascer e do
  pôr do sol (`golden_factor`, pico 0,8; o menu usa 1,0). Elevação do sol de 8° a 60° (`sun_elevation`);
  de noite a "lua" fica fixa a 25° com energia 0,24 (antes 0,14: o exterior ficava quase preto).
- A hora **não é salva** no save; ao abrir, começa em Dia.
- O menu principal continua com a luz de fim de tarde fixa.

## Vidro por distância (`LightingProfile.glass`, `Mats.set_glass_view`)
Distância da câmera ao centro do prédio, 14 m (perto) a 60 m (longe), atualizada 10 vezes por segundo:
| | perto | longe |
|---|---|---|
| opacidade do vidro claro | 0,10 | 0,34 |
| opacidade do vidro escuro | 0,40 | 0,66 |
| rugosidade | 0,07 | 0,02 |
| reflexo (specular) | 0,55 | 1,00 |
À noite, por fora, a opacidade cai até 45% para o interior aceso aparecer (o céu escuro quase não reflete).
É um ajuste de material por distância, **não** reflexo em tempo real (o renderizador Compatibility não tem SSR).

## Materiais PBR (`Mats`)
Mapa de **rugosidade** por textura para mármore, porcelanato, granito, madeira, ripado, concreto, piso
externo, couro e os tecidos/tapete (variação `ROUGH_AMP`: polidos variam até 35%, tecidos 5%).
A rugosidade base é compensada para a **média final continuar a pedida** (o teste confere o mármore em 0,14).
Já existiam albedo e normal procedurais; o mapa de rugosidade reaproveita o mesmo ruído (sem custo de CPU relevante).

## Luz indireta (aproximada)
O ambiente vindo "de baixo" do céu passou de cinza azulado para **bege quente** (0,74/0,70/0,64 de dia),
o que imita o rebote do piso no teto e nas faces viradas para baixo. Não há GI assada nem sonda de reflexo.

## LEDs do teto por ambiente
As faixas `emit_cool` (azul-claro) do forro foram trocadas por `emit_room:<id>`: cor pelo **Kelvin do
ambiente** e liga/desliga junto com `Building.set_room_light`. Ambientes sem luz no perfil Econômico
mantêm o LED aceso.

## Testes
`tests/unit/test_day_cycle.gd` (novo) e mais suítes em `tests/unit/test_lighting.gd` (vidro, rebote, PBR, LEDs).
Mutações feitas (9 falhas detectadas): vidro sem variação por distância, LED que não apaga, relógio que
não pausa. Capturas por software em 1400×630 (nascer, meio-dia, pôr do sol, noite).

## Limites (parte 2)
- Sem reflexo real nem GI assada; "indireta" é uma aproximação por cor de ambiente.
- Sem botão na interface para luzes por ambiente (Fase 5); só `Building.set_room_light`.
- A hora não é salva e o ciclo (240 s por dia a 1x) é um valor meu, provisório.
- Perto do vidro, a "distância" é da câmera ao centro do prédio, não até a fachada; câmeras
  encostadas em uma parede lateral usam a transparência de "longe".
- Não foi visto em celular real; o custo do mapa de rugosidade e da troca de material por distância
  no Xiaomi 12 precisa de medição.
