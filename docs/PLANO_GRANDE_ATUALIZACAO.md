# Grande atualização — plano das 5 etapas (PDFs "Prompt Mestre", "Diretriz HUD" e "Guia técnico")

Regra do projeto: reaproveitar o que já existe, uma etapa por vez, validar antes da próxima.
Etapa 5 (pastas) só depois de tudo validado no celular.

| Etapa | Entrega | Estado |
|---|---|---|
| 1 | Novo HUD (topo, menu com micro-status, painel direito, rodapé) | feita nas v0.31.0 (1A) e v0.32.0 (1B). Faltam: Tween ao recolher painéis, divisão Design/Hardware/Software do projeto (não existe dado), energia (não existe mecânica) |
| 2 | Cenário multiandar em corte, setores clicáveis, selos dinâmicos | feita na v0.33.0 (veja abaixo) |
| 3 | Telas: Breaking News em modal, Lojas (grade de países com paginação), Renovação com cadeado, P&D em 2 colunas, Keynote e Fábrica de chips | pendente |
| 4 | Logística: contrato Shipment/Route, caminhões ativos, drones estruturados | pendente (mexe na economia: migração de save + balanceamento) |
| 5 | Reorganização por pastas (assets/scenes/scripts/data) | por último |

## Etapa 2 — como ficou (v0.33.0)
- `Sectors` (core, sem nós): contrato equivalente ao `sectors_state.json`. 6 setores (baias, recepção/vitrine, lab de hardware, servidores/SO, design/reuniões, cobertura), cada um com nível, desbloqueio, status (idle/working/blocked/alert), selo e ação de clique. Todos os selos usam dado real do jogo.
- `OfficeTower` (gfx3d): torre escalonada atrás do escritório. Cada degrau recua e fica sem teto, porque a câmera olha a 32°: andares empilhados direto esconderiam o de baixo. Assim nenhuma baia do térreo fica coberta.
- Degraus liberados pela fase do escritório (equipe OU nível); só o próximo bloqueado aparece, em fantasma com cadeado e a exigência escrita.
- Toque: `OfficeScene.pick_sector` (raio da câmera contra um plano por sala; vence o mais próximo). Funcionário continua tendo prioridade. Toque no setor abre a aba dele; no bloqueado, avisa o que falta.
- Preset de qualidade: eco = sem luzes extras nas salas; sombras e luzes conforme o perfil gráfico.
- Animações leves: drone paira e gira; braço robótico do laboratório oscila.

### Fica de fora (de propósito)
- `logistics_dock` (doca): entra na Etapa 4, junto com o sistema de caminhões. Não faz sentido mostrar uma doca sem logística.
- Selo da cobertura: sem energia solar no jogo, mostra só "NÍVEL N" (nada de "SOLAR +12%" inventado).
- Sub-views por setor (clique abrir uma tela própria do laboratório etc.): hoje abre a aba existente.
