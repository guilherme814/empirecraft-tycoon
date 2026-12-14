# Empire Asset Forge (EAF)

Ferramenta externa (Python 3.9+, só biblioteca padrão) que **cataloga, valida e documenta** os assets
externos do jogo antes de eles entrarem no Godot. Ela não baixa nada e não altera a simulação.

Regra de ouro: **cada arquivo precisa de autor, link da página de origem, licença, data de verificação,
confirmação de uso comercial/redistribuição e uma cópia da licença** em `assets/licenses/`.
O repositório é público e o APK embute o arquivo, então a redistribuição precisa estar permitida.
Nada de modelos achados em buscas aleatórias.

## Fluxo
```bash
python3 tools/empire_asset_forge/eaf.py init                    # 1ª vez: cria as pastas
python3 tools/empire_asset_forge/eaf.py add ~/mesa.glb --id office_desk_01 --name "Mesa moderna" \
    --category office --author "Autor" --url https://pagina-do-recurso --license CC0-1.0 --proof pagina.txt
python3 tools/empire_asset_forge/eaf.py validate                # mostra erros e avisos
python3 tools/empire_asset_forge/eaf.py approve office_desk_01  # valida, grava o hash e aprova
python3 tools/empire_asset_forge/eaf.py export                  # gera game_catalog.json + docs/CREDITS_ASSETS.md
python3 tools/empire_asset_forge/eaf.py report                  # reports/latest.md e latest.json
```
Depois, abra o projeto no Godot para importar o GLB e use `AssetCatalog.instantiate("office_desk_01")`
(`src/core/AssetCatalog.gd`). Se o id não existir ou o arquivo não estiver importado, devolve `null` e a
cena continua com o modelo procedural.

## Pacote 01 (obra original)
`models/make_pack_01.py` gera, sem Blender, quatro GLB originais (licença `Original`): `smartphone_premium`,
`office_desk_modern`, `office_chair_executive` e `office_monitor` (tela no nó `Screen`, material `Tela`).
Medidas em metros, pivô no centro (celular) ou na base (móveis), frente em +Z, materiais nomeados em português.
O kit (`models/glb_kit.py`) é a fonte desses modelos: para mudar um, edite o script, gere de novo
(`make_pack_01.py --out /tmp/x`), troque o arquivo em `assets/` e rode `eaf.py approve ID` para gravar o novo hash.
No escritório, a mesa e a cadeira executiva entram na malha única do cenário (`AssetCatalog.baked()` +
`MeshBuilder.add_baked()`), sem custo extra de desenho. Monitor e smartphone já estão aprovados e importados,
mas ainda não são usados em cena.

## Categorias e orçamentos iniciais (a validar no aparelho, não são limites universais)
| Categoria | Pasta | Triângulos | Textura |
|---|---|---|---|
| device / component | `assets/models/devices[/components]` | 30 000 | 2048 px |
| office / store / factory | `assets/models/{office,stores,factory}` | 10 000 | 1024 px |
| texture | `assets/textures` | — | 2048 px |
| audio | `assets/audio/library` | — | — |

Acima do orçamento é **aviso**; acima de 3x os triângulos ou de 2048 px é **erro**. Mais de 3 materiais por
objeto, arquivos grandes e texturas maiores que o declarado no manifesto também geram aviso.

## O que é erro (reprova o CI se o item estiver `approved`)
campo obrigatório ausente · licença desconhecida ou bloqueada (NC, ND, SA, GPL) · uso comercial ou
redistribuição não confirmados · sem cópia da licença · arquivo ausente, fora da pasta da categoria ou
com extensão errada · GLB truncado/inválido · extensão glTF que o Godot 4.2 não lê (Draco, meshopt) ·
hash diferente do aprovado (o arquivo mudou: revise e rode `approve` de novo) · id duplicado.

## Licenças aceitas
`CC0-1.0`, `CC-BY-4.0`, `CC-BY-3.0`, `MIT`, `Apache-2.0`, `BSD-3-Clause`, `Zlib` e `Original` (obra própria).
Licença personalizada de um pacote (por exemplo, termos próprios de um site) só entra depois de você ler o
texto e cadastrá-la em `LICENSES`, em `eaf.py`.

## Testes e CI
`python3 -m unittest discover -s tools/empire_asset_forge/tests` e
`python3 tools/empire_asset_forge/validators/validate_assets.py` rodam no GitHub Actions. O CI também
confere se `assets/manifests/game_catalog.json` e `docs/CREDITS_ASSETS.md` estão atualizados em relação ao catálogo.
A pasta `tools/` não vai para o APK.
