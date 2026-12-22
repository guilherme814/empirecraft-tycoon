# Plano de evolução: empresa viva em 3D

> Documento de direção técnica e critérios de implementação. Este plano não afirma que os sistemas abaixo já estejam implementados.

## Objetivo visual e de jogabilidade

A referência-alvo é uma empresa tridimensional em corte/isométrica, com vários pisos e setores visíveis ao mesmo tempo. O escritório inicial atual deve evoluir de uma sala simples para um espaço que comunique crescimento, especialização e atividade. A evolução visual deve sempre refletir dados reais da simulação: não criar funcionários decorativos que não existam no RH, clientes sem relação com as vendas ou notícias que não correspondam a acontecimentos do mundo.

## Decisão de tecnologia

- **Motor: Godot 4.x.** Manter o motor já utilizado pelo projeto e evitar uma migração de alto risco para Unity.
- **Modelagem: Blender 4.2+.** Criar e editar malhas, materiais, rigs, animações, colisões simples e LODs.
- **Intercâmbio: glTF/GLB.** Usar GLB para modelos e cenas modulares aprovadas.
- **Lógica: GDScript.** Simulação e regras de negócio permanecem separadas da apresentação 3D.
- **Renderização móvel:** priorizar compatibilidade Android, instancing, materiais compartilhados, LOD, visibilidade por setor e sombras seletivas.

## Arquitetura proposta

A camada de simulação deve ser a fonte de verdade. A camada 3D observa snapshots/eventos e apresenta o estado, sem calcular lucro, produtividade ou comportamento comercial por conta própria.

### 1. Escritórios e edifícios
- Planta modular com paredes, janelas, portas, pisos, escadas/elevadores e fachadas.
- Construção por setores e pisos: recepção, direção, desenvolvimento, design, engenharia, pesquisa, reuniões, RH, marketing, finanças e suporte.
- Níveis de escritório desbloqueiam área, capacidade, qualidade de instalações e novos setores.
- Mobiliário com função: mesas, cadeiras, computadores, monitores, quadros, armários, iluminação e decoração.
- Layout editável pelo jogador, com validação de espaço, circulação e capacidade.
- Visualização em corte/isométrica, seleção de piso e ocultação de teto/parede para não esconder o interior.

### 2. Funcionários com identidade e rotina
Cada colaborador deve ser uma entidade de RH persistente, com identificador, nome, retrato/visual, cargo, setor, senioridade, salário, habilidades, experiência, moral, fadiga, satisfação, tarefas e estado atual. A produtividade deve depender de habilidade, ferramentas, liderança, instalações, carga e condições de trabalho.

Estados de rotina: trabalhando, deslocando-se, em reunião, em pausa, treinamento ou ausente. A progressão, promoção, contratação, demissão e treinamento devem estar ligados ao RH.

Representação 3D:
- personagens de baixo/médio detalhe com variações reutilizáveis de roupa, cabelo e acessórios;
- animações simples por estado, sem simular cada segundo da rotina;
- deslocamento entre pontos de interesse por navegação, com destinos derivados das tarefas;
- selecionar um colaborador abre a ficha de RH e mostra o que está fazendo e por quê;
- LOD e redução da frequência de atualização para personagens distantes ou fora da tela.

Não criar uma entidade de funcionário diferente para a cena: a cena deve representar o mesmo colaborador do RH.

### 3. Lojas, clientes e vendas
Cada loja deve ter localização/país, tamanho, layout, capacidade, equipe e gerente, estoque por produto, preços, demanda local, reputação, satisfação, despesas, fluxo estimado de clientes, conversão, vendas, devoluções, filas e custos operacionais.

Representação 3D:
- fachadas e layouts configuráveis por formato de loja;
- balcões, vitrines, prateleiras, expositores de dispositivos, caixas e estoque;
- funcionários com funções de gerente, vendedor, caixa e suporte;
- clientes com comportamentos contextuais: entrar, observar, testar, pedir ajuda, comprar e sair;
- telas/expositores mostrando produtos realmente disponíveis;
- prateleiras vazias quando faltar estoque, filas quando houver congestionamento e movimento maior quando a procura subir.

A quantidade de clientes visíveis será uma amostra visual limitada do fluxo simulado, e não o número real de transações. O sistema econômico continuará agregado para manter desempenho.

### 4. Notícias e acontecimentos do mundo
O feed deve ser um sistema de eventos ligado à simulação, não frases aleatórias. Cada notícia terá tipo, título, resumo, data, região/mercado, entidades envolvidas, severidade, origem verificável no jogo, impacto mecânico opcional e estado de leitura.

Categorias: mercado e concorrência; tecnologia e lançamentos; economia e componentes; lojas e experiência do cliente; equipe e cultura; regulamentos e eventos regionais.

A redação pode variar, mas os fatos e impactos precisam vir do evento real. Não inventar notícia factual sem evento correspondente.

