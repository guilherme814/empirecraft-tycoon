# EmpireCraft Tycoon — expansão integrada em frentes paralelas

## Direção

Evoluir o jogo como um simulador integrado de uma empresa de tecnologia. As frentes abaixo avançam em paralelo sobre contratos de dados e APIs internas compartilhados. A integração ocorre continuamente em incrementos pequenos; não se espera concluir uma área inteira para começar outra.

## Frentes de trabalho

### 1. Product Studio e portfólio
- Editor de hardware com projetos persistentes, duplicação, histórico e linhas de produtos.
- Criar uma nova geração a partir de um aparelho já lançado, preservando chassi, dimensões, posições, materiais, câmeras e identidade visual; permitir variantes Base/Plus/Pro/Ultra com alterações seletivas.
- Comparador A/B e validação de compatibilidade com explicação de requisitos.
- Editor de componentes com parâmetros técnicos relevantes: câmera (PDAF, OIS, tamanho de sensor, abertura, estabilização e vídeo); tela (diagonal, proporção, resolução, densidade, brilho, taxa de atualização, tecnologia e proteção); bateria, áudio, conectividade, materiais, peso e dimensões.
- Reutilizar os modelos de análise existentes. Cada parâmetro deve afetar custo, consumo, qualidade, desempenho, fabricação ou avaliação.

### 2. Engenharia, chips e manufatura
- Workloads reproduzíveis para jogos, produtividade, câmera, IA, mídia e multitarefa.
- Distinguir desempenho de pico, sustentado, eficiência, temperatura, throttling, estabilidade e taxa de defeitos.
- Ligar design, BOM, rendimento, fornecedores, capacidade de fábrica, qualidade e custo unitário.
- Não criar inventários paralelos: integrar à cadeia de estoque e produção já existente.

### 3. Software Studio e ecossistema
- Roadmap de SO, versões, compatibilidade e suporte de longo prazo.
- Desenvolvimento de aplicativos, serviços, SDKs e ferramentas para terceiros.
- Adoção e retenção do ecossistema, monetização, assinaturas e custos operacionais.
- Testes internos/beta, rollout gradual, regressões, patches e vulnerabilidades.
- Hardware e software devem influenciar-se mutuamente por APIs e perfis de capacidade.

### 4. Organização empresarial e subsidiárias
- Holding e subsidiárias com personalidade financeira própria.
- Caixa, receitas, despesas, dívidas, ativos, orçamento e demonstrativos separados por entidade.
- Transferências entre empresas com regras explícitas: empréstimos, aportes, dividendos, taxas internas e compras/vendas intercompany.
- Consolidação contábil do grupo sem confundir o patrimônio do proprietário com o caixa da empresa.
- Aquisições, fusões, participação societária e autonomia operacional gradual.

### 5. Escritórios, equipes e pessoas
- Departamentos e espaços funcionais: engenharia, software, design, P&D, marketing, jurídico, suporte e administração.
- Capacidade, equipamentos, qualidade do ambiente, manutenção e custos de ocupação.
- Funcionários com especialização, experiência, salário, produtividade, satisfação, fadiga e evolução.
- Liderança, treinamento, composição de equipes, gargalos e colaboração entre departamentos.
- Representação visual com personagens/estações quando possível, sem simular cada pessoa a cada frame.

### 6. Lojas e experiência comercial
- Layouts, vitrines, iluminação, expositores, zonas de demonstração e identidade de loja.
- Funções de equipe: vendas, suporte, caixa, estoque e gerência.
- Fluxo de clientes, conversão, satisfação, pós-venda, devoluções e assistência.
- Segmentação por localização, renda, perfil de público, aluguel e concorrência local.
- Conectar cada melhoria ao inventário, vendas, custos e reputação já existentes.

### 7. Mercado, marketing e concorrência
- Concorrentes com estratégia, portfólio, P&D, capacidade, fornecedores e caixa próprios.
- Ciclos de tendências, elasticidade de preço, guerras comerciais, patentes e licenciamento.
- Campanhas e canais com alcance, custo, conversão e efeitos de longo prazo.
- Relatórios causais: explicar variações de vendas, margem, participação, satisfação e custos.

### 8. UX, conteúdo e apresentação
- Hierarquia consistente: visão geral → planejamento → execução → resultado.
- Interfaces touch-first, comparação lado a lado, filtros, busca, tooltips e feedback contextual.
- Pré-visualizações 3D de produtos, lojas e escritórios; animações curtas e funcionais.
- Capturas de tela por marco visual concluído; não exigir screenshot a cada commit.

