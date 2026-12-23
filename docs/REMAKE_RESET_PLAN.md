> **ATUALIZAÇÃO (23/12/2026):** decisão posterior do responsável do projeto: o remake é **totalmente do zero**, inclusive a economia
> (sem aproveitar código antigo). A limpeza foi feita nesta branch e o plano em vigor está em [`REMAKE_PLAN.md`](REMAKE_PLAN.md).
> Este documento fica como registro da estratégia anterior (que previa preservar o núcleo econômico); onde houver conflito, vale o `REMAKE_PLAN.md`.
> O jogo original, com a economia antiga, continua íntegro na branch `main`.

# EmpireCraft Tycoon — Plano de reconstrução

## Decisão de produto

O remake será uma reconstrução da experiência visual e de jogo. A implementação antiga não será usada como base de interface, cenas, navegação ou apresentação. O núcleo econômico será preservado como domínio funcional, após auditoria de dependências e testes.

## Regra de segurança

- Esta reconstrução acontece na branch `remake/visual-foundation-2026`.
- A branch `main` permanece intacta.
- Não apagar arquivos até classificar suas dependências e registrar os testes do núcleo econômico.
- Não copiar a interface antiga para o remake.
- Não considerar telas antigas como arquitetura de referência.

## Núcleo econômico: preservar e desacoplar

Pontos de entrada já identificados no repositório:

- `src/core/Company.gd`: estado da empresa e operações de simulação.
- `src/core/Rules.gd`: constantes e regras econômicas.
- `src/core/GameData.gd`: carregamento dos dados usados pela simulação.
- `src/core/Market.gd`, `Employee.gd`, `Product.gd` e demais modelos usados pelo domínio: preservar somente após mapear suas dependências e validar os testes.
- `src/autoload/Game.gd` e `Clock.gd`: avaliar como adaptadores; não assumir que fazem parte do núcleo puro.
- `Economy.gd`, `Fmt.gd` e serviços chamados pela tela financeira: auditar e separar cálculos de apresentação.

A tela `src/ui/pages/FinancePage.gd` NÃO será preservada como interface. Seus cálculos e consultas só serão reutilizados se pertencerem ao domínio econômico e forem independentes de UI.

Dados JSON em `data/` serão classificados item a item. Dados de mercado, categorias, produtos, fabricantes, pesquisa, eventos e concorrentes podem ser parte do domínio; configurações de interface, decoração e apresentação não são automaticamente preservadas.

## Reconstruir

- Interface completa, navegação, HUD e telas.
- Cenas, layout, fluxo de entrada e apresentação.
- Ambiente 3D, edifícios, escritórios, lojas e fábricas.
- Sistema visual de construção e expansão.
- Personagens, animações, rotinas e feedback visual.
- Áudio, efeitos, transições e identidade visual.
- Integração entre interface nova e domínio econômico preservado.

## Arquitetura alvo

Separar o projeto em quatro camadas:

1. **Domain** — economia, mercado, produtos, equipe, pesquisa e regras sem dependência de UI ou cena.
2. **Application** — casos de uso, comandos, consultas, relógio e coordenação de simulação.
3. **Presentation** — interface, navegação, HUD, painéis, tutoriais e acessibilidade.
4. **World** — cenas 3D, edifícios, personagens, animações, câmera, interação e recursos visuais.

A camada de apresentação e o mundo 3D consomem dados e enviam comandos por interfaces da camada de aplicação; não alteram diretamente as regras econômicas.

## Critérios de conclusão antes da limpeza

- Inventário completo de arquivos e dependências.
- Testes econômicos existentes executados e resultados registrados.
- Testes de regressão adicionados para caixa, receita, despesas, salários, aluguel, impostos, juros, empréstimos, produção, vendas e mercado.
- Cópia de segurança lógica garantida pelo histórico de `main`.
- Núcleo econômico isolado e testável sem cenas/UI.
- Só então remover, nesta branch, os arquivos antigos de apresentação e os recursos não utilizados.

## Fases

1. Auditoria e mapa de dependências.
2. Isolamento e testes do domínio econômico.
3. Limpeza controlada da apresentação antiga.
4. Fundação visual e técnica do remake.
5. Mundo 3D, construção, funcionários e operações.
6. Interface completa e integração econômica.
7. Testes funcionais, desempenho e builds.

## Estado

Branch criada a partir de `main`: `remake/visual-foundation-2026`.

Esta documentação registra a decisão e a estratégia. A limpeza dos arquivos ainda depende da auditoria e dos testes; não se deve afirmar que o remake já foi implementado.
