# Auditoria técnica — versão 0.21.0

**Repositório:** `guilherme814/empirecraft-tycoon`  
**Branch-base examinada:** `main`  
**Commit-base:** `b4297870bacc6f4053a043fc326d7dd58fdb0ab4`  
**Engine configurada:** Godot 4.2.1 / GL Compatibility  
**Escopo:** leitura estática do código e dos testes existentes. Não foi executado o editor Godot nesta sessão; portanto, nenhuma observação abaixo deve ser interpretada como resultado de teste runtime.

## O que já está implementado

- Arquitetura de simulação em `src/core`, separada da UI e dos nós visuais.
- UI construída por código e páginas independentes.
- Escritório e loja 3D em SubViewport, com perfis gráficos e cenas dedicadas.
- Estúdio de produto, modelo paramétrico e visualização explodida.
- Catálogo Asset Forge com validação, licença, hash, manifesto e fallback procedural.
- Testes dedicados de simulação, save, UI, screenshots e assets.
- Lojas com prateleiras, seleção de produtos e reposição automática (v0.21).

## Achados e decisões

### A1 — Aba “Minhas lojas” misturava resumo com formulário de abertura
**Severidade:** média / UX.  
**Evidência:** `StoresPage.rebuild()` sempre continuava a construir o formulário após `_tabs_and_countries()`; o `return` existente encerrava apenas a função auxiliar. Assim, a aba de resumo de lojas também podia mostrar controles da abertura de uma nova loja.  
**Ação nesta branch:** adicionar saída antecipada no modo “Minhas lojas” sem loja selecionada, manter uma prévia 3D da primeira loja e permitir que o cartão de país abra a gestão.  
**Validação pendente:** UI smoke e captura real no Godot.

### A2 — Clientes e vendas visuais não são a fonte da economia
**Severidade:** alta / integridade de apresentação.  
**Evidência:** comentário de `StoreScene` define a cena como visual; o núcleo econômico permanece em `src/core/Stores.gd`. A animação de cliente escolhe aleatoriamente se compra e cria pop-up de preço usando os dados da miniatura.  
**Risco:** o jogador pode interpretar o pop-up como uma transação real, embora a animação seja independente da simulação.  
**Ação recomendada:** criar um contrato de eventos de apresentação alimentado pelo resultado real da simulação. A cena visual consome eventos; nunca calcula receita, estoque ou vendas. Até isso existir, o texto e o efeito devem ser tratados como demonstração visual, sem afirmar faturamento real.

### A3 — Documentação principal estava defasada
**Severidade:** baixa / manutenção.  
**Evidência:** o README ainda declarava v0.19 enquanto `project.godot`, `Rules.gd` e o preset Android indicavam v0.21.  
**Ação nesta branch:** atualizar o estado para v0.21 e apontar para este roteiro e para a auditoria.

### A4 — Capturas e testes visuais já existem, mas precisam entrar no processo de aceite
**Severidade:** média / qualidade.  
**Evidência:** existem cenas/scripts de captura para páginas, escritório, lojas e dispositivos (`tests/PageShots`, `OfficeShots`, `StoreShots`, `DeviceShots`, `Screenshots`). O workflow principal executa testes de simulação e UI smoke, mas não apresenta uma etapa explícita de comparação visual de capturas.  
**Ação recomendada:** usar as capturas como checklist de revisão por fase; adicionar automação de screenshot apenas depois de confirmar determinismo, resolução e ausência de flakiness.

### A5 — Performance precisa ser medida nas cenas 3D reais
**Severidade:** média / Android.  
**Evidência:** `OfficeScene` e `StoreScene` constroem cenários 3D em runtime; há perfis Eco/Balanceado/Alto e decisões de MSAA/sombras. Isso é positivo, mas não prova desempenho em aparelhos físicos.  
**Ação recomendada:** medir frame time p95, draw calls, memória e temperatura nas cenas de maior custo. Não remover detalhes ou reduzir qualidade sem identificar gargalo no Profiler.

### A6 — Estatísticas de hardware ainda têm lacunas documentadas
**Severidade:** média / profundidade de gameplay.  
**Evidência:** `docs/HARDWARE_MODULAR.md` já identifica como pendentes temperatura sustentada, peso, autonomia visível, RAM/armazenamento como peças próprias, conectividade e comparação de configurações.  
**Ação recomendada:** implementar atributos derivados de forma centralizada e explicar a contribuição de cada componente; não duplicar fórmulas na UI ou no modelo 3D.

## Mudanças realizadas nesta branch

- Corrigido o fluxo da aba “Minhas lojas” para não misturar o formulário de abertura com a visão de gestão quando nenhuma loja está selecionada.
- Mantida a prévia 3D de uma loja existente nessa aba.
- Atualizado o README para refletir a versão 0.21 e apontar para o roteiro.
- Criado roteiro de polimento por fases com critérios de aceite e ferramentas Godot.

## Verificações ainda necessárias

- [ ] Godot 4.2.1: importação limpa em duas passagens.
- [ ] `tests/run_tests.gd`: simulação.
- [ ] `tests/UISmoke.tscn`: interface.
- [ ] Testes de prateleira e ciclo visual de clientes.
- [ ] Testes Python do Asset Forge e validação do catálogo.
- [ ] Capturas antes/depois de Dashboard, Escritório, Loja, Estúdio e Visualizador.
- [ ] APK instalado em Android físico; testar save novo e save anterior.
- [ ] Medição de frame time, memória e temperatura.

## Conclusão

A base está mais madura do que um protótipo: há sistemas de jogo, cenas 3D, pipeline de assets e testes. O próximo salto de qualidade não depende de trocar de engine ou recomeçar. Depende de integrar melhor os dados reais à apresentação, uniformizar a interface, expandir hardware com consequências verificáveis e criar um ciclo de validação visual/performance no Godot e em Android físico.
