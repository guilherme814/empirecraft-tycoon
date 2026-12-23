# EmpireCraft Tycoon — Remake

Simulador de gestão empresarial 3D (PC e Android) reconstruído **do zero** em Godot 4.8.

> **Estado: fundação.** Esta branch (`remake/visual-foundation-2026`) contém apenas a estrutura do novo projeto.
> Ainda não há jogo, interface nem economia. O jogo original (Device Empire) está preservado, sem alterações, na branch `main`.

## Regras do remake

- `main` é a cópia de segurança do jogo original e **não é alterada**.
- Nada do jogo antigo (código, cenas, interface, modelos, economia, dados) é importado sem decisão explícita posterior.
- Commits pequenos e descritivos; cada fase termina com testes e uma demonstração executável.
- Uma funcionalidade só é "pronta" quando botões e sistemas funcionam, não porque a tela existe.

## Estrutura

| Pasta | Responsabilidade |
|---|---|
| `project/` | Bootstrap, versão do motor, perfis de qualidade |
| `scenes/` | Cenas de fluxo: menu, criação de empresa, partida |
| `domain/` | Entidades e regras puras (sem UI, sem cena, sem autoload) |
| `application/` | Casos de uso, comandos e consultas |
| `simulation/` | Tempo, economia, mercado, concorrência (IA) e eventos |
| `presentation/` | Menus, HUD, painéis, gráficos, acessibilidade |
| `world/` | Escritório 3D, construção, câmera, personagens, animações |
| `infrastructure/` | Saves, configurações, áudio, carregamento de recursos |
| `data/` | Catálogos e balanceamento |
| `assets/` | Modelos, materiais, texturas, áudio, fontes e licenças |
| `tests/` | Testes unitários, de integração e smoke tests |
| `tools/` | Ferramentas de desenvolvimento (não entram no APK) |
| `docs/` | Plano, arquitetura e convenções |

Detalhes em [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), [`docs/CONVENTIONS.md`](docs/CONVENTIONS.md) e [`docs/REMAKE_PLAN.md`](docs/REMAKE_PLAN.md).

## Testes

```
godot --headless --editor --quit           # importa o projeto (não pode haver SCRIPT ERROR)
godot --headless --script res://tests/run_tests.gd
```

Motor fixado em `project/GODOT_VERSION` (Godot 4.8 estável, renderizador Compatibility).
