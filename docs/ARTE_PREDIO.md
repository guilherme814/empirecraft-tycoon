# Arte do prédio da tela inicial — o que enviar e como entra no jogo

## Por que arte pronta
A imagem aprovada para a tela inicial tem iluminação, materiais e centenas de objetos únicos. Isso não se obtém desenhando
blocos 3D por código. O jogo agora **aceita arte pronta do prédio** (um PNG por fase do escritório) e põe por cima as partes
vivas: selos de status, toque nos setores e realce do setor tocado. Sem o arquivo, o jogo continua usando o prédio 3D.

A imagem que você enviou **já vem com a interface desenhada** (menu, cartões, botões). Ela não serve como arquivo do jogo,
porque a interface real apareceria duplicada. Preciso do **prédio sozinho**.

## O que enviar (PNG)
| Arquivo | Fase | Conteúdo |
|---|---|---|
| `hq_s0.png` | 0 · Garagem | 1 andar pequeno: 3 mesas, recepção simples |
| `hq_s1.png` | 1 · Escritório | térreo maior + 1º andar com laboratório e sala de servidores |
| `hq_s2.png` | 2 · Sede | + 2º andar com design e reuniões |
| `hq_s3.png` | 3 · Sede global | tudo, com cobertura (painéis solares, heliponto e drone). É a sua imagem, **sem a interface** |

Dá para começar só pelo `hq_s3.png`. As fases menores continuam no prédio 3D até chegarem.

## Requisitos
- Proporção 16:9, no mínimo 2688×1512 px (o dobro da sua imagem).
- **Só o prédio**: sem menu, cartões, botões, textos de interface, marca d'água nem barra de notícias.
- **Fundo transparente** ou um verde chapado `#00FF00` (eu removo o verde; evite verde nas peças).
- Mesma câmera, ângulo isométrico e luz nas quatro imagens, e a mesma pegada no chão: o prédio **cresce** de uma fase para a outra.
- Prédio centralizado, com folga nas bordas (a interface cobre as laterais e a parte de baixo).

## Prompt sugerido (colar no gerador, ajustando a fase)
> Isometric cutaway view of a modern tech company headquarters, stylized 3D render, soft studio lighting, clean polished
> materials, glass and white walls, warm wooden floors. Multi-floor cross-section: rooftop with solar panels and a drone
> landing pad; design and meeting floor; hardware lab with robot arm, 3D printer and workbenches; server room with racks;
> ground floor with open workspace, showroom with phone display tables and a reception desk with a glowing "NOX" wall.
> Small friendly people in lab coats and casual clothes. Landscaped garden around the base.
> Solid pure green #00FF00 background. NO user interface, NO text overlays, NO menus, NO buttons, NO watermark, NO frame.
> Same camera angle: 30 degrees elevation, 45 degrees rotation, centered.

Para as fases menores, mantenha o mesmo prompt e troque a lista de andares pelos da tabela acima.

## Licença (obrigatório no repositório público)
Anote: ferramenta usada, data e se os termos permitem uso comercial e redistribuição. Eu registro no Asset Forge como
obra do autor, com essa observação. Sem essa confirmação o arquivo não entra.

## Como entra no jogo
1. Eu removo o fundo (se for verde), ajusto o tamanho e coloco em `assets/building/`.
2. Eu mapeio os setores sobre a imagem (polígonos e posição dos selos) em `data/building_art.json`. Já existe um mapa
   provisório para a fase 3, baseado na sua imagem, que será refeito sobre a arte final.
3. Validação por captura de tela, como nas outras etapas.

## O que a arte estática não faz
O prédio vira uma ilustração fixa: os funcionários **não** aparecem andando de verdade e o drone não paira. Para ter
movimento, é preciso enviar também peças recortadas (drone, pessoas, luzes) como PNG com fundo transparente; eu as animo
por cima. Fica para uma etapa seguinte, se você quiser.
