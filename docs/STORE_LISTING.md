# Ficha da loja (Google Play) — rascunho

## Nome
Device Empire

## Descrição curta (até 80 caracteres)
- PT-BR: Construa um império de tecnologia: projete celulares, notebooks e consoles.
- EN: Build a tech empire: design phones, laptops and consoles.

## Descrição completa (PT-BR)
Comece numa garagem e transforme sua empresa numa gigante da tecnologia.

• Estúdio de design 3D: personalize formato, câmeras, botões, telas, cores e logotipo de cada aparelho.
• Contrate e treine uma equipe que trabalha num escritório 3D vivo.
• Pesquise melhorias, projete chips e crie o seu próprio sistema operacional.
• Gerencie estoque, fabricantes e a sua própria fábrica.
• Abra lojas em 14 países e acompanhe o resultado de cada uma.
• Enfrente concorrentes que reagem aos seus lançamentos: guerra de preços, contra-ataques e recalls.
• Negocie ações na bolsa, faça campanhas de marketing e conquiste fãs.
• Modo sandbox com dinheiro e pesquisa infinitos para criar sem limites.

Funciona offline. Sem anúncios, sem compras, sem coleta de dados.

## Full description (EN)
Start in a garage and grow your company into a tech giant: design devices in a 3D studio, hire and train a team, research new technology, manage stock and factories, open stores in 14 countries and outsmart rivals that react to your launches. Offline, no ads, no data collection.

## Categoria e classificação
- Categoria: Simulação
- Classificação indicativa sugerida: Livre (sem violência, sem apostas com dinheiro real, sem compras)
- Declaração de dados (Data safety): nenhum dado coletado ou compartilhado

## Material gráfico a preparar
- Ícone 512x512 (usar o ícone do app)
- Gráfico de recursos 1024x500
- 4 a 8 capturas de tela na horizontal (usar tests/Screenshots.tscn e PageShots)
- Política de privacidade: https://github.com/guilherme814/empirecraft-tycoon/blob/main/docs/PRIVACY.md


## Operação comercial e estoque físico

Cada loja possui estoque próprio. O sistema transfere unidades do estoque central para manter aproximadamente sete dias de cobertura de demanda estimada. As vendas consomem o estoque da loja e continuam registradas na receita e no custo das vendas da empresa. O estoque transferido não é contado duas vezes: a reposição automática considera também as unidades distribuídas nas lojas.

Layouts:
- Aberto: circulação equilibrada.
- Galeria: experiência e circulação orientadas à exposição.
- Experiência: maior experiência de compra, com fluxo mais concentrado.

Serviços:
- Assistência técnica: aumenta a lealdade dos clientes e tem custo mensal.
- Troca de aparelho: amplia as vendas da loja.
- Café e lounge: melhora a experiência.
- Eventos de lançamento: exige selecionar um produto em destaque para aumentar sua consciência de marca no fechamento mensal.

O resultado operacional mensal de cada loja considera receita, custo dos produtos vendidos, aluguel, salários e serviços. Estoque remanescente retorna ao centro de distribuição ao fechar uma loja; produtos retirados de linha também são recolhidos antes da liquidação.


O resultado líquido exibido por loja também desconta comissões comerciais, além do custo médio dos produtos vendidos e das despesas fixas/serviços. A reposição automática soma estoque central, estoque distribuído e pedidos em produção para não encomendar unidades que já estão nas filiais.

A aba Lojas permite selecionar o produto em destaque, alternar serviços e escolher layout tanto na abertura quanto na reforma. Alterar fachada ou layout exige CAPEX de reforma; validações são feitas antes de qualquer cobrança.

A prévia 3D também reflete o layout escolhido e os serviços instalados: áreas de demonstração e elementos visuais para assistência, troca, lounge e eventos.

A página da loja também apresenta previsão mensal de receita e resultado líquido. A estimativa considera demanda local, mix de produtos, preço, custo médio, comissões, layout, serviços e despesas mensais. A prévia 3D mostra as áreas correspondentes ao layout e aos serviços escolhidos.

O sistema de varejo foi ampliado na atualização industrial 0.22: estoques locais, abastecimento e rentabilidade por filial são simulados diariamente/mensalmente, sem depender de conexão externa.

Cada loja mantém custo médio próprio para seu estoque. Transferências, vendas, fechamento e recolhimento de produtos preservam o custo médio ponderado, evitando que alterações posteriores no custo do estoque central reescrevam retroativamente o custo das unidades já distribuídas.

A rentabilidade por país usa o último mês fechado quando há histórico; antes do primeiro fechamento, usa a previsão operacional. Assim, lojas com vendas nulas também aparecem com seu resultado negativo real após o fechamento mensal.

As vendas do varejo são expostas separadamente nos indicadores de mercado por categoria e também entram na projeção diária de resultado da empresa, sem serem confundidas com a participação do canal nacional.

O relatório de mercado por categoria separa vendas do canal nacional e vendas de lojas próprias. A projeção diária de resultado da empresa soma a média de vendas dos dois canais.
