# Especificação de implementação — Device Empire v0.23

**Objetivo:** transformar a base v0.21/v0.22 em uma experiência de tycoon premium, sem reescrever a arquitetura, trocar de engine ou quebrar saves.
**Engine e plataforma:** Godot 4.2.1, GDScript, GL Compatibility, Android em primeiro lugar.
**Branch de trabalho:** `polish/v0.23-quality-overhaul-spec`.
**Base:** commit `dde0b5a3b3ad6ba5fd292e96cbdd7b68c2f6ccee`.
**Natureza deste documento:** especificação executável para implementação por lotes. Não afirma que as melhorias descritas já estejam implementadas.

---

## 1. Diagnóstico visual das capturas e vídeos fornecidos

As referências mostram as páginas de Lojas, Produtos/Estúdio, Sistema e Hardware, além do escritório 3D.

### Problemas observáveis

1. **Estúdio de produtos:** o fluxo de configuração é funcional, mas a tela se comporta como um formulário extenso. O painel de escolhas ocupa grande parte da área e o produto fica confinado à coluna direita. A hierarquia entre etapa, configuração, custo e resultado final não é suficientemente clara.
2. **Modelos 3D:** smartphones e notebook têm silhuetas reconhecíveis, porém acabamento, espessura, materiais, detalhes de câmera/teclado/portas e qualidade de apresentação ainda lembram modelos de protótipo. A prévia do notebook na captura tem aparência particularmente simplificada.
3. **Visão técnica/explodida:** é uma boa base, mas precisa de componentes mais legíveis, etiquetas, separação visual e correspondência clara entre peça selecionada e peça renderizada.
4. **Lojas:** os ambientes isométricos são legíveis e já têm clientes e mobiliário, mas a geometria, os materiais e as animações ainda são simples. A apresentação não deve sugerir transações que não tenham ocorrido na simulação.
5. **Interface geral:** barra superior e navegação lateral competem com o conteúdo; há muitos controles visualmente semelhantes, textos pequenos em áreas densas e grandes blocos de botões. Falta uma hierarquia mais clara entre resumo, ação principal e detalhes.
6. **Hardware e Sistema:** há dados e escolhas, mas falta explicar melhor consequências, compatibilidade, trade-offs e impacto real no produto.
7. **Painel/gestão:** há informação útil, mas a leitura executiva pode melhorar com indicadores priorizados, tendências, comparações e gráficos com escalas e valores explícitos.

### Direção visual

- **Produto:** realismo estilizado de catálogo industrial, com proporções coerentes, materiais PBR moderados e iluminação de estúdio.
- **Ambientes:** low-poly refinado, não low-poly genérico; silhuetas limpas, materiais consistentes, sinalização e pontos de interesse.
- **Interface:** painel executivo premium, com menos ruído, contraste controlado, tipografia escalonada e estados de interação claros.
- **Movimento:** animações curtas, funcionais e canceláveis; não usar movimento decorativo que atrase ações.
- **Android:** layouts responsivos para a resolução útil e escala de interface reais; não assumir que a captura desktop representa a experiência em todos os dispositivos.

---

## 2. Arquitetura que deve ser preservada

O projeto já tem separação útil entre simulação, apresentação e recursos. A implementação deve respeitar os seguintes contratos:

| Área | Arquivos-base | Responsabilidade |
|---|---|---|
| Estado e regras | `src/core/Company.gd`, `Product.gd`, `Components.gd`, `Economy.gd`, `Stores.gd`, `Marketing.gd` | Dados e regras determinísticas; sem dependência de nós visuais |
| Autoloads e persistência | `src/autoload/Game.gd`, `Saves.gd`, `Clock.gd` | Ciclo do jogo, sinais, relógio e saves versionados |
| Shell e navegação | `src/ui/GameScreen.gd`, `UI.gd`, `Palette.gd`, `Page.gd` | Navegação, componentes e identidade visual |
| Páginas | `src/ui/pages/*.gd` | Apresentar dados e encaminhar comandos às regras |
| Produto 3D | `src/gfx3d/DeviceModel.gd`, `DeviceExploded.gd`, `src/ui/DeviceViewer.gd` | Renderizar design e peças; nunca calcular economia |
| Ambientes 3D | `src/gfx3d/OfficeScene.gd`, `StoreScene.gd`, `OfficeWorker.gd` | Representação visual sincronizada com o estado do jogo |
| Dados e assets | `data/*.json`, `assets/models/**`, `AssetCatalog.gd`, Asset Forge | Catálogos validados e recursos com licença |
| Testes | `tests/run_tests.gd`, `UISmoke.tscn`, `bot_balance.gd`, `*Shots.tscn` | Regressão de regras, UI, balanceamento e capturas |

