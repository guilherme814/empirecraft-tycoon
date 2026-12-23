# Política de assets

Direção visual oficial: **realista com leve estilização (semi-realista)**. Sem aparência cartunesca ou low-poly.

## Regras
1. Prioridade: conteúdo **original** gerado por código, depois assets gratuitos com uso comercial permitido (CC0 de preferência).
2. **Licença desconhecida = bloqueado.** Também NC, ND, SA, GPL e propriedades proprietárias sem redistribuição.
3. Todo asset de terceiros precisa, antes de entrar no projeto: autor, link da página de origem, licença, data, confirmação de uso comercial e redistribuição, e cópia do texto da licença em `assets/licenses/`.
4. **Asset pago**: apresentar preço, link e finalidade ao usuário e esperar autorização.
5. Formato preferido: GLB/glTF (sem Draco/meshopt). Texturas PBR em PNG/WebP, máx. 1024 px para mobile.
6. O repositório é público: só entra o que pode ser redistribuído.

## Fluxo
1. Avaliar a fonte em `assets/catalog/sources.json`.
2. Baixar manualmente (usuário) e enviar com o link da página de origem.
3. Registrar em `assets/licenses/registry.json`.
4. `python3 -I tools/assets/validate_registry.py` (roda no CI) precisa passar.

## Estado atual
Nenhum asset de terceiros incluído. Todo o conteúdo da demonstração é procedural (licença `Original`).
