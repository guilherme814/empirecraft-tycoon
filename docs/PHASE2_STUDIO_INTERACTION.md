# Fase 2 — primeira entrega do estúdio de produtos (v0.24)

**Branch:** `polish/v0.24-studio-interaction`  
**Base:** `polish/v0.23-quality-overhaul-spec`  
**Escopo desta entrega:** interação e enquadramento do visualizador 3D. Esta é uma primeira fatia da Fase 2, não a conclusão integral do redesign do estúdio.

## Mudanças implementadas

### `src/ui/DeviceViewer.gd`
- Adicionado zoom com limites para impedir que a câmera atravesse o produto ou se afaste excessivamente.
- Desktop: roda do mouse aproxima/afasta; arrasto com botão esquerdo continua girando.
- Android: arrasto de um dedo gira o produto; gesto de pinça com dois dedos controla o zoom.
- Adicionado botão **Recentrar**, que restaura yaw, pitch e zoom padrão.
- Ajuste conservador da distância da câmera para painéis estreitos, reduzindo o risco de cortar produtos largos em proporções próximas de retrato.
- Mantido o modelo procedural, a visão técnica, o perfil Eco e a política de renderização somente quando visível.

### `src/ui/pages/ProductsPage.gd`
- Texto da prévia atualizado para explicar arrasto, pinça e recentralização.

## O que não foi alterado

- Nenhuma regra de custo, qualidade, desempenho, compatibilidade, vendas ou balanceamento.
- Nenhum formato de save ou `SAVE_VERSION`.
- Nenhum catálogo ou asset externo.
- Nenhum modelo procedural foi removido.
- Nenhuma troca de engine ou renderer.

## Ferramentas e método

- **GitHub:** branch isolada, commits pequenos, diff revisável e Pull Request empilhado sobre a especificação v0.23.
- **Godot 4.2.1:** deve validar importação, GDScript, cena e UI smoke pelo GitHub Actions.
- **Godot Remote Scene Tree / Debugger:** inspeção manual recomendada se o botão ou gesto não responder em runtime.
- **Godot Profiler / Monitors:** medir o visualizador nos perfis Eco/Balanceado/Alto após a validação funcional.
- **Capturas de tela:** comparar a mesma categoria e resolução antes/depois, em retrato e paisagem, incluindo prévia normal, zoom máximo/mínimo, câmera recentralizada e visão técnica.

## Estado de validação

Esta alteração foi feita via GitHub e **não foi executada localmente no editor Godot nesta sessão**. Não há captura real pós-alteração nem teste físico Android anexado neste commit. O CI precisa confirmar importação e testes automatizados; depois disso, a validação visual/física continua obrigatória.

## Critérios de aceite desta fatia

- [ ] Projeto importa sem erro em Godot 4.2.1.
- [ ] UI smoke e testes de simulação continuam passando.
- [ ] Arrasto gira em Android e desktop.
- [ ] Pinça aproxima/afasta sem saltos ou inversão.
- [ ] Zoom respeita limites.
- [ ] Recentrar restaura enquadramento.
- [ ] Smartphone, notebook, smartwatch e console permanecem enquadrados.
- [ ] Capturas reais antes/depois em retrato e paisagem.
- [ ] Profiler medido em pelo menos um aparelho Android físico.

## Próximas partes da Fase 2

1. Refinar o rig de iluminação e fundo do estúdio sem elevar custo no perfil Eco.
2. Melhorar geometria e materiais por categoria, priorizando notebook e smartphone.
3. Melhorar a visão explodida com etiquetas e correspondência visual mais clara das peças selecionadas.
4. Revisar o layout responsivo do formulário e prévia para telas estreitas.
5. Criar capturas automatizadas determinísticas depois de confirmar a estabilidade das cenas de screenshot existentes.

## Expansão do pipeline 3D (mesma branch)

- Adicionado `tools/blender/build_phone_hero.py`: gerador fonte para Blender 4.x de um smartphone premium com chassi, vidro, painel OLED, ilha de câmera, três lentes, botões, antenas, USB-C e rig de iluminação.
- Adicionado `docs/3D_ART_PIPELINE.md`: pipeline Blender → GLB → Godot, política de fallback, orçamento gráfico Android e validação.
- O script exporta `.blend` editável e `.glb` para integração, sem substituir o modelo procedural existente.
- **Limitação verificada:** o ambiente desta sessão não possui executável Blender nem módulo `bpy`; portanto não gerei nem validei o arquivo .blend, GLB ou render. A integração runtime não foi feita.
