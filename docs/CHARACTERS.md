# Personagens (funcionários, visitantes, clientes)

Obra própria, gerada por código (licença "Original"): nenhum modelo de terceiros. A ficha de conceito enviada pelo
autor do jogo serve só de referência visual e **não** está no repositório.

## Camadas
- `world/characters/human.gd` (`Human`): esqueleto de 17 ossos, animações procedurais (parado, andando, conversando, digitando),
  LOD de malha (alto/baixo por distância), LOD de comportamento (`set_animating`), expressões.
- `world/characters/human_look.gd` (`HumanLook`): só geometria e dados de aparência (corpo, roupa, cabeça, cabelo, acessórios, rosto).
- `world/kit/mesh_builder.gd`: primitivas. Novas nesta versão: `loft` (anéis elípticos, painéis parciais) e `torus`.

Regra de uso das primitivas: `ellipsoid`, `cylinder` e `torus` aplicam `xf` **em torno da origem**. Para girar uma peça em torno do
próprio centro, passe `Vector3.ZERO` como centro e ponha a posição na origem do `Transform3D`.

## Aparência (`spec`)
Chaves antigas continuam valendo (`name, female, height, skin, hair, hair_style, top, jacket, tie, pants, glasses, beard, rolled,
lanyard, briefcase, tablet`). `HumanLook.complete()` completa o que faltar **de forma determinística a partir do nome**
(o mesmo funcionário tem sempre o mesmo visual; nada novo entra no sorteio do domínio, então saves antigos continuam válidos).

| Chave | Efeito |
| --- | --- |
| `jacket` | blazer/paletó aberto com lapelas sobre `top` (camisa ou blusa) |
| `badge` (ou `lanyard`) | cordão azul-marinho e crachá com foto; visitantes (`employee: false`) não têm |
| `logo` | cubo isométrico em linhas finas no peito esquerdo (camisa, homens) |
| `belt` | cinto com fivela (padrão ligado) |
| `rolled` | mangas dobradas no antebraço |
| `watch` (`"L"`/`"R"`) | relógio; `bracelet` — pulseira dourada (mulheres) |
| `earrings`, `freckles` | argolas e sardas |
| `stubble`, `beard` | barba rala (sombra) e barba cheia |
| `hair_style` | `short, long, bun, bald` (antigos) e `wavy`, `messy_bun` (novos; `hair_keep: true` impede a troca automática) |
| `shoes`, `sole` | cores do tênis e da sola |

Paletas da ficha: `HumanLook.PALETTE_M` (preto, azul-marinho, cinza claro, oliva, vinho) e `PALETTE_F` (preto, bege, branco,
azul-marinho, roxo, marrom). O catálogo do RH (`HrCatalog.TOPS/PANTS`) usa essas cores, com o mesmo tamanho de lista de antes.

## Expressões
`neutro, sorriso, concentrado, surpreso, preocupado, determinado` (`HumanLook.EXPRESSIONS`). O rosto (olhos, pálpebras,
sobrancelhas, boca) é uma malha à parte presa ao osso da cabeça e refeita só quando a expressão muda.

- `human.set_expression("surpreso")` fixa a expressão; `human.clear_expression()` volta ao automático.
- Automático: parado/andando = neutro, conversando = sorriso, digitando = concentrado.
- Ligações previstas com o jogo (ainda não feitas): loja sem estoque ou salário atrasado = preocupado; projeto concluído = sorriso.

## Orçamento
Humano em detalhe alto < 9000 triângulos (inclui o rosto); detalhe baixo ≥ 500 e menor que o alto. Os testes
(`tests/unit/test_human_look.gd`) varrem 24 combinações de gênero, roupa e cabelo.

## Limites conhecidos
- Estilizado, não fotorrealista: cabelo em tufos de elipsoides, sem fios; pele sem poros; rosto sem textura.
- Sem piscar, sem boca falando e sem olhar para o alvo.
- Mãos e rostos precisam de câmera próxima para ler; no escritório (5 a 20 m) leem como silhueta com detalhes de roupa.
