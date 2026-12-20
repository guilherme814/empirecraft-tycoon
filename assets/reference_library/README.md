# Visual Reference Library — Device Empire

Biblioteca separada de referências visuais e ferramentas de prototipagem para orientar a evolução de **Device Empire / EmpireCraft Tycoon**. Este diretório não é carregado pelo jogo e não altera cenas, scripts de produção, economia, saves ou exportações.

## Pranchas visuais incluídas

As oito imagens SVG são ilustrações vetoriais originais em perspectiva isométrica/3D estilizada, feitas para servir como *concept references* e guias de modelagem. Não são modelos 3D finais nem capturas de outros jogos.

| Arquivo | Referência | O que orientar |
|---|---|---|
| [smartphone-flagship.svg](images/smartphone-flagship.svg) | Smartphone premium | chassis, vidro, tela, câmeras, materiais |
| [laptop-premium.svg](images/laptop-premium.svg) | Notebook premium | dobradiça, teclado, tela, espessura |
| [smartwatch-wearable.svg](images/smartwatch-wearable.svg) | Wearable | pulseira, caixa, sensores, mostrador |
| [semiconductor-chip.svg](images/semiconductor-chip.svg) | SoC / chip | encapsulamento, die, pinos, dissipação |
| [retail-store-isometric.svg](images/retail-store-isometric.svg) | Loja tecnológica | fachada, vitrines, prateleiras, circulação |
| [electronics-factory.svg](images/electronics-factory.svg) | Fábrica | módulos, capacidade, fluxo de produção |
| [rd-office-isometric.svg](images/rd-office-isometric.svg) | Escritório de P&D | estações, protótipos, equipe |
| [ecosystem-dashboard.svg](images/ecosystem-dashboard.svg) | Centro de gestão | painéis, KPIs e hierarquia visual |

## Referências externas para assets 3D reais

Use estas bibliotecas como fontes de pesquisa; não copie arquivos para o projeto sem verificar a licença de cada asset e guardar o comprovante/atribuição quando exigido.

- [Poly Haven](https://polyhaven.com/) — HDRIs, texturas e modelos 3D CC0.
- [ambientCG](https://ambientcg.com/) — materiais PBR e texturas CC0.
- [Kenney](https://kenney.nl/assets) — pacotes de assets de jogos; conferir licença e escopo do pacote.
- [Quaternius](https://quaternius.com/) — modelos 3D low-poly e pacotes gratuitos; conferir licença por pacote.
- [BlenderKit](https://www.blenderkit.com/) — modelos e materiais; filtrar por licença compatível.
- [Sketchfab — downloadable models](https://sketchfab.com/3d-models) — conferir licença individual; não assumir que todo modelo pode ser redistribuído.

**Política:** preferir CC0 ou CC-BY; nunca incluir NC/ND, assets sem licença identificável ou arquivos extraídos de jogos comerciais. Para CC-BY, registrar autor, URL, licença e alterações em `ASSET_CREDITS.csv`.

## Estrutura recomendada de produção

```
assets/reference_library/
  README.md
  ASSET_CREDITS.csv
  catalog.json
  images/                 # pranchas de referência SVG
  tools/
    validate_asset_library.py
    blender_batch_export.py
  examples/
    product_turntable.gd
    product_preview_material.gdshader
```

## Fluxo de trabalho

1. Escolher uma prancha como alvo visual.
2. Encontrar/criar um modelo original no Blender.
3. Aplicar materiais PBR e iluminação de estúdio.
4. Exportar como glTF 2.0 binary (`.glb`).
5. Rodar `python tools/validate_asset_library.py`.
6. Registrar origem/licença em `ASSET_CREDITS.csv`.
7. Importar primeiro numa cena de protótipo isolada; só depois integrar à cena principal.

## Regras para Android

- Modelos de produto: começar com 10k–35k triângulos como orçamento inicial, ajustar por categoria.
- Preferir GLB, texturas 1K/2K e materiais compartilhados.
- Usar LOD ou simplificação para objetos distantes e instancing para vitrines repetidas.
- Evitar transparência em excesso e luzes dinâmicas por objeto.
- Não adicionar assets pesados ao APK sem medir tamanho, memória e tempo de importação.
- Manter as cenas de protótipo fora do fluxo de produção até aprovação visual e de desempenho.
