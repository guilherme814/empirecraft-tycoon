# Inicialização, menu e criação de empresa — auditoria e plano

Base: `docs/` do PDF "Plano de Inicialização, Menu e Criação de Empresa" (14 itens de entrega).

## Auditoria (antes das mudanças, v0.3.0)
- **Cena inicial:** `visual_demo.tscn` abria direto, com a HUD. Não havia tela de arranque, menu, saves nem assistente.
- **Autoloads:** nenhum (regra da arquitetura: nada de lógica em autoload).
- **Saves:** inexistentes. O estado nascia de `data/scenario/start.json` (capital provisório) a cada execução.
- **Verificação de recursos:** inexistente. Um arquivo faltando apareceria só como erro em tempo de execução.
- **Exportação Android:** funcionava; JSON de dados já é exportado.

## Decisões
- Cena principal passa a ser `scenes/boot/boot.tscn` -> `scenes/menu/main_menu.tscn`. A demo 3D continua intacta e é o fundo do menu
  (`VisualDemo.menu_mode`) e também abre inteira pelo botão "Abrir a demonstração 3D" (regressão do cenário e da HUD).
- Camadas: `infrastructure/boot` (relatório e verificações), `infrastructure/save` (SaveManager), `infrastructure/settings`
  (preferências), `presentation/menu`, `scenes/boot`. Nada em autoload; o resultado do arranque vai por `BootContext` (variável estática).
- **Saves:** JSON versionado (`format_version` 1) com soma de verificação sobre a forma normalizada; escrita atômica
  (`.tmp` -> releitura validada -> troca; o anterior vira `.bak` até o fim); saves inválidos nunca são alterados ou apagados pelo jogo.
  Números lidos do JSON são decimais: quem carregar um save converte com `int()`/`float()`.
- Falha em recurso opcional = aviso + fallback; só recurso essencial ausente ou JSON do cenário inválido bloqueia o arranque.

## Partes
| Parte | Conteúdo | Estado |
|---|---|---|
| 1 | Auditoria, arranque com verificação real, SaveManager, menu principal (7 opções), preferências | **feita (v0.4.0)** |
| 2 | Assistente: estrutura de 4 etapas, estado temporário, voltar sem perder escolhas; etapa 1 País e região | feita (v0.6.0) |
| 3 | Dados de países/regiões em arquivo estruturado, com fonte/ano/unidade ou marca de "regra fictícia de gameplay" | pendente |
| 4 | Etapa 2 Identidade (nome, logotipo, cores, pré-visualização) | pendente |
| 5 | Etapa 3 Capital e regras, Etapa 4 Revisão, criar campanha (zero funcionários) e salvar | pendente |
| 6 | Carregar/Continuar de verdade; marca da empresa na HUD; responsividade e Android | pendente |

## Fora do alcance da parte 1 (declarado)
- "Nova Empresa" ainda não abre o assistente: mostra aviso e a demonstração técnica.
- "Carregar Jogo" e "Continuar" só têm o que mostrar depois que existir campanha salva (partes 5 e 6).
- Opções: só qualidade gráfica e reduzir movimento; áudio, idioma e controles ainda não existem.

## Parte 2 (v0.6.0): assistente e etapa 1
- `domain/setup/wizard_state.gd`: estado temporário, validade por etapa, voltar sem perder escolhas, toque no indicador só em etapas liberadas.
- `domain/setup/country_catalog.gd` + `infrastructure/world/world_data_loader.gd`: leem e validam `data/world/countries.json` (esquema 1).
- `presentation/menu/new_company_wizard.gd`, `wizard_step_item.gd`, `wizard_step_location.gd`: tela no estilo da referência (etapas à esquerda, Voltar/Próximo).
- **Dados provisórios:** 14 países e 26 regiões com 8 indicadores, todos marcados como regras de gameplay fictícias; a interface mostra o aviso.
- Etapas 2 a 4 mostram um aviso honesto até serem construídas (partes 3 a 5). Falta ainda o mapa-múndi da referência (precisa de arte).
- "Abrir a demonstração 3D" passou da tela Nova Empresa para o Tutorial.