### 5. Painéis e interface
- Manter a navegação lateral atual, reorganizando densidade e hierarquia.
- Painel direito com mercado, desempenho, objetivos e gestão de operações.
- Painel inferior para projeto atual, tarefas importantes e alertas contextuais.
- Ações rápidas: construir, contratar, pesquisar, lançar produto e abrir loja.
- Seleção de objetos 3D abre painel contextual ligado ao sistema correspondente.
- Suportar telas móveis: painéis recolhíveis, alvos de toque adequados e texto legível.

## Biblioteca de assets Blender

Criar assets originais e modulares por família: escritório (mesas, cadeiras, computadores, monitores, teclados, mouses, luminárias, plantas, salas de reunião); personagens (bases de corpo, roupas, cabelo e acessórios modulares, com rig compartilhado); lojas (fachadas, balcões, vitrines, expositores, caixas e sinalização); fábrica (linhas de montagem, braços robóticos, bancadas, máquinas e paletes); dispositivos (smartphones, notebooks, tablets, relógios, consoles e componentes).

Regras:
- preservar modelos existentes; não sobrescrever GLBs sem revisão;
- registrar origem, licença, autor, versão e responsável pela aprovação;
- validar escala, pivô, orientação, materiais, colisões, triângulos e texturas;
- gerar LODs quando apropriado;
- importar no AssetCatalog somente depois da inspeção e validação;
- preferir materiais compartilhados e atlas de textura para reduzir draw calls.

## Plano de implementação por etapas

### Etapa A — fundação 3D e escritório
- executar o pipeline Blender e validar os primeiros props;
- padronizar escala, pivôs, materiais, nomes e convenções GLB;
- atualizar o escritório com mobiliário funcional e zonas;
- garantir fallback procedural caso um asset falhe.
**Aceite:** catálogo validado, cena abre sem erros, objetos selecionáveis e desempenho medido em Android.

### Etapa B — funcionários
- formalizar o modelo de colaborador e tarefas no RH;
- conectar estado de RH à apresentação 3D;
- adicionar personagens, animações e rotinas básicas;
- ligar seleção 3D à ficha do funcionário.
**Aceite:** cada personagem visível corresponde a um registro real e suas ações refletem estado/tarefa.

### Etapa C — lojas vivas
- enriquecer dados de loja, estoque, equipe e demanda;
- criar kit modular de loja e personagens de atendimento;
- apresentar clientes e jornada de compra como amostra visual;
- ligar filas, estoque e movimento aos dados simulados.
**Aceite:** mudanças em preço, estoque e demanda alteram os indicadores e a apresentação visual de forma coerente.

### Etapa D — notícias orientadas a eventos
- definir catálogo tipado de eventos;
- emitir eventos a partir dos sistemas econômicos, produto, RH e lojas;
- compor feed e histórico com rastreabilidade;
- validar que notícias não surgem sem evento de origem.
**Aceite:** cada notícia pode ser rastreada até um evento e seus efeitos no jogo são testáveis.

### Etapa E — expansão de edifícios e apresentação
- múltiplos pisos e setores;
- fábricas, centros de pesquisa e escritórios regionais;
- iluminação, animações ambientais, câmeras e transições;
- otimização de LOD, oclusão, instancing e atualização por distância.
**Aceite:** a expansão não degrada a taxa de quadros além do orçamento definido em aparelhos Android de referência.

## Orçamento e qualidade
- Medir FPS, tempo de frame, memória, draw calls e triângulos em cenas representativas.
- Evitar instanciar todos os colaboradores/clientes como nós complexos se não estiverem visíveis.
- Usar MultiMesh/instancing para elementos repetidos quando apropriado.
- Atualizar a lógica econômica em intervalos de simulação; não amarrar a lógica ao FPS.
- Usar LOD, visibilidade por piso/setor e animação simplificada à distância.
- Oferecer opção de qualidade gráfica e limitar sombras/reflexos em aparelhos modestos.
- Não aceitar regressões de inicialização, salvamento, carregamento ou interface móvel.

## Testes obrigatórios
1. Importação GLB: arquivos válidos, escala/pivôs corretos, materiais presentes e sem referências quebradas.
2. Catálogo: todos os assets aprovados carregam e fallback funciona.
3. RH: contratação, atribuição, promoção e ausência refletem na cena.
4. Loja: estoque, equipe, demanda e vendas permanecem consistentes.
5. Notícias: evento gera notícia correta; ausência de evento não gera notícia fictícia.
6. Save/load: estado de edifícios, layout, equipe, lojas e feed persiste.
7. Android: inicialização, navegação, toque, memória e desempenho.
8. Regressão: criação de dispositivo, finanças, pesquisa, marketing e produção continuam funcionando.

## Estado atual e limitações
A branch de trabalho contém o fluxo inicial de Blender para a biblioteca do escritório em tools/blender/build_office_library.py e sua documentação. O Blender não estava instalado no ambiente que preparou esse fluxo; portanto, os GLBs e o arquivo .blend ainda precisam ser gerados e inspecionados numa instalação Blender 4.2+.

Este documento é um plano técnico. Nenhum dos sistemas de funcionários, clientes, lojas vivas ou notícias descritos aqui deve ser considerado concluído até que exista implementação, teste e evidência no CI.