# Living Company Simulation — atualização estrutural

## Visão do produto

O EmpireCraft Tycoon deve representar uma empresa de tecnologia que pode ser observada em funcionamento, e não apenas uma sequência de formulários. A camada visual deve traduzir o estado real da simulação: protótipos correspondem aos projetos ativos, produtos expostos correspondem ao estoque da loja, clientes circulam conforme o movimento comercial e a equipe executa atividades ligadas aos departamentos.

Princípio de arquitetura: a simulação é a autoridade; a apresentação observa e anima o estado da simulação. Animações não criam vendas, estoque, receita, produtividade ou progresso por conta própria.

## 1. Atualização contínua de QA — implementação inicial

Arquivos:
- tools/android/install_qa.sh
- tools/android/export_and_install_qa.sh
- .github/workflows/build.yml
- docs/UPDATE_QUALITY_GATE.md

Comportamento:
- Atualização Android usa o mesmo package id e a mesma assinatura.
- ADB instala com `adb install -r`; nunca desinstala.
- O export local incrementa versionCode num estado local fora do repositório e restaura export_presets.cfg mesmo se a exportação falhar.
- O export local reutiliza por padrão ~/.android/debug.keystore; a mesma chave pode ser configurada nos secrets do CI para manter compatibilidade entre builds locais e artefatos de QA.
- CI usa versionCode crescente baseado no número da execução.
- Para APKs de CI atualizáveis entre execuções, o repositório precisa configurar ANDROID_QA_KEYSTORE_BASE64, ANDROID_QA_KEYSTORE_ALIAS e ANDROID_QA_KEYSTORE_PASSWORD.
- Sem a keystore persistente, o workflow avisa que a assinatura temporária não garante atualização por cima.
- Build QA e assinatura de produção permanecem separados.

Comando local:
```bash
GODOT_BIN=/caminho/para/Godot_v4.2.1-stable_linux.x86_64 bash tools/android/export_and_install_qa.sh
```

Ou, para instalar um APK já exportado:
```bash
bash tools/android/install_qa.sh build/EmpireCraft.apk
```

Limite Android: package id, certificado e versionCode precisam ser compatíveis. Se a assinatura não corresponder, o instalador falha sem remover o app. Não prometer atualização silenciosa: o Android mantém confirmação/controle do usuário para instalações iniciadas pelo app.

Configuração de CI:
1. Criar uma keystore QA exclusiva, diferente da chave Play Store.
2. Armazenar o arquivo em base64 no secret ANDROID_QA_KEYSTORE_BASE64.
3. Armazenar alias e senha nos secrets correspondentes.
4. Executar duas builds consecutivas e validar que a segunda atualiza a primeira com save de teste preservado.

## 2. Product Studio — projeto de dispositivo de ponta a ponta

Não substituir o fluxo existente de cinco etapas, as variantes, o ProductPortfolio, Components, DeviceModel, DeviceExploded ou os ensaios de laboratório. Integrar uma camada de projeto persistente e mais profunda a essas estruturas.

### Ciclo do produto

1. Briefing: categoria, público-alvo, faixa de preço, região, posicionamento, margem mínima e metas.
2. Arquitetura: escolha de plataforma, SoC, memória, armazenamento, tela, câmeras, bateria, conectividade, áudio, sensores, materiais e refrigeração.
3. Integração: compatibilidade elétrica/térmica, espaço interno, consumo, BOM e dependências de fornecedor.
4. Protótipo: versão alfa com custo e desempenho estimados; alterações podem invalidar ensaios anteriores.
5. Validação: workloads, estabilidade, térmica, autonomia, câmera, conectividade, durabilidade, segurança e reparabilidade.
6. Design freeze: congela BOM, firmware e geometria; alterações posteriores criam revisão e custo de revalidação.
7. Produção piloto: rendimento, defeitos, retrabalho, capacidade e custo real.
8. Lançamento: preço, estoque inicial, canal, marketing, suporte e garantia.

### Ferramentas do estúdio

- Editor técnico com agrupamento por subsistema, dependências e compatibilidade.
- BOM auditável com fornecedor, custo, disponibilidade, prazo e risco.
- Comparador de revisões A/B com diferenças de custo, peso, consumo, desempenho, qualidade, margem e risco.
- Matriz de compatibilidade: peça incompatível bloqueia montagem e explica o motivo.
- Painel de engenharia: custo estimado vs real, orçamento térmico, potência, peso, espaço e margem de segurança.
- Histórico de revisões, decisões e ensaios invalidados.
- Preview 3D que responde a forma, medidas, materiais, câmeras, tela, portas, ventilação e peças internas.

### Hardware e arquitetura

O modelo atual de chips já calcula arquitetura, nós, núcleos, cache, NPU, GPU, ISP, memória, yield, wafer, binning, TDP e throttling. A próxima camada deve conectar isso a workloads e à fabricação:

