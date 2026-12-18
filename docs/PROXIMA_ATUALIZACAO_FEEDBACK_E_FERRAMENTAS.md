# Próxima atualização — Feedback inteligente e ferramentas de gestão

## Objetivo

Transformar o EmpireCraft Tycoon de um conjunto de telas de gestão em um simulador que explica suas próprias consequências. O jogador deve conseguir responder: o que mudou, por que mudou, qual sistema causou a mudança e qual decisão pode melhorar o resultado.

Esta atualização deve avançar em fatias verticais e paralelas, sem substituir sistemas já existentes.

## Implementado nesta primeira fatia

- Economy.insights(company) centraliza diagnósticos derivados de dados reais da simulação.
- A visão geral apresenta um painel de diagnóstico quando existem alertas relevantes.
- Cada diagnóstico contém identificador estável, severidade, título, evidência numérica e ação sugerida.
- Diagnósticos iniciais: reserva de caixa curta, operação diária no prejuízo, margem unitária apertada e demanda não atendida.
- O diagnóstico é somente leitura: não altera caixa, data, produtos ou qualquer estado da simulação.
- Testes cobrem detecção de caixa curto, ausência de alertas artificiais em uma empresa saudável e ausência de efeitos colaterais.

## Feedback 2.0 — especificação

### 1. Feedback imediato de ação

Toda ação relevante deve devolver e exibir:
- resultado: concluída, bloqueada ou parcialmente concluída;
- custo total e impacto financeiro;
- requisito que faltou, quando bloqueada;
- consequência mensurável esperada;
- local da interface onde o jogador pode resolver o problema.

Exemplo: em vez de apenas “dinheiro insuficiente”, mostrar “faltam R$ 42.000 para concluir a melhoria; o caixa disponível é R$ 108.000 e o investimento custa R$ 150.000”.

### 2. Relatório mensal causal

No fechamento do mês, gerar um relatório com:
- variação de receita, lucro operacional, lucro líquido e fluxo de caixa;
- contribuição por produto, loja, software, marketing, folha e estrutura;
- maiores altas e quedas, em valor e percentual;
- explicação baseada em eventos registrados, sem atribuir causalidade sem evidência;
- recomendações priorizadas por impacto estimado, custo e risco.

Não confundir lucro contábil com fluxo de caixa. Investimentos, empréstimos e aportes continuam separados da DRE.

### 3. Alertas antecipados

- risco de insolvência e dias de caixa;
- queda persistente de margem ou vendas;
- estoque insuficiente e capacidade ociosa;
- fadiga elevada, vagas críticas e departamentos sem liderança;
- app com baixa retenção ou custo de manutenção maior que receita;
- loja com custo fixo superior à contribuição operacional;
- rival que aumenta P&D, capacidade ou pressão de preço.

Alertas devem ter cooldown e agrupamento para evitar spam. O jogador pode marcar como visto, silenciar por categoria ou abrir diretamente a tela relacionada.

### 4. Qualidade e transparência

- Exibir a origem dos números e a janela de cálculo.
- Separar fato observado, estimativa e recomendação.
- Nunca apresentar previsão como certeza.
- Não recomendar expansão quando caixa, estoque ou capacidade forem gargalos.
- Permitir abrir o produto, loja, funcionário ou rival que originou o alerta.
- Manter o painel útil em telas pequenas e com toque.

## Ferramentas de gestão que devem entrar no jogo

| Ferramenta | Função | Efeito real no gameplay |
|---|---|---|
| Centro de inteligência empresarial | Consolida alertas, notícias, KPIs e causas | Prioriza decisões e reduz perda de informação |
| Planejador financeiro | Projeta caixa, folha, dívidas, CAPEX e cenários | Permite simular expansão e evitar insolvência |
| Laboratório de benchmarks | Executa workloads por perfil: jogos, câmera, IA, produtividade e bateria | Mede desempenho sustentado, eficiência, temperatura e estabilidade |
| Portal de desenvolvedores | SDKs, documentação, contratos e compatibilidade de apps | Atrai terceiros, cria receita e aumenta dependência do ecossistema |
| Analytics de lojas | Fluxo, conversão, ticket médio, ruptura, devoluções e satisfação | Direciona layout, equipe, estoque e marketing |
| Inteligência competitiva | Compara preços, produtos, P&D, capacidade e campanhas | Permite reagir com estratégia, não apenas com preço |
| Planejador de pessoas | Mapeia competências, carga, fadiga, liderança e treinamento | Melhora produtividade e reduz gargalos entre departamentos |
| Sala de estratégia da holding | Consolida subsidiárias, caixa, dívidas e transações internas | Controla aquisições, orçamento e autonomia empresarial |

## Próxima atualização — ordem de integração

As frentes devem evoluir em paralelo quando não houver dependência direta. A sequência abaixo indica os marcos de integração e teste, não uma fila rígida de desenvolvimento.

