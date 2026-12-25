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

## HUD (v0.2.0)

`presentation/hud/` contém a HUD definitiva (vidro verde-azulado). Ela só **lê** o `CompanyState` (domínio) e o dicionário `world`
publicado pela cena 3D; nunca o contrário. Componentes: `HudRoot` (CanvasLayer, layout e modo compacto), `TopStatusBar`,
`BrandLogo` (placeholder até existir `assets/branding/logo_oficial.png`), `LeftNavigation` (9 itens), `ContextPanel`,
`RightInformationPanel`, `BottomDepartmentNavigation` (exatamente 8 departamentos), `DepartmentScreens`, `NotificationCenter`,
`SettingsPanel`. Regras: nenhum dado financeiro inventado (sem economia ainda, o painel diz "sem dados"); nada de FPS, objetivos
ou conquistas na HUD normal (diagnóstico só no "Modo desenvolvedor" das configurações); áreas vazias do centro ignoram o mouse
para a câmera 3D continuar funcionando. O modo construção é a próxima fase e terá a própria interface temporária.
