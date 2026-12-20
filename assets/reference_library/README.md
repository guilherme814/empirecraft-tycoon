# Device Empire — Visual Reference Library

Biblioteca separada de referências visuais e planos de desenvolvimento. Não é carregada automaticamente pelo jogo e não altera cenas de produção, economia, saves ou exportação Android.

## Conteúdo visual
8 ilustrações individuais existentes: smartphone premium, notebook, smartwatch, SoC, loja, fábrica, escritório de P&D e dashboard.

4 novas pranchas SVG com 6 painéis cada:
- [Software & OS](images/software-systems-atlas.svg): desktop OS, mobile OS, IDE/debugger, marketplace, OTA e suíte de produtividade.
- [Hardware & térmica](images/hardware-thermal-atlas.svg): CPU/SoC, vapor chamber, heatmap, benchmark, GPU/placa-mãe e bateria/câmera/storage.
- [Personagens](images/characters-company-atlas.svg): engenheiros, CEO, designer, QA, marketing e varejo.
- [Empresa e mercado](images/company-market-atlas.svg): escritório, fábrica, loja, mídia, rivais e cloud.

Total: 12 arquivos SVG e mais de 30 painéis temáticos.

## Personagens
As referências atuais são guias vetoriais estilizados de papéis e diversidade, não retratos fotorrealistas nem modelos 3D. O objetivo de arte final é personagem 3D realista original, com variedade facial, cabelo, roupas profissionais, rig corporal/facial e animações.

## Planos de sistemas
Veja [GAME_SYSTEMS_ATLAS.md](GAME_SYSTEMS_ATLAS.md) para OS, software, CPU, dissipação, testes de processamento, aquecimento, benchmark, funcionários, escritórios, fábricas, lojas, imprensa e IA concorrente.

## Fontes 3D com licenças a verificar
[Poly Haven](https://polyhaven.com/) (CC0), [ambientCG](https://ambientcg.com/) (CC0), [Kenney](https://kenney.nl/assets), [Quaternius](https://quaternius.com/), [BlenderKit](https://www.blenderkit.com/) e [Sketchfab](https://sketchfab.com/3d-models). Verificar licença de cada asset e registrar autoria, URL, licença e alterações em ASSET_CREDITS.csv. Não copiar assets de jogos comerciais.

## Pipeline
Referência -> modelo original Blender -> PBR/UV/LOD -> GLB -> créditos -> validação -> protótipo isolado -> perfil de desempenho -> integração aprovada.
