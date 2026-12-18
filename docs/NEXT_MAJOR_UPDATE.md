# Próxima grande atualização — Next-Generation Tech Ecosystem

## Objetivo

Evoluir o Device Empire de um tycoon de fabricação/vendas para um simulador integrado de uma empresa de tecnologia. As referências são usadas como inspiração sistêmica, nunca como cópia de interface, texto, arte ou conteúdo proprietário:

- Console Tycoon: criação e evolução histórica de dispositivos, P&D, contratos, marketing, equipe e canais próprios.
- Silicon Empire: projeto técnico de silício, desempenho condicionado pelo uso real, ecossistema de software e concorrentes estratégicos.
- Devices Tycoon: editores de dispositivos e sistemas operacionais com personalização profunda.
- Vídeos e playlist fornecidos pelo jogador: material de referência visual e de fluxo de jogo a ser revisitado durante a implementação.

## Regras inegociáveis

1. Não reimplementar sistemas que já existem: chips, componentes, térmica, SO, laboratório, contratos, marketing, fábricas, lojas, estoque, rivais e finanças são a base.
2. Cada nova mecânica deve afetar a simulação. Um número mostrado na interface precisa ter efeito verificável em custo, desempenho, qualidade, procura, produção ou risco.
3. Simulação permanece em `src/core`, sem dependência de nós/UI/autoload.
4. Conteúdo balanceável permanece em `data/*.json`.
5. Toda mudança persistente exige migração explícita e teste de round-trip/compatibilidade.
6. O jogo continua offline-first e Android-first. Telas devem ser utilizáveis em toque, sem depender de hover ou arrastar controles pequenos.
7. Não aumentar complexidade de navegação sem uma hierarquia clara: visão geral → editor → validação → lançamento → acompanhamento.
8. Nenhuma mecânica nova pode tornar a progressão anterior obsoleta ou exigir reiniciar campanhas existentes.

## Diagnóstico da base atual

Já existem:
- Estúdio de produto em cinco etapas com preview 3D.
- Componentes selecionáveis e compatibilidade condicionada a pesquisa/chip/formato.
- Modelagem de CPU com nó, núcleos, clock, cache, NPU, GPU, memória, ISP, RT, rendimento de wafer, custo, TDP, desempenho e falhas.
- SO próprio com versões, foco, recursos e personalização visual.
- Ensaios de laboratório, falhas, correções e beta.
- Atualizações OTA de produto com correções, melhorias de desempenho, grandes versões e otimização de chip.
- Fábrica própria, automação, terceirização, estoque e cadeia de lojas.
- Mercado com rivais, demanda, reviews, reputação, marketing e projeções financeiras.

Lacunas prioritárias:
- O OTA de produtos é hoje uma ação pontual com cooldown; falta ciclo de versões, roadmap, compatibilidade, manutenção contínua e regressões.
- Projetos de hardware não possuem um comparador persistente de configurações nem linhas de produto reutilizáveis.
- O modelo de chip calcula atributos técnicos, mas o vínculo entre workload real, software, refrigeração e experiência do consumidor ainda pode ser mais profundo.
- O SO tem versão e recursos, mas falta ecossistema de aplicativos/serviços com adoção, compatibilidade e monetização.
- A cadeia industrial precisa evoluir para dependências de componentes, fornecedores, risco de escassez e planejamento de capacidade sem duplicar o estoque já existente.
- Os relatórios precisam explicar causas e consequências, não apenas mostrar números.

## Escopo por etapas

### NG-0 — Base de qualidade e atualização (primeiro)
- Auditar o fluxo de atualização do jogo: versão semântica, version code monotônico, manifesto, hash, assinatura, compatibilidade de pacote/assinatura Android e notas de versão.
- Separar claramente: atualização do APK, migração do save e OTA dos produtos dentro da simulação.
- Criar validações automáticas para inconsistência entre `project.godot`, `export_presets.cfg`, manifesto e Release.
- Publicação estável só a partir de `main`; PRs e branches de feature apenas geram artefatos de teste.
- Não apresentar “atualização disponível” se o APK não for instalável sobre a versão atual.
- Criar política de rollback/backup e teste de saves antes de liberar atualização.