## Bandeiras (v0.7.0)
`presentation/menu/flag_painter.gd` desenha as bandeiras por código (formas originais, sem imagens de terceiros) numa grade 3:2 de 30×20, com os detalhes de cada uma:
EUA (13 listras, cantão de 7 listras, 50 estrelas em 9 fileiras de 6/5), China (estrela grande e quatro pequenas voltadas para ela), Brasil (losango, globo com 27 estrelas e faixa branca), Canadá (folha de bordo), Chile, Alemanha, Reino Unido (cruzes de São Jorge, Santo André e São Patrício), França, Irlanda, Japão, Coreia do Sul (taegeuk e 4 trigramas), Singapura (crescente e 5 estrelas), Índia (chakra com 24 raios), Austrália (Union Jack, estrela de 7 pontas, Cruzeiro do Sul) e África do Sul (Y, triângulos dourado e preto).
`FlagView` mostra a bandeira com moldura; a etapa 1 do assistente usa a bandeira na lista de países e no cabeçalho do país. Testes em `tests/unit/test_flags.gd`.
Limite: as bandeiras são aproximações vetoriais; os textos (por exemplo "Ordem e Progresso") não são desenhados.

## Fachada e fundo do menu (v0.8.0)
- **Luz de fim de tarde só no menu** (`VisualDemo.golden`): sol baixo e quente, céu em degradê, névoa alaranjada. A demonstração e a HUD seguem com luz de dia.
- **Marca na fachada** (`Building._brand`): volume grafite à direita da entrada com o cubo isométrico dourado (`_cube_logo`, três losangos), friso luminoso no piso, e monólito "EmpireCraft Studios" na praça (texto em `Label3D`, fonte padrão do Godot — ainda não há fonte própria no repositório).
- **Aletas verticais claras** no andar de cima (ritmo de fachada) e material `charcoal` (especular baixo, não reflete o céu alaranjado).
- **Câmera do menu** mais baixa e frontal, com o prédio à direita do painel de botões.
- Limites: sem arte fotográfica; o realismo da referência depende de modelos/texturas de terceiros (aguardando arquivos CC0). Visual conferido só em captura de tela.

## v0.9.0 — Fundação da empresa, rolagem por toque e época inicial

**Rolagem só por toque.** Nenhuma tela mostra barra de rolagem: `TouchScroll.apply()` esconde a barra, desliga a horizontal e
usa uma zona morta de 14 px para o toque simples continuar sendo clique. Vale para o assistente, os departamentos, as
configurações e o menu. Um teste confere que toda rolagem do assistente é assim.

**Assistente completo (4 etapas).** Identidade (dono, empresa 2–32 letras, slogan, 24 logotipos desenhados por código em 6
categorias, 10 cores, prévia), Capital e regras (época, capital, dificuldade, regras da região) e Revisão. "Fundar empresa"
cria a campanha com **zero funcionários**, grava em `SaveManager` e abre a sede. Menu: Continuar e Carregar reabrem o save.
A dificuldade fica registrada, mas ainda não altera a economia (a tela avisa).

**Época inicial.** O jogador escolhe 2013 ou 2020; o ano vira `start_year` da campanha e vai para o save (`era_id`).
`data/tech/techs.json` tem 48 tecnologias em 8 categorias, cada uma com um ano de referência de jogo (não são dados oficiais).
Regras (`TechAvailability`): até o ano da tecnologia ela está disponível; antes, está travada, a menos que a eficiência de
pesquisa permita antecipar (cada 20% = 1 ano, até 5 anos; cada ano adiantado soma 35% ao custo e ao tempo).
`ResearchEfficiency` = 60% qualidade da equipe + 40% condições de trabalho. **Hoje é 0**: não há funcionários nem sistema de
condições de trabalho; a interface mostra isso. Os pontos de ligação são `employees[].skill` e o parâmetro `conditions`.
A árvore tecnológica visual (referência de Pesquisa e Desenvolvimento) fica para a próxima etapa.

## v0.10.0 — Contratação (RH)

A empresa fundada começa só com o jogador. Em **Equipe › Contratação e demissão** aparecem 8 candidatos por mês, gerados de
forma determinística (`CandidatePool`: semente da campanha + mês; nada disso é guardado no save). Cada um tem papel, habilidade
(0 a 1), salário mensal (`base do papel x (0,7 + 0,9 x habilidade)`) e aparência. Regras (`HrRules`, provisórias): taxa de
contratação = 1 salário; rescisão = 1 salário; folha paga todo dia 1 do mês (só campanha fundada); limite = postos de trabalho
da sede (48 mesas); o contratado ocupa a menor mesa livre (`seat`) e aparece sentado na cena 3D; demitir exige dois toques.
A eficiência de pesquisa agora usa a equipe: qualidade (habilidade x peso do papel) x tamanho (meta de 6 pesquisadores
equivalentes). Condições de trabalho continuam sem sistema (valem 0). `MoneyText` é o formatador de dinheiro do domínio;
`HudFormat.usd` delega para ele. Pendente: bolinhas de progresso, sons, horário de trabalho, treinamento e satisfação.
