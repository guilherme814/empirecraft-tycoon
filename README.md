# EmpireCraft Tycoon — Remake

Simulador empresarial 3D para PC e Android, reconstruído em Godot 4.8. O remake adota uma arquitetura por domínios para manter economia, pessoas, produtos, mundo 3D e interface integrados sem duplicar regras.

> **Estado atual: fatia de gestão em integração.** O remake já contém fluxo de fundação e campanha, HUD Liquid Glass, sede 3D demonstrativa, RH, pesquisa, economia com livro-caixa, mercado e IA concorrente, ações, notícias, Studio de smartphones, desenvolvimento com etapas, saves e centro de versões. A central analítica e as escalas de jornada já estão conectadas ao fluxo da campanha nesta branch. Ainda não é a versão final: fábricas físicas configuráveis, fornecedores/logística, rede de lojas, construção completa da sede e instalação OTA continuam pendentes de implementação/validação.

## Preservação e integração

- A branch `main` continua guardando o jogo anterior e não é alterada por este trabalho.
- O remake é a implementação canônica de novos sistemas.
- Funcionalidades valiosas de branches antigas são portadas como regras, dados e assets licenciados; não se copiam páginas e singletons de `src/` para dentro das camadas novas.
- O mapa de portabilidade fica em [docs/architecture/legacy-to-remake-map.md](docs/architecture/legacy-to-remake-map.md).
- Uma funcionalidade só é marcada como pronta depois de importação, testes, integração de fluxo e build verificáveis.

## Arquitetura e organização

| Pasta | Responsabilidade |
|---|---|
| `domain/` | Estado da empresa, regras puras, jornada, finanças e projeções analíticas |
| `application/` | Comandos e consultas da campanha via `GameSession` |
| `simulation/` | Ciclo diário, economia, RH, produtos, mercado, IA, notícias e snapshots analíticos |
| `presentation/` | Menu, HUD, Studio, painéis, gráficos e acessibilidade |
| `world/` | Sede 3D, câmera, seleção, personagens e futura construção física |
| `infrastructure/` | Saves, configurações, carregamento de dados e atualizações |
| `data/` | Catálogos, países, tecnologias, mercado e balanceamento versionado |
| `assets/` | Modelos, materiais, texturas, áudio, fontes e licenças |
| `tests/` | Testes unitários, integração e smoke tests |
| `tools/` | Ferramentas de desenvolvimento que não entram no APK |
| `docs/` | Arquitetura, decisões, mapa de integração e plano de releases |

## Módulos centrais

- **Empresa e finanças:** livro-caixa único, receitas, CMV, despesas, tributos, caixa, resultado, reservas, IPO, recompra e dividendos.
- **Concorrência e mercado:** preços, qualidade, awareness, demanda, vendas, estoque e estratégias dos rivais.
- **Produtos:** Studio de smartphones, avaliação de compatibilidade/custo, cronograma de P&D e publicação.
- **Equipe:** recrutamento, salário, turnos dia/noite/madrugada, escalas 4×3/5×2/6×1/7×0, carga de 6/8/10/12 horas, férias, satisfação e fadiga.
- **Analytics:** snapshots diários conciliados com o livro-caixa e gráficos de crescimento, finanças/impostos, mercado, operações e pessoas.
- **Mundo 3D:** sede demonstrativa, seleção e interação; construção/expansão modular ainda é uma fase de implementação.

## Regras de manutenção

1. UI envia comandos e lê consultas; não recalcula impostos, produtividade, lucros ou demanda.
2. Simulação não acessa nós, cenas, UI ou arquivos; recebe dados já carregados.
3. Toda movimentação financeira passa pelo `EconomyLedger`.
4. Dados novos persistidos exigem schema/migração e teste de round-trip.
5. Gráficos usam séries históricas e unidades explícitas; dados inexistentes aparecem como vazios, nunca como valores fabricados.
6. Assets passam por verificação de licença, importação e orçamento de desempenho antes de entrar no build.

## Testes

```sh
godot --headless --editor --quit
godot --headless --script res://tests/run_tests.gd
```

Motor fixado em `project/GODOT_VERSION` (Godot 4.8, renderizador Compatibility). O CI é a validação de referência; builds pendentes ou cancelados não são considerados aprovados.
