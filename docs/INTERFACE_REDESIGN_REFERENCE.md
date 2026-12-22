# Redesign da interface — referência visual

## Direção visual

A imagem enviada define a direção visual da tela principal do EmpireCraft Tycoon:
- escritório 3D como foco visual central;
- HUD superior com identidade da empresa, nível, reputação, caixa, pesquisa, clientes, data e velocidade;
- navegação lateral com os módulos principais;
- cartões translúcidos de mercado, objetivos e operações à direita;
- painel do projeto atual e ações de criação/prototipagem no rodapé;
- faixa de notícias econômicas na base.

## Regras de implementação

- Preservar a simulação e os dados reais da classe Company.
- Não inserir valores fixos para dinheiro, clientes, reputação, receita ou progresso.
- Preservar os sinais Game.changed, Game.ticked e Game.ui_request.
- Preservar o suporte a toque e alvos grandes no Android.
- A interface deve adaptar o cabeçalho e as colunas em larguras menores.
- A cena do escritório 3D e o modo alternativo de BuildingArt devem continuar funcionando.
- Não modificar saves ou estruturas de dados persistidos por mudanças puramente visuais.

## Primeira etapa

1. Compactar o cabeçalho e reorganizar os indicadores da empresa.
2. Harmonizar cartões, espaçamento e ações da tela Escritório.
3. Rodar o workflow de testes headless e APK antes de integrar em main.

## Limitações desta etapa

A referência mostra um edifício isométrico ilustrado, enquanto o jogo contém as cenas OfficeScene e BuildingArt geradas em 3D. A primeira etapa mantém os renderizadores existentes; não substitui o prédio por uma imagem estática nem altera seu pipeline de assets.