### Regras inegociáveis

- `src/core` não recebe dependência de `Node`, cena, viewport ou UI.
- A UI não replica fórmulas de custo, qualidade, vendas, autonomia ou temperatura. Ela consulta resultados de domínio.
- O modelo 3D lê o mesmo design salvo que alimenta a simulação; não inventa atributos.
- `StoreScene` e `OfficeScene` são apresentação. Não são fonte de receita, contratação ou produtividade.
- Não alterar `SAVE_VERSION` sem migração testada e documentada.
- Não remover fallback procedural enquanto o novo asset não estiver aprovado e disponível.
- Não trocar Godot, renderer ou arquitetura de navegação como atalho para polimento.

---

## 3. Plano de implementação por prioridade

## Lote 0 — baseline reproduzível e diagnóstico de dispositivo

**Objetivo:** ter uma referência comparável antes de alterar telas e recursos.

Tarefas:
- Registrar resolução, escala, orientação, perfil gráfico e aparelho de cada captura.
- Executar importação limpa com Godot 4.2.1, testes de simulação, UI smoke, Asset Forge e bot de balanceamento.
- Gerar capturas de Painel, Produtos em cada categoria, Visão Técnica, Hardware, Sistema, Escritório e Lojas.
- Medir abertura de páginas, tempo de frame p50/p95, memória, draw calls, nós ativos e temperatura após sessão de 15 minutos.
- Registrar os dados por perfil Eco/Balanceado/Alto; não misturar medições de aparelhos diferentes.

**Aceite:** baseline versionado; nenhuma falha nova; resultados identificados por aparelho, resolução e perfil.

## Lote 1 — sistema visual e HUD

**Arquivos principais:** `Palette.gd`, `UI.gd`, `GameScreen.gd`, `Page.gd` e páginas, em alterações pequenas.

Tarefas:
- Definir tokens de cor semânticos (fundo, superfície, superfície elevada, borda, texto primário/secundário, sucesso, alerta, erro, informação).
- Definir escala tipográfica com papéis claros: título da página, título de seção, corpo, legenda, valor financeiro e microtexto. Respeitar o piso de legibilidade e validar em telas Android reais.
- Padronizar altura, raio, padding, foco, disabled, pressed, hover e feedback tátil/sonoro de botões.
- Melhorar a barra superior: agrupar empresa, caixa, data e reputação; manter velocidade e notificações acessíveis sem esmagar o título da página.
- Tornar a navegação lateral adaptável: modo expandido em telas largas, recolhido em largura reduzida; preservar o estado salvo.
- Reduzir bordas e sombras concorrentes; usar cor de destaque apenas para ação primária e seleção ativa.
- Criar estados vazios, carregando, erro, confirmação e sucesso consistentes.
- Auditar clipping, scroll, teclado virtual, foco, safe areas e botões próximos às bordas.

**Não fazer:** substituir todos os widgets de uma vez; alterar a lógica de navegação junto com o tema; reduzir fonte apenas para caber na tela.

**Aceite:** todas as páginas sem corte ou sobreposição; ações principais identificáveis; alvos de toque confortáveis; UI smoke aprovado; capturas antes/depois na mesma resolução.

## Lote 2 — estúdio de criação e visualizador 3D

**Arquivos principais:** `ProductsPage.gd`, `DeviceViewer.gd`, `StudioBackdrop.gd`, `DeviceModel.gd`, `DeviceExploded.gd`, `MeshBuilder.gd`.

