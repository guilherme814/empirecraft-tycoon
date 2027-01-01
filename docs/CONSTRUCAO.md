# Construção (núcleo modular)

Modo para colocar, mover, girar, pintar e vender móveis e plantas na sede. Entrada: **Sede › Modo construção**.

## Como funciona
- **Grade** de 0,4 m (`cell_m`). O item "gruda" na grade. Rotação em **passos de 90°, 45° ou 15°** (o passo é escolhido na
  barra de ação, "Giro"): o item guarda `rot` (0–3, quartos de volta) e `tilt` (0, 15, 30 ou 45°, a inclinação dentro do quarto
  de volta). Dois andares (térreo e 1º andar).
- **Sede fixa:** a fachada, as paredes, as colunas e os móveis originais continuam procedurais (`world/kit`). O que o jogador
  coloca é uma camada à parte (`BuildLayer`, uma MultiMesh por andar/item/cor). `OfficePlan` declara as áreas da sede:
  - *duras* (coluna, parede, sala de vidro, pedestais): bloqueiam sempre;
  - *macias* (bancadas, corredor, recepção): bloqueiam, mas mostram o motivo em laranja no chão.
- **Dados:** `data/building/items.json` (categorias, 15 itens, preços **provisórios**, peças, cores). Preço de venda = 60% do
  preço pago (`refund_rate`).
- **Estado:** `CompanyState.build_items` (`{uid,id,floor,cx,cz,rot,tilt,color}`; saves antigos entram com `tilt` 0), gravado no save e validado ao carregar
  (`BuildRules.sanitize`: item desconhecido, fora do mapa ou sobreposto é descartado). Limite de 600 itens.
- **Dinheiro:** só passa por `BuildRules._charge/_credit`. Quando a economia do outro chat tiver um livro-caixa, é aqui que
  entra a categoria "construção".

## Os três estados do fantasma
`BuildRules.check` devolve `{ok, reason, warn, warning, warnings}` e o controlador pinta o fantasma com `tint_color()`:

| Cor | Quando | Exemplo de texto |
| --- | --- | --- |
| Verde | pode colocar, sem aviso | "Pode colocar aqui." |
| Amarelo | pode colocar, mas com aviso (o botão Colocar continua ativo) | "Estreita a passagem (restam 1,3 m).", "Bloqueia o acesso a Mesa de trabalho.", "Sem espaço livre para cadeira." |
| Vermelho | não pode (o botão Colocar fica desativado) | "Bloqueado por um móvel fixo ou área reservada.", "Bloqueia a passagem dos funcionários (restam 0,7 m)." |

## Colisão física x área funcional
- **Colisão física:** cada item ocupa uma caixa orientada no chão (`Obb`, teste de eixos separadores). Com rotação de
  90° vira um retângulo alinhado; com 15°/30°/45° a caixa gira de verdade. Encostar não é sobrepor.
- **Áreas funcionais** não são colisão:
  - *Zonas de acesso* (`access` em `items.json`, em metros, a frente do item é +z): o espaço onde a pessoa senta ou fica em
    pé (cadeira da mesa, lugar no sofá). Outro item em cima dessa zona dá **aviso amarelo** ("Bloqueia o acesso a X"); a
    própria zona sem espaço livre também ("Sem espaço livre para cadeira"). Itens com `ignores_access` (a cadeira, a mesa de
    centro) podem ficar dentro das zonas dos outros, por isso uma cadeira encostada na mesa nunca incomoda.
  - *Zonas de circulação* (`BuildPlan.add_walk`, por exemplo os dois corredores do escritório): os itens podem entrar, mas a
    passagem que sobra é medida a cada 0,2 m ao longo do corredor. Sobrando menos de 0,9 m (`MIN_PASS`) e pior que antes,
    fica **vermelho**; só estreitando, fica **amarelo**. Tapete não conta.
  - O corredor de entrada continua *macio* (bloqueia de vez): é uma área aberta grande e não uma passagem estreita.

## Desfazer e refazer
`BuildHistory` (até 50 passos, não é salvo): colocar, vender e editar (mover, girar, pintar) entram na pilha. Desfazer
devolve o preço pago, refazer cobra de novo. Se o dinheiro faltar, o passo fica na pilha; se o lugar deixou de valer, o passo
é descartado com uma mensagem. Os botões ficam na coluna da esquerda e dizem o que vão desfazer. A pilha já aceita passos em
grupo (`op: "group"`) para a seleção múltipla.

## Arquivos
| Camada | Arquivos |
| --- | --- |
| Domínio | `domain/building/` (catálogo, plano, regras, `obb.gd`, `build_history.gd`) |
| Mundo | `world/construction/` (plano da sede, malhas, camada, controlador, miniaturas) |
| Interface | `presentation/construction/` (BuildHud, cartões, cores), `presentation/hud/build_panels.gd` |
| Dados | `data/building/items.json`, `infrastructure/world/build_data_loader.gd` |
| Testes | `tests/unit/test_build_rules.gd`, `test_build_modular.gd`, `test_build_world.gd`, `tests/touch/touch_flow.gd` (`_seq_build`) |

## Toque
- Arrastar o item (fantasma verde, amarelo ou vermelho) o move; arrastar o resto da tela gira a câmera.
- Tocar no chão leva o item até lá; tocar num item colocado o seleciona (mover, girar, pintar, vender).
- Depois de colocar, o fantasma pula para o próximo lugar livre (repetir é só tocar em Colocar de novo).
- Sem barras de rolagem; as 5 categorias ficam sempre visíveis.
- O texto de aviso tem altura fixa de 3 linhas, para os botões Girar, Cancelar e Colocar não pularem sob o dedo.

## Como adicionar um item
1. Acrescente a entrada em `items.json` (id, nome, categoria, tamanho em células, preço, andares, `parts`).
2. As `parts` usam as mesmas peças de `MeshBuilder`; `{c}` é trocado pela cor escolhida.
3. Rode `tests/run_tests.gd`: o catálogo é validado ao abrir.

## Limites conhecidos
- Os personagens não desviam dos itens colocados, e a estação de trabalho colocada ainda **não cria mesa para funcionário**.
- Ainda não há seleção múltipla (mover um conjunto), paredes, pisos nem escadas editáveis, nem busca no catálogo, nem colocar vários segurando.
- A altura é por andar (duas lajes); não há itens empilhados (um vaso em cima da mesa) nem itens de parede.
- Preços, reembolso, limites e a passagem mínima de 0,9 m são regras de jogo provisórias, não dados de mercado.
- Verificado só em captura de tela (xvfb) e com toques simulados; falta testar no Xiaomi 12.
- Armadilha: o `.gitignore` ignora qualquer pasta chamada `build/`. Por isso o código fica em `construction/`.