### 9. Performance e confiabilidade Android
- Perfil econômico/equilibrado/qualidade, com escala de renderização, sombras, LOD e efeitos ajustáveis.
- Instancing, atlas e compressão de texturas, cache limitado, carregamento sob demanda e descarte de recursos.
- Simulação orientada a eventos e lotes; IA em intervalos controlados; UI/renderização desacopladas da simulação.
- Medir CPU, RAM, tempo de tick, draw calls, FPS, aquecimento e tamanho do APK em dispositivos de referência.
- Determinismo por seed, saves versionados, migrações explícitas e testes de round-trip.

## Estratégia de execução paralela

1. Fazer auditoria inicial de sistemas, dados, saves e pontos de integração.
2. Definir contratos de dados e interfaces entre frentes antes de implementar dependências cruzadas.
3. Desenvolver fatias verticais pequenas em branches isoladas, com integração frequente em uma branch de integração; evitar branches gigantes e conflitos prolongados.
4. Cada fatia precisa incluir lógica de simulação, UI mínima utilizável, dados balanceáveis, testes e telemetria/perfil quando relevante.
5. Rodar testes unitários, integração, UI smoke, múltiplas seeds e campanhas longas a cada integração.
6. Fazer build Android QA continuamente. Release estável somente após assinatura persistente, instalação/atualização real e autorização do responsável.

## Ordem de integração — não é uma fila para começar
As frentes 1, 2, 3, 4, 5, 6, 7, 8 e 9 podem ser desenvolvidas em paralelo quando não houver dependência direta. A ordem de integração deve respeitar os contratos compartilhados:
- Fundação: modelo de dados, persistência, APIs e perfilamento.
- Núcleo de produto: portfólio, engenharia, software e produção.
- Empresa: holding, subsidiárias, equipes, escritórios e lojas.
- Mercado: concorrência, marketing, vendas e relatórios.
- Acabamento: UX, conteúdo visual, otimização e validação final.

## Critérios de aceite por funcionalidade
- Tem efeito verificável no gameplay ou na economia; nenhum controle puramente decorativo é apresentado como mecânica.
- Testes cobrem sucesso, falha, limites, migração e round-trip quando há persistência.
- A mesma seed e os mesmos comandos produzem os mesmos resultados.
- Nenhum sistema antigo perde dados ou fica inacessível.
- UI funciona em toque e em diferentes proporções de tela.
- Evidência de execução: logs de testes, build QA e capturas para mudanças visuais relevantes.
- Sem regressões inaceitáveis de CPU, RAM, FPS, aquecimento ou tempo de simulação.

## Princípio de qualidade

"Fazer tudo em paralelo" significa manter todas as frentes em evolução coordenada, não introduzir todas as mecânicas em um único commit. A cada ciclo, integrar um conjunto pequeno, validar e continuar. Não fazer merge em main, publicar release ou alterar saves de produção sem aprovação explícita.


## Estado real da implementação — 18/12/2026

Esta seção separa o que já existe no código do que ainda é apenas objetivo. Não marcar uma frente como concluída porque a documentação ou a interface já existe.

### Fatias implementadas nesta branch
- **Product Studio:** variantes criadas a partir de produto pronto/lançado, com vínculo de linhagem e geração persistidos; comparação A/B de produtos da mesma categoria.
- **Engenharia de produto:** parâmetros de câmera (MP, área do sensor, abertura, OIS, PDAF e vídeo) e tela (diagonal, proporção, resolução, Hz, brilho e tecnologia). Esses parâmetros afetam os multiplicadores de qualidade/custo e aparecem no painel de engenharia.
- **Equipe:** fadiga por funcionário, efeito na produtividade de desenvolvimento, pesquisa e qualidade técnica; recuperação paga com cooldown; fadiga e cooldown persistem no save.
- **Persistência:** SAVE_VERSION 21; campos de Product e Employee usam defaults compatíveis com saves anteriores; testes de migração v20→v21 adicionados.

### Sistemas existentes que devem ser ampliados, não duplicados
- Chips/SoC, componentes por eixo, análise térmica, consumo, peso, rendimento e custo de fabricação.
- SO próprio, recursos, aparência, atualizações de produto, laboratório, beta e OTA do jogo.
- Contratação, treinamento, escritórios por profissão, layout visual do escritório.
- Fábricas, automação, estoque, cadeia de lojas, inventário físico, reposição e demonstrativos comerciais.
- Mercado, rivais, participação, avaliações, marketing, apresentações, ações e aquisições.

