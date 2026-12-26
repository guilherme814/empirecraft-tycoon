# Diretrizes de UI/UX — EmpireCraft Tycoon

## Identidade visual
- Interface de gestão premium, limpa e discreta.
- Liquid Glass com transparência controlada e tonalidades verde/azul.
- Contraste suficiente para leitura sobre cenas 3D claras e escuras.
- Ícones coerentes, reconhecíveis e acompanhados de rótulos quando necessário.
- Evitar decoração, métricas técnicas e indicadores que não ajudem a jogar.
- Não exibir FPS, diagnóstico ou estatísticas de desenvolvimento na HUD normal.

## Estrutura de navegação
Categorias principais previstas:
1. Sede
2. Equipe
3. Produtos
4. Tecnologia
5. Produção
6. Lojas
7. Mercado
8. Finanças
9. Mais (para funções secundárias, configurações e conquistas)

A lista acima é a organização de produto desejada; a implementação deve primeiro auditar o que já existe.

## Princípios de interação
- Evitar barra horizontal que exija arrastar para descobrir categorias.
- Acesso direto às categorias principais por alvos de toque visíveis.
- Subcategorias apresentadas em painel contextual com hierarquia clara.
- Conteúdo denso deve abrir uma tela/painel dedicado, sem empilhar janelas.
- Manter contexto ao voltar: categoria, filtros, seleção e posição de rolagem quando apropriado.
- Fechar painéis com botão explícito e gesto consistente; não depender apenas de gesto.
- Distinguir claramente toque na HUD de arrasto/zoom da câmera 3D.
- Não usar hover como única forma de revelar informação.
- Confirmar ações destrutivas ou financeiramente relevantes.

## Responsividade
- Projetar para toque, não reduzir uma HUD desktop.
- Alvos de toque confortáveis; como referência, 44–48 dp ou mais quando possível.
- Respeitar recortes, barras do sistema e áreas seguras.
- Em paisagem: preservar área útil do cenário 3D; navegação compacta e painéis laterais/contextuais.
- Em retrato: reorganizar em layout vertical, com navegação inferior compacta e painéis de tela cheia quando necessário.
- Evitar texto minúsculo, controles próximos e conteúdo escondido pelo teclado virtual.
- Validar diferentes proporções, escalas de UI e resoluções.

## Desempenho e acessibilidade
- Animações curtas e leves, com opção de reduzir movimento quando apropriado.
- Evitar blur excessivo e transparência que reduza contraste.
- Não recriar todos os painéis a cada troca de aba se puder reutilizar componentes.
- Estados de carregamento, vazio, erro e sucesso devem ser claros.
- Navegação deve funcionar por toque e mouse; teclado/controle quando suportado.

## Critérios de aceitação para cada módulo
- Todas as ações visíveis funcionam e estão conectadas aos sistemas reais.
- Nenhuma opção essencial fica escondida atrás de rolagem horizontal.
- O jogador consegue identificar onde está e como voltar.
- A HUD não bloqueia controles de câmera fora das áreas interativas.
- Textos e botões são legíveis nas resoluções-alvo.
- Capturas de paisagem e retrato são anexadas quando aplicável.
- Testes existentes continuam passando; regressões são documentadas.
