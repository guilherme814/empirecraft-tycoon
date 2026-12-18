# Pipeline 3D — Blender, Godot e polimento gráfico

## Ferramentas

- **Blender 4.x:** modelagem procedural e edição manual, bevels, normais, materiais PBR, iluminação de estúdio e exportação glTF 2.0/GLB.
- **Godot 4.2.1:** importação GLB, materiais compatíveis com GL Compatibility, cenas, LOD/culling, profiler e captura de tela.
- **Krita / GIMP:** mapas de textura, máscaras, decals e acabamento 2D.
- **Material Maker (opcional):** criação procedural de texturas PBR sem depender de pacotes proprietários.
- **Git LFS (se necessário):** versionamento de fontes .blend e assets binários maiores; evitar colocar arquivos gigantes diretamente no histórico normal.

## Primeiro asset-fonte: smartphone premium

Arquivo gerador: `tools/blender/build_phone_hero.py`.

Com Blender 4.x instalado, na raiz do repositório:

```bash
blender --background --python tools/blender/build_phone_hero.py
```

Saídas esperadas:
- `assets/3d/generated/device_empire_phone.blend` — fonte editável.
- `assets/3d/generated/device_empire_phone.glb` — malha de produto exportada para importação no Godot.
- `assets/3d/generated/device_empire_phone_hero.png` — caminho de render configurado na cena; executar um render para produzir a imagem.

O gerador constrói chassi unibody, vidro frontal, painel OLED, ilha de câmera, três lentes com anéis usinados, botões, quebras de antena, porta USB-C e perfurações, além de um rig de luz para render de apresentação. O asset é uma base de arte, não uma réplica de marca comercial.

## Integração no jogo — política de segurança

O gerador ainda não substitui `src/gfx3d/DeviceModel.gd`. O modelo procedural atual continua sendo o fallback obrigatório e a fonte compatível com os designs configuráveis. Antes de integrar o GLB ao runtime:
1. Importar o GLB em uma cena isolada no Godot.
2. Confirmar escala, eixo frontal, pivô, orientação e materiais.
3. Comparar com o modelo procedural para todas as opções de design e cores.
4. Só usar o GLB como variante visual quando não eliminar opções que já funcionam.
5. Preservar o fallback procedural para perfil Eco, aparelhos fracos e qualquer erro de importação.
6. Capturar retrato e paisagem em Android real e medir frame time p95.

## Orçamento gráfico

- Evitar transparência desnecessária em vidro; preferir materiais opacos com roughness/metallic controlados.
- Evitar subdivisão excessiva; bevels devem ser aplicados e a malha inspecionada.
- Texturas em potência de 2, atlas quando possível e mipmaps para superfícies reduzidas.
- Não usar sombras dinâmicas em todas as luzes no Android; usar uma key light e preenchimento simples.
- Não ativar SSAO, glow ou filtros caros globalmente sem perfil medido.
- Preparar LOD ou versões simplificadas para loja e miniaturas.
- Não aceitar asset externo sem licença comercial e redistribuição confirmadas pelo Asset Forge.

## Estado desta entrega

O script fonte foi adicionado ao repositório. Nesta sessão não há executável Blender nem módulo `bpy` instalado no ambiente, portanto o .blend, GLB e render ainda não foram gerados ou validados. A integração runtime permanece pendente; não se deve afirmar que o jogo já está exibindo este modelo.
