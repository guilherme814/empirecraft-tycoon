# Arquitetura

Orientada a domínios, em camadas. A interface e o mundo 3D **não contêm regras centrais**: consultam serviços e apresentam o estado.

## Camadas e dependências permitidas

```
presentation ─┐
world ────────┼─► application ─► domain
scenes ───────┘        ▲            ▲
                  simulation ───────┘
infrastructure (saves, config, áudio, recursos) é usada por application/scenes; nunca por domain.
```

| Camada | Pasta | Pode depender de | Não pode |
|---|---|---|---|
| Domain | `domain/` | nada (só linguagem/engine básica) | Node, Control, cena, autoload, arquivo, rede |
| Application | `application/` | `domain` | `presentation`, `world`, `scenes` |
| Simulation | `simulation/` | `domain` | `presentation`, `world`, `scenes` |
| Presentation | `presentation/` | `application` (consultas/comandos) | alterar `domain` diretamente |
| World 3D | `world/` | `application` | alterar `domain` diretamente |
| Infrastructure | `infrastructure/` | `domain` (para serializar) | regras de jogo |
| Scenes | `scenes/` | `presentation`, `world`, `application` | regras de jogo |

## Princípios
- **Domínio puro e testável:** roda em `--headless --script` sem cenas nem autoloads.
- **Comandos e consultas:** a interface envia comandos (fundar empresa, contratar, pesquisar…) e lê consultas; nunca muda o estado por fora.
- **Simulação determinística por semente:** mesma semente + mesmos comandos = mesmo resultado (testes de regressão e balanceamento).
- **Dados fora do código:** catálogos em `data/` com versão de esquema.
- **Salvamento versionado:** todo save tem versão e caminho de migração.
- **Desempenho Android desde o início:** orçamento de polígonos, draw calls, texturas e partículas definido por perfil de qualidade (Econômico/Equilibrado/Alto); medir antes de otimizar.
- **Sem autoload para lógica:** autoloads só para infraestrutura fina (áudio, configurações, bootstrap).

Os testes de fundação (`tests/unit/test_foundation.gd`) verificam a estrutura de pastas e a ausência de caminhos do jogo antigo. Testes de dependência entre camadas entram junto com o primeiro código de cada camada.

## HUD (v0.3.0, "HUD v2.0 parte 1")

`presentation/hud/` contém a HUD (vidro verde-azulado). Ela só **lê** o `CompanyState` (domínio) e o dicionário `world`
publicado pela cena 3D; nunca o contrário.

**Hierarquia única de navegação:** barra inferior (8 departamentos) -> gaveta do departamento (`DepartmentScreens`, acoplada
à esquerda) -> subseções (faixa de chips). Não existe mais coluna lateral de ícones. O estado vive em `NavState`
(sem nós, testável): departamento ativo, seção, histórico, memória da última seção por departamento.
"Voltar" volta à subcategoria anterior e, sem histórico, fecha; tocar no departamento ativo fecha o painel.

**Lado direito (um por vez):** aviso > inspetor da seleção 3D (`ContextPanel`) > informação do departamento
(`RightInformationPanel`, só em tela larga). **Centro:** só as configurações (separadas dos departamentos).
No modo compacto o painel direito não existe e abrir configurações ou avisos fecha a gaveta.

Marca: `BrandLogo` mostra o nome da empresa do jogador (`CompanyState.company_name`, hoje o provisório "Minha Empresa")
e reserva o espaço do logotipo oficial. Regras: nenhum dado financeiro inventado; nada de FPS, objetivos ou conquistas na
HUD normal (diagnóstico só no "Modo desenvolvedor" das configurações); áreas vazias ignoram o mouse para a câmera 3D funcionar.
Auditoria e plano: `docs/HUD_V2_AUDITORIA.md`.

## Arranque, menu e saves (v0.4.0)

`boot.tscn` (cena principal) executa Verificar recursos -> Carregar dados -> Preparar menu e mostra o progresso real
(etapas concluídas e progresso do carregamento da cena). `StartupCheck` e `AssetHealthReport` registram recurso, gravidade,
mensagem e ação; falha crítica mostra "Tentar novamente"/"Sair" sem tocar nos arquivos. `MainMenu` usa a sede 3D como fundo
(`VisualDemo.menu_mode`). `SaveManager` (atômico, versionado, com soma de verificação) e `UserSettings` (qualidade e reduzir
movimento) ficam em `infrastructure/`. Plano e estado: `docs/INICIALIZACAO_AUDITORIA.md`.

## Economia, jornadas e analytics (integração de gestão)

A campanha usa um único CompanyState. GameSession é a API de comandos e consultas; EconomySimulation coordena o relógio. WorkforceSimulation calcula presença, turnos, escalas semanais, horas, fadiga, satisfação e produtividade. WorkSchedule mantém as regras puras para 4×3, 5×2, 6×1 e 7×0, com opções de 6, 8, 10 e 12 horas e turnos dia/tarde-noite/madrugada. HrRules calcula a folha efetiva incluindo horas extras e adicional noturno de balanceamento.

A ordem do dia é definida em simulation/economy/economy_simulation.gd. A equipe altera a capacidade de produção e o ritmo de desenvolvimento; o resultado entra no mercado, no livro-caixa e no histórico.

AnalyticsSimulation captura snapshots diários idempotentes a partir do EconomyLedger e do estado operacional. CompanyAnalytics prepara KPIs e séries; AnalyticsDashboard e AnalyticsChart apenas apresentam. A central possui cinco grupos (crescimento, finanças/impostos, mercado/produtos, operações e pessoas/jornadas), períodos selecionáveis e estado vazio explícito. Razões financeiras usam totais do mesmo período: impostos/receita e lucro líquido/receita. Não se tira média de percentuais diários para representar um fechamento mensal.

O histórico diário mantém até 1.095 pontos por campanha. O histórico mensal retém até 36 fechamentos, com imposto corporativo e contribuição patronal separados. Essa persistência vive em CompanyState.economy e é incluída pelo sistema de saves existente.

## Integração do legado

A migração de funcionalidades das branches antigas é acompanhada em docs/architecture/legacy-to-remake-map.md. Código antigo em src/ não deve ser copiado diretamente para domain/simulation/presentation; regras e dados devem ser portados para os módulos canônicos, com teste e remoção de duplicidade.
