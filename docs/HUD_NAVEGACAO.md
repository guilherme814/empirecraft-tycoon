# HUD — navegação em três níveis (v0.5.0)

Problema visto nos vídeos: oito departamentos numa barra inferior que cobria as janelas, subcategorias numa faixa que rolava na
horizontal (só duas apareciam) e a janela de Configurações cortada atrás da barra.

## Estrutura
| Nível | Componente | Comportamento |
|---|---|---|
| 1 | `NavigationRail` (trilho vertical à esquerda) | 8 departamentos, ícone + rótulo, rótulo encolhe até caber; botão ativo em verde; tocar no ativo fecha |
| 2 | Lista vertical em `DepartmentScreens` | uma subcategoria por linha (até 2 linhas de texto), só rola na vertical |
| 3 | Conteúdo em `DepartmentScreens` | ao lado da lista; rola na vertical |

- Não existe mais barra inferior (`BottomDepartmentNavigation` removida) nem aba lateral para reabrir: o trilho está sempre visível.
- `NavState` não mudou (voltar, memória da última seção, atalhos do topo).
- Um painel por vez: abrir Configurações fecha o departamento em qualquer tela; abrir um departamento fecha as Configurações.
- Configurações: corpo rolável e limitado à altura da tela (nunca passa por baixo de outra barra).
- A altura dos botões do trilho é calculada para caber sem rolagem (mínimo 56 unidades lógicas).

## Pendências
- Medir o toque no Xiaomi 12 (escala 1,7: 56 unidades = ~6 mm). Se ficar apertado, o trilho pode ganhar rolagem vertical.
- Departamentos com 8 subcategorias rolam a lista na vertical em telas baixas.
- Acabamento "Liquid Glass" (fundo desfocado) fica para depois; hoje é vidro translúcido sem blur.