- CPU: single-thread, multi-thread, eficiência e desempenho sustentado.
- GPU: rasterização, compute, memória, resolução e ray tracing quando suportado.
- NPU: inferência, throughput, precisão e energia por tarefa.
- ISP: pipeline de imagem, HDR, redução de ruído e limites de sensores.
- Memória e armazenamento: largura de banda, latência, capacidade e consumo.
- Embalagem: área, substrato, interconexão, dissipação e custo.
- Fabricação: wafer, rendimento por lote, binning, rejeição, retrabalho e custo unitário.

Benchmarks devem ser workloads reproduzíveis. Não converter um único índice genérico em todos os resultados.

### Animações e apresentação do hardware

- Montagem do dispositivo por etapas, com peças encaixando no chassi.
- Visão explodida com câmera e peças sincronizadas; transições suaves de entrada/saída.
- Camadas térmicas com heatmap sob workload, throttling e dissipação.
- Comparação visual de revisões e componentes substituídos.
- Ciclo de bancada: protótipo, teste, falha, diagnóstico, correção e aprovação.
- Animações de câmera, tela, portas, dobradiça, ventilação e iluminação apenas quando fizerem sentido para a categoria.
- Cada animação deve ter estado inicial/final determinístico, possibilidade de pular e custo gráfico controlado.

## 3. Software Studio — de aplicativo simples a produto de software

Evoluir o sistema atual de apps e receitas recorrentes, sem recriar a tela de sistema operacional.

### Modelo de projeto

Cada aplicativo deve possuir:
- identidade, categoria, público e proposta de valor;
- versão semântica major/minor/patch;
- módulos e dependências;
- APIs/SDKs utilizados e requisitos mínimos do OS;
- equipe responsável, orçamento e roadmap;
- progresso de desenvolvimento por módulo;
- qualidade, estabilidade, segurança, acessibilidade e consumo;
- bugs conhecidos, severidade, reprodução e correção;
- testes unitários, integração, compatibilidade e beta;
- histórico de releases, changelog e rollback;
- usuários ativos, retenção, churn, avaliação, receita e custo de operação.

### Pipeline de release

1. Planejamento de versão.
2. Implementação modular.
3. Build interno.
4. Testes automáticos.
5. Beta fechado.
6. Correção de bugs e regressões.
7. Rollout gradual.
8. Monitoramento de crash, retenção e compatibilidade.
9. Expansão para 100% ou rollback.

### Gameplay e economia

- Recursos avançados exigem módulos e SDKs específicos.
- Novas APIs aumentam adoção, mas podem introduzir dependência e custo de suporte.
- Bugs graves afetam avaliação, retenção, reputação e suporte.
- Atualizações rápidas podem aumentar regressões; testes e beta reduzem risco.
- Apps de terceiros podem gerar comissão, licenciamento, custos de certificação e dependência do ecossistema.
- Assinaturas devem ter preço, conversão, cancelamento e custo de infraestrutura explícitos.

### Animações de software

- IDE/laboratório com arquivos, módulos e builds avançando conforme trabalho real.
- Pipeline visual de compilação, testes, beta, aprovação e rollout.
- Gráficos de crash-free sessions, retenção e adoção animados por período real.
- Atualização do OS com etapas de download, instalação, reinicialização e compatibilidade simuladas.
- Tela de bugs com reprodução, diagnóstico e correção; não usar barras animadas sem relação com progresso do modelo.

## 4. Lojas vivas — estado atual e evolução

### Primeira fatia implementada nesta branch

- StoreScene agora recebe os produtos realmente existentes no inventário da loja.
- As prateleiras recebem modelos DeviceModel derivados de categoria, especificações, design e qualidade do produto.
- A vitrine mostra estado de falta de estoque quando não há unidades disponíveis.
- Os produtos expostos possuem rotação lenta de demonstração.
- StoreCustomer percorre rotas de entrada, exposição, balcão e saída com animação de caminhada herdada de OfficeWorker.
- A quantidade máxima e o intervalo de visitantes são limitados pelo porte da loja e previsão diária.
- A página de lojas reconstrói a vitrine quando a composição/quantidade exibida do estoque muda.
- Os visitantes são apenas representação visual; Stores.daily continua sendo a única autoridade sobre vendas, receita e estoque. Isso impede vendas duplicadas.

### Software Studio — primeira fatia de estrutura e QA
- Projetos novos recebem módulos baseados na categoria, versão semântica inicial, estabilidade, crash rate, bugs e histórico de releases.
- A conclusão de build calcula qualidade e estabilidade usando competências da equipe e complexidade modular.
- Matriz QA valida compatibilidade do OS, integridade dos módulos, qualidade, estabilidade e bugs conhecidos.
- A publicação exige QA aprovado; chamadas antigas a publish executam a validação automaticamente para preservar compatibilidade.
- A versão e o histórico de release ficam persistidos no próprio registro do aplicativo; saves antigos usam defaults sem migração destrutiva.
- SystemPage mostra módulos, versão, qualidade, estabilidade, estado do QA, usuários e taxa estimada de falhas.

### Próximas etapas para uma loja realmente viva