### Trabalho ainda pendente
1. **Product Studio:** projetos-base persistentes além da linhagem de produto; presets Base/Plus/Pro/Ultra; comparação A/B com histórico e filtros; validação explicativa de compatibilidade e editor de câmera/tela mais granular.
2. **Engenharia/manufatura:** workloads reproduzíveis, benchmarks por perfil de uso, desempenho sustentado, throttling sob carga, estabilidade e ligação causal com falhas/garantia.
3. **Software Studio:** apps e serviços de terceiros, SDKs, contratos com desenvolvedores, compatibilidade ampliada, retenção, assinaturas, monetização avançada e regressões por rollout.
4. **Holding:** caixa, ativos, dívidas e demonstrativos separados por subsidiária; aportes, empréstimos, dividendos e transações intercompany; consolidação eliminando operações internas.
5. **Equipe/escritórios:** especialização, treinamento avançado, colaboração, instalações e equipamentos com efeitos mensuráveis; ampliar liderança e equilibrar fadiga/recuperação.
6. **Lojas:** fluxo de clientes por zona, expositores configuráveis, funções da equipe, devoluções, assistência e segmentação por localização.
7. **Mercado:** ampliar autonomia de P&D/produção/finanças, tendências, patentes/licenciamento e relatórios causais.
8. **UX:** auditoria de toque, telas menores, acessibilidade, busca/filtros e evidências visuais por marco.
9. **Android/performance:** perfis gráficos completos, telemetria CPU/RAM/FPS/tempo de tick/aquecimento, orçamento de memória, LOD/instancing e testes em aparelhos reais.

### Próxima sequência de integração
- Primeiro consolidar a validação de variantes, comparação A/B, parâmetros técnicos e fadiga na CI e no APK QA.
- Depois desenvolver contratos de dados para workload/benchmark e app ecosystem em fatias independentes.
- Em paralelo, modelar a contabilidade da holding sem alterar o ledger da empresa-mãe até existir teste de consolidação.
- Só então ampliar a camada visual de lojas/escritórios, conectando cada objeto a métricas já existentes.

**Estado:** expansão em andamento; nenhuma das nove frentes deve ser declarada concluída integralmente. A PR continua draft e não deve ser integrada automaticamente.


## Atualização do ciclo — Software Studio, escritórios, lojas e mercado

### Implementado nesta branch
- **Software Studio:** cinco tipos de aplicativo (nuvem, segurança, criação, jogos e produtividade); desenvolvimento consome trabalho de programadores; conclusão gera qualidade; publicação exige SO próprio v1; usuários ativos derivam da base de aparelhos que usam o SO; receita recorrente e manutenção entram no ledger financeiro mensal.
- **Departamentos:** atributo de liderança persistente por funcionário; nomeação de um líder por profissão; coordenação altera produtividade do departamento; remoção da referência ao demitir o líder; identificação do responsável na equipe e na ficha do escritório 3D.
- **Lojas:** níveis de vitrine, atendimento e marketing local; CAPEX por melhoria; manutenção mensal; vitrine e marketing afetam a procura local, enquanto atendimento afeta experiência. Níveis persistem no save e possuem limite de três.
- **Concorrência:** decisões estratégicas autônomas por perfil (value, innovator, volume, premium e balanced); cortes de preço, P&D e lançamentos são registrados; painel mostra estratégia, ações acumuladas, P&D e última decisão.
- **Persistência:** SAVE_VERSION 21; os campos de liderança, aplicativos e melhorias de lojas têm defaults para saves anteriores.

### Validação conhecida
- CI #129–#133: testes de simulação e UI smoke concluídos com sucesso; incluem as quatro frentes, persistência, migração e atualização visual do escritório.
- CI #131: exportação Android, validação dos metadados e upload do artefato `EmpireCraft-apk` concluídos com sucesso para o commit de código `ecc59a61`; o job de Release foi ignorado porque não havia keystore persistente.
- CI #134: validação do HEAD atual após atualizações documentais está em andamento; não houve mudança de código de gameplay após o commit validado no #131, apenas documentação e nomenclatura do fixture de migração.
- O APK do #131 é QA, não Release estável. Não declarar publicação final nem integração concluída até confirmar o HEAD atual e os jobs correspondentes.

### Próximas fatias dentro destas quatro frentes
1. Software: SDKs, contratos de terceiros, assinaturas, versões por app, rollout gradual, métricas de retenção e regressões.
2. Escritórios: especializações, treinamento de liderança, colaboração entre departamentos, salas e equipamentos com efeitos mensuráveis.
3. Lojas: zonas e expositores físicos, papéis de funcionários, conversão por zona, devoluções, assistência e pós-venda.
4. Mercado: produção/capacidade de rivais, orçamento de P&D por categoria, patentes/licenciamento, campanhas e relatórios que expliquem mudanças de participação.
