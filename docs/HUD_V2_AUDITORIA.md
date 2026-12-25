# HUD v2.0 — Auditoria (etapa 1)

Estado medido na v0.2.0 (commit `f0bc76d`), em código e no vídeo de teste do jogador.

## Problemas encontrados
1. **Navegação duplicada:** a coluna lateral de 9 ícones repete os 8 departamentos da barra inferior (mais "Visão geral").
2. **Três lugares para o mesmo departamento:** painel esquerdo de resumo, janela central com seções e painel direito de contexto.
   Cada um tem organização própria; a janela central cobre o cenário 3D.
3. **Sem histórico:** o botão "‹" da janela só fecha; não volta à subcategoria anterior.
4. **Sem memória:** reabrir um departamento sempre volta à primeira seção.
5. **Marca errada:** a barra superior mostra o nome do jogo, não o da empresa do jogador.
6. **Hambúrguer sem função útil:** só expande os rótulos da coluna de ícones.
7. **Mobile:** em tela compacta a janela central ocupa quase toda a área e os painéis laterais competem entre si.

## Funcionalidades (v0.2.0)
| Área | Estado |
|---|---|
| Barra superior (tempo, data, saldo, ações, P&D, equipe, avisos, configurações) | implementada, dados reais |
| Barra inferior com 8 departamentos | implementada |
| Seleção por toque no 3D (funcionário, mesa, prédio) | implementada |
| Subnavegação por departamento | parcial (lista de seções, sem histórico) |
| Conteúdo das seções | só Sede, Equipe (lista), Tecnologia, Finanças (saldo); o resto mostra aviso "ainda não implementado" |
| Contratar/demitir, salários, férias, produtos, lojas, fábricas, mercado, economia | **ausente** — os sistemas não existem no remake |
| Modo construção | ausente |
| Gavetas deslizantes | ausente |

Botões sem função: nenhum (todos agem); seções sem sistema mostram aviso explícito em vez de número falso.

## Plano
- **Parte 1 (esta):** navegação única (barra inferior), painel de departamento padrão acoplado à esquerda com subnavegação,
  histórico/voltar, memória da seção, marca da empresa, exclusão mútua dos painéis, gaveta no modo compacto.
- **Parte 2:** sistemas reais (RH com contratar/demitir, economia, produtos…) e ligação com a HUD.
- **Parte 3:** modo construção com interface própria.
