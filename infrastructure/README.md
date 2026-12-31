# Infraestrutura

Serviços técnicos usados pela aplicação e cenas: saves, configurações, áudio, carregamento de recursos, transporte de atualização e integração com plataforma.

## Regras

- A infraestrutura não implementa regras de economia, mercado, workforce ou IA.
- Saves são versionados e migrados; novas estruturas devem ter teste de ida e volta.
- Segredos e keystores nunca entram no repositório.
- Atualizador valida metadados e integridade; instalação Android deve seguir o instalador do sistema e autorização do usuário.
- Recursos e ativos precisam de licença e origem registradas.
