# Studio de Smartphone

Fonte: `EmpireCraft_Smartphone_Studio_Especificacao.pdf` e a imagem de referência "Criação de Smartphone".
Princípio do PDF: toda escolha tem consequência mensurável e explicável.

## Partes

| Parte | Conteúdo | Estado |
|---|---|---|
| 1 | Base P0: catálogo, compatibilidade, notas, custo e margem, rascunhos salvos | feita (v0.11.0) |
| 2 | Interface do Studio (configuração, resumo, pontuação, custos, etapas) | pendente |
| 3 | Prévia 3D do aparelho (frente, traseira, lateral, explodida, interna; cores e materiais) | pendente |
| 4 | Protótipos e testes (benchmark, temperatura, autonomia, câmeras, resistência, qualidade, compatibilidade) e as 7 etapas | pendente |
| 5 | Mercado e segmentos, famílias (Lite/Pro/Ultra), comparador, histórico de decisões | pendente; a economia é do ChatGPT, aqui só se definem interfaces |

## Arquitetura (parte 1)

- `data/product/smartphone_components.json`: 79 componentes em 18 categorias. Valores **provisórios de gameplay**, não são dados de mercado.
- `domain/product/smartphone_catalog.gd`: lê e valida o catálogo (ids únicos, campos obrigatórios por categoria, tecnologia existente em `techs.json`).
- `domain/product/smartphone_draft.gd`: o projeto do jogador (escolhas, segmento, preço, cor, histórico). Estado de cada componente na época: `available`, `early` (antecipável) ou `locked`.
- `domain/product/smartphone_eval.gd`: avaliação pura e determinística. Entrada: rascunho, catálogo e contexto (ano, eficiência de pesquisa, técnicas). Saída: problemas, notas, estatísticas físicas, custo, preço, margem e P&D.
- `domain/product/draft_book.gd`: salvar, substituir, apagar e listar rascunhos em `CompanyState.drafts` (limite de 30). Rascunho inválido para o catálogo atual é ignorado, nunca apagado do save.
- Save: `drafts` entra em `CompanyFounding.to_save`; saves sem o campo continuam abrindo (versão 1 mantida).

## Regras

Erros (impedem produzir): componente faltando ou travado pela época, modem 5G sem SoC 5G, RAM que o SoC não aceita, tela dobrável fora do formato dobrável, IA sem NPU suficiente, carga sem fio com corpo de alumínio, espessura acima do máximo do formato.
Avisos: tecnologia antecipada, queda de desempenho por calor, peso alto, autonomia curta, prejuízo, margem baixa.

Notas (0 a 100): desempenho, câmeras, bateria, design, inovação, confiabilidade e custo-benefício, mais a nota geral e a nota por perfil (geral, gamer, fotografia, econômico).

Custo unitário completo = componentes + montagem + logística (3%) + qualidade (2%) + garantia (3%).
Margem bruta % = (preço − custo) / preço × 100. Preço sugerido = custo / (1 − margem-alvo do segmento), arredondado para terminar em 9.
Margem-alvo: entrada 25%, intermediário 35%, premium 48%, flagship 55%, gaming 40%.
P&D = 150.000 + Σ custo dos componentes × 1.200 × fator de antecipação.

## Regras de implementação

- Domínio puro: sem Node, sem arquivo, sem autoload, sem depender da interface.
- Nenhuma conta duplicada: a interface só lê o resultado de `SmartphoneEval`.
- Mudar um valor do catálogo exige rodar os testes de `tests/unit/test_smartphone.gd`.
- Dinheiro de lançamento, demanda e vendas pertencem à economia (ChatGPT). O Studio só expõe custo, preço, margem e P&D.

## Parte 2 — Interface do Studio (v0.12.0)

Entrada: Produtos › Criação de produtos › "Abrir Studio de Smartphone". O Studio ocupa o lugar do departamento (um painel por vez) e o botão voltar retorna à seção de origem; o projeto em edição continua ao reabrir.

- **Camadas:** `application/studio_session.gd` guarda o projeto e os comandos (escolher, extras, segmento, preço, cor, nome, salvar, carregar, apagar). `presentation/studio/` só desenha e chama a sessão. Nenhuma conta é refeita na tela.
- **Colunas:** lista de 11 grupos (com selo vermelho quando o grupo tem problema), opções do grupo, pré-visualização com cores e análise (nome, avisos, especificações, pontuação, posicionamento, custos e preço). Embaixo, as 7 etapas com o total de dias estimado (`domain/product/dev_plan.gd`).
- **Peças:** disponíveis, antecipáveis (aviso âmbar com anos e fator de P&D) e travadas (cartão desativado com "Disponível em AAAA"). O cartão desativado não escolhe nada, nem por sinal.
- **Modelos:** Entrada, Intermediário, Premium, Flagship e Gaming montam um projeto só com peças já disponíveis na época. **Simular** explica cada nota e não gasta nada.
- **Telas:** largo (PC), compacto (altura < 760 ou largura < 1100; some a faixa de abas e a legenda) e estreito (largura < 1160; o desenho do celular some e ficam só as cores). Sem barras: tudo rola por toque (`TouchScroll`); botões com pelo menos 48 de altura e cores com 44×44.

Fora desta parte, de propósito:
- **Prévia 3D** (Parte 3): hoje o desenho 2D de frente e traseira é provisório.
- **Iniciar Desenvolvimento** (Parte 4): fica desativado, com o motivo escrito, até existir o sistema de projetos, protótipos e testes.
- **Previsão de mercado:** depende da economia (ChatGPT). A tela diz isso em vez de mostrar números inventados.
- **Tablet, Notebook, Smartwatch e Acessórios:** abas desativadas.