Tarefas:
- Reorganizar o fluxo como etapas claras: categoria/formato → arquitetura → componentes/especificações → aparência → revisão/custo → desenvolvimento.
- Manter um resumo persistente do produto: qualidade, custo estimado, preço justo, margem, alertas de compatibilidade e orçamento de especificações.
- Dar mais espaço útil ao produto sem esconder os controles; em telas menores, permitir alternar entre configuração e prévia.
- Implementar rotação por toque/arrasto com inércia curta, zoom limitado, reset de câmera e enquadramento automático.
- Criar rig de iluminação econômico: key, fill, rim e ambiente; controlar reflexos para GL Compatibility.
- Melhorar geometria e detalhes por categoria:
  - smartphone: vidro frontal/traseiro, moldura, botões, portas, módulos de câmera, lentes e sensores;
  - notebook: tampa, dobradiça, teclado individual ou malha otimizada, touchpad, portas, espessura e tela;
  - smartwatch: caixa, coroa, sensores, pulseira e encaixes;
  - console: corpo, ventilação, portas, botões e controles.
- Criar materiais reutilizáveis: alumínio anodizado, vidro, plástico fosco, metal escovado e borracha; controlar roughness/metallic sem exagerar.
- As escolhas de acabamento, cor, dimensões e peças devem atualizar o mesmo design persistido e o modelo em tempo real.
- Na visão explodida, manter eixo de alinhamento, distâncias consistentes, etiquetas legíveis e nomes derivados do catálogo de peças.
- Criar estados de fallback claros para GLB ausente ou asset inválido.

**Aceite:** o mesmo produto salvo gera a mesma aparência ao reabrir; a prévia reage a cada escolha relevante; nenhum asset inválido bloqueia a tela; comparação de capturas por categoria; testes de design e save aprovados.

## Lote 3 — hardware com consequências explicáveis

**Arquivos principais:** `Components.gd`, `Product.gd`, `Company.gd`, `Chips.gd`, `DeviceExploded.gd`, `ProductsPage.gd`; dados em `data/components.json`.

Tarefas:
- Mapear cada componente a atributos de domínio já existentes: custo, qualidade, capacidade, consumo, formato, nível e requisitos.
- Completar a exibição de autonomia, consumo, temperatura sustentada e peso usando fórmulas centralizadas e documentadas.
- Explicar incompatibilidades no catálogo: requisito ausente, formato incompatível, limite de capacidade ou pesquisa ainda bloqueada.
- Exibir contribuição marginal: o que muda ao trocar a peça, incluindo custo, qualidade e impacto operacional.
- Criar comparação lado a lado entre duas configurações; primeiro como comparação temporária, sem persistência.
- Só depois de validar a comparação temporária, propor linhas de produto salvas e migração de save separada.
- Não introduzir RAM, armazenamento ou conectividade como atributos isolados se não tiverem regras, custo, compatibilidade e testes coerentes.
- Evitar dupla contagem entre chip e componente; documentar quem é a fonte de cada atributo.

**Aceite:** estatísticas reproduzíveis; tooltip/explicação da origem dos impactos; incompatibilidades compreensíveis; testes unitários e bot de balanceamento aprovados se houver mudança em regras.

## Lote 4 — software e identidade de produto

**Arquivos principais:** `SystemPage.gd`, `OSPreview.gd`, `Company.gd`, `Updates.gd`, `data/os_features.json` (confirmar nomes exatos no branch antes de editar).

Tarefas:
- Separar recursos de sistema em categorias compreensíveis: experiência, desempenho, segurança, ecossistema e serviços.
- Mostrar custo de desenvolvimento/manutenção, requisitos e efeito esperado antes de ativar recursos.
- Dar à prévia de sistema uma apresentação mais próxima de um produto real: tela inicial, ícones, widgets e identidade visual consistentes.
- Vincular cada recurso a um efeito já representado na simulação; remover ou rotular claramente opções puramente cosméticas.
- Apresentar compatibilidade entre sistema, hardware e categoria do aparelho.

**Aceite:** toda opção explica requisito, custo e efeito; preview reflete o estado salvo; não há bônus sem regra correspondente.

## Lote 5 — lojas, escritório e atividade visual

**Arquivos principais:** `StoresPage.gd`, `StoreScene.gd`, `OfficeScene.gd`, `OfficeWorker.gd`, `Stores.gd`.

