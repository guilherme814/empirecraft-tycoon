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

## Toque e rolagem (regra de navegação)

Não existem barras de rolagem: tudo rola com o dedo. Para isso funcionar em uma lista feita de botões:

- Toda `ScrollContainer` passa por `TouchScroll.apply()`. Ele rola por conta própria (com inércia) e não depende de o sistema se declarar "touchscreen".
- Botão, linha, cartão e bolinha dentro de uma rolagem usam `mouse_filter = PASS` e **não** chamam `accept_event()` no toque inicial. Um filtro `STOP` engole o toque e a lista nunca rola quando o dedo começa em cima do botão.
- O clique só vale se o dedo não andou mais que `TapSlop.DISTANCE`. Passou disso, é arraste: o botão cancela o clique e tira o realce.
- `PanelContainer` tem filtro `STOP` por padrão. Card não interativo dentro de rolagem precisa de `PASS` explícito.
- `tests/touch/` injeta toques reais e audita a árvore (`TouchRig.scroll_blockers`). Qualquer controle novo que bloqueie o arraste faz o CI falhar.
