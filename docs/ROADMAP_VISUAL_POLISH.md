# Roadmap de polimento visual e funcional — Device Empire / EmpireCraft Tycoon

**Base auditada:** `main`, v0.21.0  
**Engine:** Godot 4.2.1, GDScript, GL Compatibility  
**Objetivo:** elevar apresentação, clareza e profundidade sem reescrever o núcleo nem quebrar saves, balanceamento ou builds Android.

Este plano é incremental. Cada fase deve produzir uma mudança pequena, verificável e reversível. Não avançar para uma fase seguinte com erros de importação, testes ou regressões visuais abertas.

## Direção de arte

- **Produtos:** realismo estilizado, com silhuetas precisas, materiais PBR moderados e apresentação de estúdio premium.
- **Ambientes:** estilizados, limpos e legíveis; escritórios, lojas, laboratório e fábrica devem compartilhar a mesma linguagem de iluminação e materiais.
- **Interface:** painel executivo contemporâneo, hierarquia tipográfica clara, cartões consistentes, estados vazios e feedback de toque evidente.
- **Prioridade de plataforma:** Android. O visual precisa escalar com perfis Eco / Balanceado / Alto, sem depender de efeitos caros.

## Fase 0 — estabilização e baseline (obrigatória)

1. Registrar o SHA da versão-base e manter o trabalho numa branch isolada.
2. Importar o projeto com a versão exata do Godot usada pelo CI (4.2.1).
3. Rodar duas passagens headless: import/cache e validação limpa.
4. Rodar testes da simulação, smoke test da UI, testes Python do EAF e validação do catálogo.
5. Gerar capturas de referência de Dashboard, Escritório, Loja, Estúdio, Visualizador e Visão Técnica.
6. Registrar FPS/frame time, memória, tempo de abertura e temperatura em pelo menos um Android modesto e um intermediário.

**Aceite:** zero erro de parse/import; todos os testes existentes aprovados; capturas-base guardadas; métricas identificadas por aparelho e perfil.

## Fase 1 — apresentação e consistência da interface

- Auditar Dashboard, navegação, cartões, gráficos, botões, modais, mensagens e estados vazios.
- Unificar espaçamentos, raios, bordas, sombras, tipografia, cores semânticas e estados pressionado/desabilitado.
- Melhorar a hierarquia: título, resumo, indicador principal, ação primária e detalhes secundários.
- Reduzir ruído visual e textos redundantes; manter áreas de toque confortáveis.
- Verificar recorte, rolagem, teclado, orientação e telas estreitas.

**Aceite:** nenhuma sobreposição ou corte nas capturas de todas as páginas; navegação e ações primárias funcionam com toque; UI smoke aprovado.

## Fase 2 — produtos e estúdio de criação

- Consolidar uma iluminação de estúdio com fundo, chão, luz principal, preenchimento e recorte; evitar reflexos excessivos no GL Compatibility.
- Melhorar o visualizador: rotação suave, zoom limitado, enquadramento automático e transições sem saltos.
- Fazer materiais, cores, acabamento, câmeras, tela, moldura e espessura responderem ao mesmo design salvo.
- Aplicar o mesmo padrão visual a smartphone, notebook, relógio e console.
- Preservar fallback procedural quando um GLB não estiver disponível.
- A visão explodida deve manter alinhamento, espaçamento, etiquetas legíveis e correspondência com as peças realmente escolhidas.

**Aceite:** produto exibido corresponde ao design salvo; nenhum modelo ausente bloqueia a tela; capturas comparáveis por categoria; testes de design e save aprovados.

## Fase 3 — escritório, lojas e vida visual

- Refinar composição, mobiliário, vitrines, letreiros, prateleiras, balcão, plantas, iluminação e câmera.
- Melhorar animação de funcionários e clientes: entrada, navegação, inspeção, caixa e saída, com rotas sem atravessar móveis.
- Garantir que a densidade de personagens respeite o tamanho da loja e o perfil gráfico.
- Evitar reconstruir toda a cena quando apenas dados leves mudarem; manter meshes e materiais compartilhados quando possível.
- **Regra de integridade:** personagens e pop-ups são apresentação. Não devem inventar faturamento. A venda visual só deve ser exibida quando vinculada a um evento/resultado real do núcleo `Stores`; até essa integração, usar linguagem de demonstração/visita, não confirmação financeira.
- Na aba “Minhas lojas”, exibir o resumo das lojas sem misturar o formulário de abertura; tocar num país deve abrir a gestão correspondente.

