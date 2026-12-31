# Apresentação

Menus, HUD, painéis, navegação, gráficos e acessibilidade. Lê dados e envia comandos por application/; nunca altera o domínio diretamente.

## Organização

- menu/: menu, assistente de fundação e navegação de campanha.
- hud/: HUD Liquid Glass, departamentos, inspetor, notificações e centro de versões.
- studio/: criação, análise, preview e simulação de produtos.
- analytics/: KPIs, seleção de período/grupo e renderizador de gráficos reutilizável.

## Gráficos

AnalyticsDashboard consome GameSession.query_analytics. CompanyAnalytics prepara séries; AnalyticsChart apenas desenha. A camada visual não estima receita, lucro, impostos, market share ou produtividade. Formatos, escalas e eixos devem ser compatíveis com a unidade de cada série.
