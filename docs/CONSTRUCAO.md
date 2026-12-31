# Construção (parte 1)

Modo para colocar, mover, girar, pintar e vender móveis e plantas na sede. Entrada: **Sede › Modo construção**.

## Como funciona
- **Grade** de 0,4 m (`cell_m`). O item "gruda" na grade; rotação de 90°. Dois andares (térreo e 1º andar).
- **Sede fixa:** a fachada, as paredes, as colunas e os móveis originais continuam procedurais (`world/kit`). O que o jogador
  coloca é uma camada à parte (`BuildLayer`, uma MultiMesh por andar/item/cor). `OfficePlan` declara as áreas da sede:
  - *duras* (coluna, parede, sala de vidro, pedestais): bloqueiam sempre;
  - *macias* (bancadas, corredor, recepção): bloqueiam, mas mostram o motivo em laranja no chão.
- **Dados:** `data/building/items.json` (categorias, 15 itens, preços **provisórios**, peças, cores). Preço de venda = 60% do
  preço pago (`refund_rate`).
- **Estado:** `CompanyState.build_items` (`{uid,id,floor,cx,cz,rot,color}`), gravado no save e validado ao carregar
  (`BuildRules.sanitize`: item desconhecido, fora do mapa ou sobreposto é descartado). Limite de 600 itens.
- **Dinheiro:** só passa por `BuildRules._charge/_credit`. Quando a economia do outro chat tiver um livro-caixa, é aqui que
  entra a categoria "construção".

## Arquivos
| Camada | Arquivos |
| --- | --- |
| Domínio | `domain/building/` (catálogo, plano, regras) |
| Mundo | `world/construction/` (plano da sede, malhas, camada, controlador, miniaturas) |
| Interface | `presentation/construction/` (BuildHud, cartões, cores), `presentation/hud/build_panels.gd` |
| Dados | `data/building/items.json`, `infrastructure/world/build_data_loader.gd` |
| Testes | `tests/unit/test_build_rules.gd`, `test_build_world.gd`, `tests/touch/touch_flow.gd` (`_seq_build`) |

## Toque
- Arrastar o item (fantasma verde/vermelho) o move; arrastar o resto da tela gira a câmera.
- Tocar no chão leva o item até lá; tocar num item colocado o seleciona (mover, girar, pintar, vender).
- Depois de colocar, o fantasma pula para o próximo lugar livre (repetir é só tocar em Colocar de novo).
- Sem barras de rolagem; as 5 categorias ficam sempre visíveis.

## Como adicionar um item
1. Acrescente a entrada em `items.json` (id, nome, categoria, tamanho em células, preço, andares, `parts`).
2. As `parts` usam as mesmas peças de `MeshBuilder`; `{c}` é trocado pela cor escolhida.
3. Rode `tests/run_tests.gd`: o catálogo é validado ao abrir.

## Limites conhecidos
- Os personagens não desviam dos itens colocados, e a estação de trabalho colocada ainda **não cria mesa para funcionário**.
- Não há paredes, pisos nem escadas editáveis, nem desfazer, nem busca no catálogo, nem colocar vários segurando.
- Preços, reembolso e limites são regras de jogo provisórias, não dados de mercado.
- Verificado só em captura de tela (xvfb) e com toques simulados; falta testar no Xiaomi 12.
- Armadilha: o `.gitignore` ignora qualquer pasta chamada `build/`. Por isso o código fica em `construction/`.
