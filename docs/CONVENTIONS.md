# Convenções

- **Motor:** Godot 4.8 estável, renderizador Compatibility (PC e Android). A versão fica em `project/GODOT_VERSION` e é usada pelo CI.
- **Idioma:** textos de interface em português do Brasil; identificadores em inglês; comentários e documentação em português.
- **GDScript:** tipagem estática obrigatória em código novo; `class_name` só para tipos reutilizados; um arquivo por responsabilidade; funções curtas.
- **Nomes:** arquivos `snake_case.gd`; classes `PascalCase`; constantes `MAIUSCULAS`; sinais no passado (`company_founded`).
- **Commits:** pequenos e descritivos, no imperativo, em português. Um assunto por commit.
- **Testes:** todo sistema novo nasce com teste. `tests/unit/test_*.gd` com `static func run(t)`. O CI importa o projeto (sem `SCRIPT ERROR`) e roda os testes a cada push em `remake/**`.
- **Dados e saves:** esquema versionado; mudança de formato exige migração e teste.
- **Assets:** GLB/glTF; nomes claros; sem duplicatas; originais preservados; licença registrada em `assets/licenses/` antes de integrar. Um estilo visual único.
- **Desempenho:** metas por perfil registradas em `project/` e conferidas por teste de desempenho antes de fechar cada fase.
- **Segurança do repositório:** nunca versionar chaves, keystores ou `.env`.
