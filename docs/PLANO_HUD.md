# Novo HUD e tela inicial (Fase 1 do PDF "diretriz_nova_tela_hud")

Referência aprovada: prédio multiandar em corte isométrico + HUD escuro modular (topo, menu esquerdo, painel direito, rodapé).
Cada parte termina com testes passando, captura de tela e commit. Nada de dado inventado: cada bloco usa dado real do jogo
ou é marcado como "ainda não existe".

| Parte | Entrega | Mexe na economia? |
|---|---|---|
| **1A (feita, v0.31.0)** | Tela inicial "Escritório": cena 3D em tela cheia + painel direito (Mercado e rendimento, Objetivos ativos, Gestão de operações) + rodapé (Projeto atual com acelerar, faixa Breaking News, Criar dispositivo, Prototipar) + recolher painéis | Só o botão "Acelerar" (gasta pontos de pesquisa) |
| 1B | Barra superior (perfil/nível/ranking, pesquisa, caixa, fãs, atalhos) e menu esquerdo com micro-status por aba | feita (v0.32.0) |
| 1C | Objetivos com recompensa e página Conquistas (salvos no save) | Recompensas pequenas |
| 1D | Prédio em corte multiandar (cobertura, design, laboratório, servidores, térreo) que cresce com a empresa; setores clicáveis | feita (v0.33.0) |
| Fase 2 | Ajustes de UI e mobile (margens seguras, proporções, contraste) | Não |
| Fase 3 | Reorganização de pastas (só depois do HUD aprovado) | Não |

## Mapa dos blocos do PDF para dados reais
- Nível da empresa: `Founding.stage` (Garagem ... nível 4).
- Reputação: `Company.reputation` (nota A+..D calculada na tela).
- "Hype de marca": usamos **Lealdade da marca** (`Company.loyalty`), que já existe.
- Receita diária: média do mês passado / 30 (ou do mês atual, se ainda não houve fechamento).
- Mais vendido: produto lançado com maior `ema_units`.
- Gestão de operações: eficiência = vendas atendidas / (atendidas + perdidas por falta de estoque).
- "Energia" e "Fãs" do topo: **não existem no jogo hoje**. Fãs entra na 1B (pré-pedidos da lealdade); energia fica de fora até haver mecânica.
- "Prototipar" abre a página Testes (protótipos e ensaios).
- "Acelerar projeto": nova mecânica pequena, 15 pontos de pesquisa por +4% do trabalho, no máximo 3 vezes por produto.