1. Cliente seleciona um produto em exposição e examina o modelo.
2. Cliente espera atendimento; vendedor se desloca até a área e apresenta o aparelho.
3. Cliente decide comprar, comparar, desistir ou pedir assistência.
4. Caixa mostra fila, atendimento e tempo de espera.
5. O ciclo visual agora inclui estados de exame, espera no caixa e saída; a confirmação de compra ainda deve ser conectada a um resultado já resolvido pelo modelo Stores, nunca duplicando a venda.
6. Reposição física altera as prateleiras conforme inventário.
7. Ruptura de estoque deixa o espaço vazio e pode direcionar clientes a outro produto.
8. Garantia, devolução, reparo e trade-in geram visitas e atividades visuais próprias.
9. Fachada, layout, vitrines, eventos e marketing alteram fluxo de clientes com limites claros.
10. Funcionários assumem papéis e rotas conforme equipe e especialização.

### Performance da loja

- Pool de visitantes e limite rígido por tamanho da unidade.
- Rotas simples e sem pathfinding caro para poucos agentes.
- Atualização visual somente quando a loja está visível.
- Instancing/mesh reuse para itens repetidos e LOD de visitantes.
- Nunca reconstruir toda a loja a cada frame.
- A economia roda no tick da simulação; a animação interpola o estado entre ticks.

## 5. Marketing de produto e apresentação cinematográfica — fatia atual

- O estúdio de Marketing mantém a campanha econômica existente (canal, regiões, orçamento, duração e consciência de marca) e agora apresenta o aparelho selecionado em um painel 3D dedicado.
- A vitrine comercial mostra qualidade efetiva, preço, estoque e consciência de marca do produto em foco, além dos destaques que podem ser apresentados ao público.
- A prévia da campanha usa o mesmo piso de consciência orgânica da simulação de vendas. Isso evita estimar um ganho de marketing contra uma base artificialmente baixa.
- Para produtos já lançados, o painel calcula uma projeção indicativa de unidades e receita bruta incremental usando a média histórica de vendas. A interface explicita que a projeção não desconta ruptura de estoque, custos variáveis nem mudanças de mercado; não é promessa de venda.
- A apresentação ao vivo de um produto inclui uma revelação 3D: aproximação de câmera, entrada vertical suave, rotação de apresentação e iluminação de recorte. O usuário pode repetir a revelação no estúdio de Marketing.
- A animação é puramente visual: não altera especificações, qualidade, estoque, preço, receita ou resultado do evento.
- Perfil econômico mantém o visualizador sem efeitos de partículas e sem luz de varredura dinâmica; o SubViewport só atualiza quando visível.

## 6. Arquitetura de animação e UI

- Separar dados de simulação, controladores de apresentação e nós visuais.
- Usar AnimationPlayer/Tween para transições curtas; estados longos devem derivar do progresso real.
- Toda animação precisa de estado final, interrupção segura, suporte a pausa e redução de movimento.
- Evitar criar/free nós em cada frame; pooling para clientes e objetos repetidos.
- Não depender de partículas, sombras pesadas ou pós-processamento para comunicar informação.
- Touch-first: controles grandes, preview manipulável, navegação curta, feedback claro e tooltips.
- Perfil econômico reduz visitantes, luzes dinâmicas e efeitos; não altera a simulação nem o resultado de gameplay.

## 7. Persistência e compatibilidade

- Dados persistentes de projetos, versões de apps, módulos, revisões e contratos exigem SAVE_VERSION nova, migração explícita, round-trip e testes de saves antigos.
- Clientes, filas visuais, partículas e animações são estado transitório e não devem ser salvos.
- Migrações nunca podem sobrescrever save de versão futura.
- Backup anterior deve ser validado antes da migração; em falha, manter o arquivo original.

## 8. Critérios de aceite antes de considerar a atualização pronta

### Atualizador
- Duas builds QA consecutivas instalam por cima com a mesma assinatura.
- Save, configurações e campanha permanecem disponíveis.
- VersionCode cresce; package id permanece estável.
- Assinatura incompatível falha com mensagem clara e sem uninstall.

### Dispositivos e hardware
- Cada componente selecionado afeta BOM, custo, compatibilidade, consumo, desempenho, qualidade ou fabricação.
- Protótipo, revisão, validação e design freeze têm consequências reais.
- Benchmarks repetíveis, com workloads separados e resultados explicáveis.
- Preview 3D corresponde ao produto configurado.

### Software
- Versões e módulos são persistentes e migráveis.
- Bug, teste, beta e rollout alteram estabilidade, adoção e receita.
- Regressões e rollback funcionam.
- Dependências e compatibilidade com versões de OS são verificadas.

### Lojas
- Modelos expostos correspondem ao inventário real.
- Visitantes entram, circulam, param para observar e saem.
- A reposição remove/adiciona modelos corretamente.
- Clientes visuais não geram transações duplicadas.
- A loja permanece fluida no Android de referência, com limite de agentes e LOD.

### Processo de entrega
- Testes headless, UI smoke, migração, determinismo e Asset Forge aprovados.
- Capturas funcionais de cada marco visual.
- APK QA instalado por cima em dispositivo real.
- Medições de FPS, CPU, RAM e temperatura antes/depois.
- Nenhum merge em main ou Release sem autorização explícita.
