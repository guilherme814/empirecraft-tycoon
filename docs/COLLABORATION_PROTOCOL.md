# Protocolo de colaboração — EmpireCraft Tycoon

## Objetivo
Organizar o trabalho entre o responsável pelo projeto, ChatGPT e Claude sem duplicar implementação nem sobrescrever sistemas existentes.

## Fonte da verdade
- O GitHub é a fonte da verdade para código, documentação, decisões e histórico.
- A branch `main` é protegida por processo: não desenvolver diretamente nela e não integrar mudanças sem revisão/aprovação do responsável.
- Cada tarefa deve ter uma branch própria, criada a partir da base indicada na tarefa.
- Pull Requests devem ser pequenos, focados e acompanhados de evidências.

## Papéis
### ChatGPT — direção visual, produto e revisão
- Transformar objetivos em especificações funcionais e visuais.
- Definir fluxos, hierarquia, responsividade, estados e critérios de aceitação.
- Produzir referências visuais e analisar capturas, vídeos, relatórios e diffs enviados.
- Identificar inconsistências e preparar solicitações de correção.
- Não afirmar que código foi implementado ou testado sem evidência do GitHub/build.

### Claude — engenharia e implementação
- Inspecionar o estado atual do repositório antes de editar.
- Implementar a especificação no Godot e integrar com sistemas existentes.
- Preservar mecânicas e dados já funcionais.
- Executar testes e builds disponíveis, corrigir falhas e registrar limitações.
- Publicar branch/PR, capturas e relatório reproduzível.

### Responsável pelo projeto
- Decide prioridades, aprova mudanças de escopo e autoriza merges/releases.
- Testa em aparelhos físicos quando necessário.
- Compartilha com ChatGPT as capturas, logs e links do trabalho de Claude.

## Ciclo de trabalho
1. Abrir uma tarefa com objetivo, escopo, base de código e critérios de aceitação.
2. ChatGPT prepara/atualiza a especificação em `docs/specs/` ou no documento de módulo.
3. Claude confirma entendimento, inspeciona dependências e identifica riscos antes de implementar.
4. Claude cria branch `feat/<tema>` ou `fix/<tema>` a partir da base acordada.
5. Implementa apenas o escopo aprovado; não faz refatorações amplas não solicitadas.
6. Executa testes automatizados, importação Godot, smoke tests e exportação quando disponíveis.
7. Abre Pull Request com arquivos, testes, limitações, screenshots e build/artifact.
8. ChatGPT revisa especificação, evidências e capturas fornecidas; registra feedback concreto.
9. Claude aplica correções em commits adicionais.
10. O responsável aprova e integra o PR. Nunca fazer merge automaticamente só porque os testes passaram.

## Contrato de entrega
Todo PR deve informar:
- O que mudou e por quê.
- Sistemas existentes reutilizados.
- Arquivos e cenas alterados.
- Testes executados, comandos e resultados reais.
- Plataforma/resolução testada.
- Capturas antes/depois quando houver UI.
- APK/artefato e link quando gerado.
- Bugs conhecidos e itens não testados.
- Riscos de regressão e plano de rollback.

## Regras de segurança
- Não apagar, renomear ou substituir sistemas existentes sem justificativa e aprovação.
- Não alterar identificador Android, estrutura de saves ou formatos persistidos sem migração e plano de compatibilidade.
- Não adicionar assets sem registrar origem, licença e SHA-256.
- Não declarar compatibilidade mobile com base apenas em editor/PC; diferenciar teste automatizado, emulador e aparelho físico.
- Não colocar dados sensíveis ou credenciais no repositório.
- Não usar assets pagos sem autorização explícita.
- Não integrar PRs conflitantes sem resolver e validar os conflitos.

## Comunicação entre ferramentas
ChatGPT e Claude não compartilham automaticamente o contexto desta conversa. A troca deve ocorrer por documentos, issues, PRs, commits, relatórios e capturas no GitHub, ou por mensagens que o responsável encaminhar. Atualizar documentação não significa que o outro agente foi notificado automaticamente.

## Convenção de nomes
- Branches: `feat/<tema>`, `fix/<tema>`, `ui/<tema>`, `docs/<tema>`.
- Commits: `feat:`, `fix:`, `ui:`, `docs:`, `test:`, `perf:`.
- Specs: `docs/specs/<modulo>.md`.