### A. Feedback e finanças
1. Comparação mensal com período anterior.
2. Relatório de contribuição por produto, loja e software.
3. Projeção de caixa em cenários conservador/base/agressivo.
4. Alertas com evidência, cooldown, leitura e navegação contextual.

### B. Software Studio e ecossistema
1. Versões individuais por aplicativo e histórico de atualizações.
2. SDKs e contratos com desenvolvedores terceiros.
3. Compatibilidade por versão do sistema operacional e capacidade do aparelho.
4. Beta, rollout gradual, falhas, regressões e rollback.
5. Assinaturas, retenção, cancelamentos e custo de infraestrutura.

### C. Escritórios e funcionários
1. Especializações por função.
2. Treinamento com custo, tempo e evolução de habilidade.
3. Colaboração entre departamentos com dependências explícitas.
4. Salas e equipamentos que alteram capacidade, qualidade ou velocidade.
5. Indicadores de carga, fadiga, satisfação e rotatividade.

### D. Lojas e pós-venda
1. Zonas físicas e expositores configuráveis.
2. Papéis de funcionários: vendas, caixa, estoque, suporte e gerência.
3. Fluxo de clientes e conversão por zona.
4. Devoluções, garantia, assistência e satisfação pós-venda.
5. Relatório de rentabilidade por unidade e cidade.

### E. Concorrência
1. Capacidade fabril e disponibilidade financeira dos rivais.
2. Orçamento de P&D por categoria.
3. Tendências e patentes com pesquisa/licenciamento.
4. Campanhas com alcance, custo, conversão e duração.
5. Relatório explicando mudanças de participação e pressão competitiva.

### F. Holding e subsidiárias
1. Entidades com caixa, ativos, passivos e orçamento separados.
2. Aportes, empréstimos, dividendos e transações intercompany.
3. DRE individual e consolidada.
4. Eliminação de receitas/despesas internas na consolidação.
5. Aquisição, fusão e participação societária.

## Ferramentas recomendadas para desenvolver o projeto

### Obrigatórias / alto retorno

- Godot Editor + execução headless: importação limpa, validação de scripts e execução de tests/run_tests.gd em cada PR.
- GitHub Actions: manter pipeline de testes, UI smoke, migração, determinismo, exportação Android QA e manifesto/hash do APK.
- GDScript Toolkit (gdformat e gdlint): padronização e análise estática de GDScript; adotar regras gradualmente para não gerar ruído em arquivos legados.
- Godot Profiler e Monitor: medir tempo de scripts, física, renderização, memória e draw calls nas cenas pesadas.
- Android Studio Profiler + Perfetto: medir CPU, memória, threads, GPU quando disponível, aquecimento e travamentos em aparelho real.
- ADB: automatizar instalação, atualização, coleta de logs, dumpsys meminfo e reprodução de cenários de desempenho.
- Blender + exportação glTF 2.0: pipeline de modelos 3D com escala, pivôs, materiais e LOD padronizados.

### Para fases posteriores

- Godot GUT ou GdUnit4: considerar quando o conjunto de testes precisar de fixtures, mocks e relatórios mais avançados. Não substituir imediatamente o harness próprio que já funciona.
- RenderDoc / Android GPU Inspector: investigar gargalos gráficos em dispositivos e drivers compatíveis; usar apenas quando o profiler indicar necessidade.
- KTX-Software / Basis Universal: avaliar compressão de texturas e formatos de distribuição compatíveis com a matriz Android do projeto.
- GitHub Dependabot e CodeQL: acompanhar dependências e riscos no código/ações; revisar alertas antes de atualizar versões.
- Krita e Inkscape: produção de UI, ícones, texturas 2D e materiais de apresentação, com arquivos-fonte preservados.

### Política de telemetria

O jogo é offline-first. A telemetria de desenvolvimento deve ser local e opt-in: logs de desempenho, seed, versão, dispositivo e cenário de teste. Não adicionar analytics remoto obrigatório nem coletar dados pessoais. Relatórios exportados pelo jogador devem ser explícitos e removíveis.

## Critérios de aceite

- Cada nova ferramenta tem regra de simulação e impacto econômico verificável.
- O feedback identifica dado, causa provável, grau de certeza e ação possível.
- Testes cobrem cenários positivos, negativos, limites, seeds e saves antigos.
- Nenhuma recomendação usa dados inexistentes ou confunde estimativa com fato.
- Nenhuma tela nova duplica uma página ou sistema existente.
- Android QA inclui teste em dispositivo real e evidência de CPU/RAM/FPS/temperatura.
- O APK de branch continua sendo QA; Release depende de assinatura persistente, validação e autorização explícita.

## Estado e proteção do repositório

- Desenvolvimento direcionado à branch feat/next-gen-tech-ecosystem.
- Não fazer merge em main, não publicar Release e não substituir artefato estável sem autorização.
- Não elevar a versão do save enquanto esta fatia não exigir novos dados persistentes.