Tarefas:
- Melhorar lojas por níveis de detalhe: fachada, letreiro, vitrine, prateleiras, balcão, iluminação e materiais.
- Variar composição visual por tamanho, país/mercado e nível da loja sem criar uma cena independente para cada combinação.
- Melhorar rotas e estados dos clientes: entrar, circular, observar, consultar produto, ir ao caixa e sair; evitar atravessar mobiliário e aglomeração.
- Fazer personagens usarem produtos disponíveis e refletirem apenas eventos verdadeiros.
- Definir contrato de eventos de apresentação originados no núcleo de lojas (por exemplo: venda confirmada, reposição, falta de estoque), com payload mínimo e estável. A cena apenas consome e anima esses eventos.
- Se o núcleo não emitir um evento, não mostrar pop-up de preço, venda ou receita. Usar visita/inspeção sem afirmação financeira.
- Atualizar cena por diff de estado, evitando reconstrução completa em mudanças pequenas.
- No escritório, preservar seleção de funcionário, rotas de entrada/saída, pausas e conversas; refinar materiais e animações sem aumentar excessivamente a população visível.

**Aceite:** contagem e receita da UI batem com o núcleo; nenhum cliente atravessa obstáculos em rotas de teste; performance medida com densidade mínima e máxima; saves e UI smoke aprovados.

## Lote 6 — marketing, lançamento e apresentação comercial

**Arquivos principais:** `MarketingPage.gd`, `PresentationWizard.gd`, `Presentations.gd`, `Reviews.gd`, `Feedback.gd`, `Market.gd`.

Tarefas:
- Criar uma apresentação de lançamento com identidade da marca, close do produto, rotação, detalhes de material e destaques de especificações.
- Usar avaliações, reputação, buzz, vendas e demanda reais; exibir período e unidade de cada métrica.
- Separar ações de campanha por canal, público, região, custo, alcance, duração e objetivo.
- Mostrar projeção como estimativa, distinguindo-a de resultado confirmado.
- Criar gráficos de vendas, receita, margem, satisfação e participação de mercado com escalas, datas e valores legíveis.
- Permitir pular a apresentação e reduzir animações; nenhuma transição deve bloquear o jogador por tempo excessivo.

**Aceite:** toda métrica tem fonte e período; projeção não é confundida com resultado; campanha altera as variáveis previstas; apresentação pode ser ignorada; testes de Marketing e UI aprovados.

## Lote 7 — painel executivo, finanças e gestão

**Arquivos principais:** `DashboardPage.gd`, `FinancePage.gd`, `MarketPage.gd`, `StocksPage.gd`, `OperationsPage.gd`, `Chart.gd`.

Tarefas:
- Organizar o painel em: saúde financeira, desempenho dos produtos, operação, mercado e alertas acionáveis.
- Dar prioridade a caixa, fluxo mensal, receita, custos, lucro/prejuízo, reputação e risco de falência.
- Diferenciar saldo atual, fluxo do período, acumulado e previsão.
- Adicionar comparação entre períodos e produtos sem ocultar valores absolutos.
- Transformar alertas em ações navegáveis para a tela responsável.
- Padronizar gráficos com eixos, unidade, período, legenda, tooltip e estado sem dados.

**Aceite:** nenhum indicador ambíguo; valores batem com os dados de domínio; alertas levam à ação correta; testes de economia e UI aprovados.

## Lote 8 — desempenho, qualidade e release Android

Tarefas:
- Medir profiler nas páginas Produtos, Visão Técnica, Escritório e Lojas, nos três perfis gráficos.
- Registrar frame time p50/p95, draw calls, memória, nós ativos e temperatura.
- Investigar e corrigir gargalos identificados; não reduzir qualidade sem medição.
- Reutilizar materiais e meshes; aplicar instancing a objetos estáticos repetidos quando apropriado.
- Limitar partículas, transparências, luzes dinâmicas e sombras por perfil.
- Testar ciclo de segundo plano/retomada, perda de foco, rotação suportada, save/load e sessão prolongada.
- Instalar APK por cima da versão anterior compatível e testar save antigo e save novo.
- Guardar capturas e relatório de teste por versão.

**Aceite:** sem erros de importação/parse; testes de domínio, UI, EAF e balanceamento aprovados; sem regressão de save; sem travamentos; métricas documentadas em Android físico. Meta orientativa: 30 FPS sustentados no perfil Eco em aparelho modesto e 60 FPS em intermediário quando o hardware permitir; não usar FPS médio isoladamente.

---

## 4. Estratégia de assets 3D e produção visual

