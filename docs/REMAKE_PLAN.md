# Plano do remake

Fonte: documentos de referência do remake (visual, ferramentas/assets, interface/HUD, pacotes 3D) enviados pelo responsável do projeto.
Este arquivo é a versão em vigor do plano. Substitui, onde houver conflito, o `REMAKE_RESET_PLAN.md`.

## Decisão
Reconstrução completa, do zero. **Não** se reaproveita interface, cenas, scripts, modelos nem sistemas do jogo antigo — incluindo a economia, que será reescrita com arquitetura própria. Reutilizar qualquer parte do original só após decisão explícita, caso a caso.

## Preservação
- `main` guarda o jogo original e não é modificada durante o remake.
- Toda limpeza e todo desenvolvimento novo acontecem em `remake/visual-foundation-2026`.

## Referências visuais
1. **Partida:** escritório 3D em corte/isométrico de vários andares, painéis de gestão e indicadores em tempo real. Barra superior (nível, reputação, empresa, pesquisa, caixa, fãs, energia, atalhos e velocidade), menu lateral (Escritório, Desenvolver, Lojas, Pesquisa & P&D, Finanças & Mercado, Marketing, Equipe/RH, Fábrica/Produção, Conquistas), painel direito (mercado e rendimento, objetivos, operações), rodapé (projeto atual, ações rápidas e notícias).
2. **Menu inicial:** sede corporativa moderna ao fundo; marca "EmpireCraft Tycoon" à esquerda; botões Nova Empresa, Carregar Jogo, Continuar, Opções, Tutorial, Sair; cartão de perfil no canto superior direito.

Arte: azul-marinho/grafite na interface; ciano para seleção e progresso; verde para lucro; dourado, com moderação, para marca e conquistas. Referência de experiência, não cópia literal de nenhum outro jogo.

## Fases
0. **Fundação** (esta): limpar a branch, fixar a Godot, estrutura, convenções, CI e testes mínimos.
1. **Identidade e menu:** menu principal, perfil, navegação, opções, fluxo de nova empresa/carregar/continuar.
2. **Núcleo jogável:** estado de campanha, relógio, empresa, dinheiro, salvamento, primeiro ciclo de gestão.
3. **Escritório 3D:** ambiente modular, câmera, seleção, salas, móveis, iluminação, personagens básicos.
4. **Gestão empresarial:** equipe, pesquisa, desenvolvimento de dispositivos, produção, lojas, marketing, finanças.
5. **Mercado e IA:** concorrentes, demanda, preços, reputação, vendas, eventos dinâmicos.
6. **Polimento:** animações, áudio, efeitos, tutoriais, acessibilidade, otimização, compatibilidade, testes completos.

**Ordem de trabalho combinada:** primeiro uma demonstração visual de alta qualidade (modelos de escritório, móveis, computadores, fachada, iluminação e personagens); depois laboratórios, fábricas e lojas. O HUD é implementado e aprovado antes do escritório 3D definitivo.

## Regras de controle
- Cada fase termina com testes e uma demonstração executável antes de avançar.
- Começar por uma fatia vertical jogável e estável; expandir conteúdo depois.
- Um único estilo visual para personagens, mobiliário e objetos; sem misturar low-poly estilizado com realismo na mesma cena.
- Assets de terceiros: só gratuitos ou autorizados; compra só com aprovação do responsável. Origem, autor, licença e data registrados em `assets/licenses/` antes de entrar no jogo. GLB/glTF como formato padrão. Modelos exclusivos para os elementos icônicos da marca.

## Ferramentas previstas
Godot 4.8 (motor), Blender (modelagem/animação, exportação GLB), Krita (texturas 2D, ícones), Material Maker (materiais PBR procedurais), Audacity (áudio). Bibliotecas candidatas: Poly Haven, ambientCG, Kenney, Quaternius, KayKit (verificar a licença de cada pacote antes de usar).