**Aceite:** rotas sem colisões óbvias; lojas de todos os tamanhos renderizam os espaços corretos; nenhum valor visual contradiz a simulação; aba de gestão clara; teste de lojas e save aprovado.

## Fase 4 — hardware, software e profundidade de gestão

- Completar estatísticas derivadas de hardware: autonomia, consumo, temperatura sustentada, peso e custo por configuração.
- Mostrar claramente requisitos e incompatibilidades no catálogo de peças.
- Criar comparação lado a lado de duas configurações e linhas de produto salvas, com migração explícita do save.
- Expandir peças 3D modulares gradualmente (bateria, placa, câmera, display), mantendo fallback.
- Conectar recursos do sistema operacional e chips a efeitos já representados na simulação; não adicionar atributos decorativos sem consequência.
- Antes de mexer no balanceamento, atualizar testes e rodar o bot de economia em múltiplas seeds.

**Aceite:** números explicáveis e consistentes com as peças selecionadas; incompatibilidades justificadas; save antigo abre; bot de balanceamento dentro das faixas documentadas.

## Fase 5 — marketing e apresentação de produtos

- Evoluir o lançamento para uma apresentação premium: entrada de câmera, rotação do aparelho, close de materiais, destaques de especificações e preço.
- Mostrar avaliações, reação do mercado, reputação e buzz com dados reais do jogo.
- Diferenciar anúncio, apresentação ao vivo, campanha e venda; cada ação deve ter custo, alcance, duração e resultado claros.
- Melhorar gráficos animados sem esconder valores exatos ou escalas.
- Evitar animações longas que bloqueiem a interação; permitir pular/reduzir efeitos.

**Aceite:** cada número exibido vem do estado real; campanha altera as métricas esperadas; apresentação pode ser pulada; UI responsiva.

## Fase 6 — otimização e qualidade Android

- Usar o Profiler e Monitors do Godot para identificar scripts, física, renderização, memória e draw calls.
- Medir as cenas mais caras (Estúdio, Escritório, Loja, Visão Técnica) em perfis Eco / Balanceado / Alto.
- Reduzir nós temporários, materiais duplicados, transparências, luzes e sombras quando a medição justificar.
- Preferir meshes combinadas/instancing para objetos estáticos repetidos; não otimizar às cegas.
- Validar aquecimento, consumo de bateria, retomada após segundo plano e carregamento de saves.

**Metas de referência, não garantias:** 30 FPS sustentados no perfil Eco em aparelho modesto; 60 FPS em intermediário quando o hardware permitir. Registrar frame time p95 e aparelho; não aprovar com base apenas no FPS médio.

**Aceite:** sem regressão funcional; memória e frame time registrados; sem travamentos ou erros de renderização em Android real.

## Fase 7 — validação e entrega

Em cada lote:
1. Diff pequeno e revisão dos arquivos tocados.
2. Importação Godot 4.2.1 limpa.
3. Testes da simulação e UI.
4. Testes EAF + validação/export do catálogo.
5. Capturas antes/depois nas mesmas cenas e resolução.
6. APK CI instalado por cima da versão anterior quando compatível; testar também save antigo.
7. Registrar limitações conhecidas e evidências.

**Não fazer:** trocar engine sem necessidade, reescrever UI inteira, remover fallbacks, alterar SAVE_VERSION sem migração, misturar refatoração ampla com polimento visual ou declarar sucesso sem testes/capturas.

## Ferramentas Godot a usar

- **Editor / Import Dock:** validar importação de cenas, GLB, materiais e recursos.
- **Remote Scene Tree:** inspecionar nós criados em runtime e identificar duplicações.
- **Debugger:** corrigir erros, warnings relevantes e sinais desconectados.
- **Profiler / Monitors:** medir tempo de script, renderização, memória, draw calls e nós.
- **Viewport / capturas:** comparar enquadramento, escala, iluminação e legibilidade.
- **Headless CLI:** repetir importação e testes sem depender de interação manual.
- **Android export + aparelho físico:** confirmar comportamento real, temperatura e performance.

## Ordem de execução recomendada

**Primeiro:** Fase 0 + correções pequenas de navegação e consistência.  
**Depois:** Fases 1–3 para elevar a apresentação existente.  
**Em paralelo, com contratos claros:** Fase 4, sem alterar economia sem testes.  
**Por último:** Fases 5–7, fechando com validação Android e capturas.

A branch de polimento deve continuar separada de `main` até CI, revisão visual e teste em aparelho aprovados.