1. Usar Blender para modelagem, UV, normais, materiais e animações; exportar GLB com escala e orientação padronizadas.
2. Validar cada asset pelo Asset Forge: autor, origem, licença comercial, redistribuição, data, hash e aprovação.
3. Priorizar assets de maior impacto percebido: smartphone premium, notebook, módulos internos, balcão/prateleira e mobiliário.
4. Manter kit modular e materiais compartilhados; evitar um GLB único para cada combinação de cor/especificação.
5. Manter modelos procedurais como fallback e como referência de comparação.
6. Não importar assets de origem/licença desconhecida, nem usar material com restrição incompatível com distribuição comercial.
7. Não prometer PBR avançado ou shaders caros sem validar no renderer GL Compatibility e em Android.

## 5. Testes obrigatórios por lote

- **Domínio:** `tests/run_tests.gd`; `tests/bot_balance.gd` quando regras econômicas mudarem.
- **Interface:** `tests/UISmoke.tscn`; ampliar cobertura para páginas e ações não cobertas pelo smoke atual.
- **Capturas:** `PageShots`, `DeviceShots`, `OfficeShots`, `StoreShots`, `Screenshots`; usar mesma resolução e perfil para comparação.
- **Assets:** `tools/empire_asset_forge/tests/test_eaf.py`, validação e export do catálogo.
- **Android:** export CI, instalação física, save novo, save legado, segundo plano/retomada e sessão prolongada.

O smoke test atual não visita necessariamente todas as páginas nem valida todos os estados vazios, modais e tamanhos de viewport. Ampliar a cobertura gradualmente, sem tornar o teste frágil por dependência de tempo ou animação.

## 6. Ordem de execução recomendada

1. Lote 0: baseline.
2. Lote 1: sistema visual e HUD, sem mexer nas regras.
3. Lote 2: estúdio e modelos 3D, mantendo o modelo procedural.
4. Lote 3: estatísticas e compatibilidade de hardware, primeiro sem alterar balanceamento.
5. Lote 4: software e identidade.
6. Lote 5: lojas/escritório e contrato de eventos reais.
7. Lote 6 e 7: marketing e painel executivo.
8. Lote 8: otimização e validação final contínua.

Lotes 3, 5, 6 e 7 só podem alterar regras de domínio com testes correspondentes e evidência de que os números exibidos continuam coerentes.

## 7. Protocolo para Claude — como executar sem quebrar o projeto

Para cada lote:

1. Ler os arquivos relacionados e os testes antes de editar.
2. Informar quais arquivos pretende alterar e por quê.
3. Fazer um conjunto pequeno e coeso de alterações; não misturar redesign, refatoração e rebalanceamento.
4. Preservar APIs e formatos de save existentes; se inevitável, criar migração explícita e testes de ida/volta.
5. Rodar importação limpa, testes específicos, suíte completa e bot de balanceamento quando aplicável.
6. Gerar capturas de antes/depois das mesmas telas e resolução.
7. Revisar warnings, erros de console, sinais, nós duplicados e recursos ausentes.
8. Entregar resumo com arquivos, comportamento alterado, testes, capturas e limitações.
9. Se qualquer teste falhar, parar, corrigir e repetir; não empilhar novos recursos sobre falha aberta.
10. Não declarar conclusão se só houve análise estática ou exportação CI sem teste visual/físico.

### Modelo de relatório de cada lote

- Objetivo e escopo:
- Arquivos alterados:
- Comportamentos novos/corrigidos:
- Regras de domínio alteradas (sim/não; quais):
- SAVE_VERSION alterada (sim/não; migração):
- Testes executados e resultados:
- Capturas antes/depois:
- Métricas Android:
- Limitações conhecidas:
- Commit/branch:

---

## 8. Definição de pronto do projeto

O Device Empire só pode ser considerado visual e funcionalmente polido quando:

- A interface mantém hierarquia e legibilidade em todas as páginas e resoluções suportadas.
- O estúdio apresenta produtos convincentes e fiéis aos dados salvos.
- Hardware e software têm consequências claras, coerentes e testadas.
- Clientes, lojas e escritório representam o estado real da simulação.
- Marketing, lançamentos e dashboards mostram métricas reais e explicáveis.
- Saves antigos continuam carregando ou têm migração coberta por testes.
- CI passa, capturas foram revisadas e o APK foi validado em Android físico.
- Performance e temperatura foram medidas, não presumidas.

**Princípio final:** qualidade visual, profundidade de simulação, integridade dos dados e desempenho são critérios simultâneos. Nenhum deles substitui os outros.