### NG-1 — Product Studio 2.0
- Comparador A/B de duas configurações de um mesmo produto.
- Salvar, duplicar, renomear e reabrir projetos-base/linhas de produto.
- Mostrar custo estimado, margem, desempenho, consumo, térmica, autonomia, peso, compatibilidade e risco de fabricação.
- Mostrar por que uma peça é incompatível e qual pesquisa ou requisito a desbloqueia.
- Validação pré-lançamento com alertas de custo, gargalo térmico, incompatibilidade e promessa excessiva.
- O comparador usa o mesmo modelo `Components.analysis` / `Chips.stats`; não cria fórmulas paralelas.

### NG-2 — Hardware e workloads reais
- Expandir perfis de uso por categoria: jogos, produtividade, câmera, IA, mídia e tarefas de sistema.
- Traduzir CPU/GPU/memória/TDP/temperatura em desempenho sustentado por workload.
- Refrigeração, consumo e throttling precisam afetar a experiência e as avaliações.
- Definir benchmarks reproduzíveis, com versão do benchmark e condições térmicas.
- Distinguir pico, desempenho sustentado, eficiência e estabilidade.
- Novas peças só entram quando tiverem impacto e compatibilidade claros.

### NG-3 — Software e ecossistema
- Roadmap de versões do SO com prioridades e custos.
- Compatibilidade de apps/serviços com versões e capacidades do SO.
- Adoção do ecossistema influenciada por base instalada, qualidade, ferramentas, preço e suporte.
- Serviços próprios podem gerar receita recorrente, mas exigem manutenção, infraestrutura simulada e suporte.
- Atualizações OTA podem melhorar, corrigir ou introduzir regressões; beta e rollout gradual reduzem risco.
- Não transformar o sistema em cliques repetitivos: presets e automação são obrigatórios.

### NG-4 — Indústria e suprimentos
- Componentes críticos como recursos de produção, não apenas multiplicadores abstratos.
- Fornecedores com preço, qualidade, prazo, capacidade, confiabilidade e risco geográfico.
- Contratos de fornecimento e compras spot, com estoques mínimos e substitutos homologados.
- Escassez afeta prazo, custo e produção; decisões de design podem reduzir dependência.
- Planejamento de capacidade conecta fábricas, automação, pedidos e lojas existentes.
- Offline-first: eventos e comportamento são determinísticos por seed.

### NG-5 — Concorrência, relatórios e refinamento
- Concorrentes com especializações, portfólio, capacidade, P&D e estratégia coerentes.
- Relatórios explicam variação de vendas, margem, avaliações, share e custo por causa.
- Revisão de UX: navegação, filtros, comparações, acessibilidade de toque e feedback contextual.
- Otimização de simulação diária, memória e renderização no Android.
- Teste de campanhas longas e saves antigos antes da publicação.

## Ordem de implementação

1. NG-0: confiabilidade do pipeline de atualização e política de release.
2. NG-1: Product Studio 2.0 e linhas de produto (alto valor de uso, risco sistêmico controlado).
3. NG-2: workloads e benchmarks conectando hardware ao consumidor.
4. NG-3: ecossistema de software.
5. NG-4: fornecedores e suprimentos.
6. NG-5: concorrência, relatórios e polimento final.

A ordem pode ser ajustada por dependências encontradas nos testes, mas não se deve começar uma camada nova antes de fechar a integridade da anterior.

## Critérios de aceite globais

- Todos os testes headless e UI smoke passam.
- Bot de balanceamento roda em múltiplas seeds e horizonte de vários anos sem economia quebrada.
- Saves das versões anteriores carregam; round-trip preserva os novos campos.
- Teste de determinismo confirma resultados idênticos com a mesma seed.
- Testes específicos verificam pelo menos um efeito econômico e um efeito de gameplay por nova mecânica.
- APK Android exporta; instalação/atualização é testada em dispositivo real antes da Release estável.
- Não há regressão de FPS/memória que inviabilize aparelhos Android de entrada.
- Capturas de tela são exigidas por etapa de UI concluída, não a cada commit de código.

## Referências externas

- Console Tycoon — https://play.google.com/store/apps/details?id=com.roasterygames.consoletycoon
- Silicon Empire: Chip Tycoon — https://play.google.com/store/apps/details?id=com.ringare.siliconempire
- Devices Tycoon — https://youtu.be/k0nny0tyZ_U
- Playlist de referência — https://youtube.com/playlist?list=PLLRbhMO86fzvBJ-Ri5Goef7Ew3GSFlaWu
