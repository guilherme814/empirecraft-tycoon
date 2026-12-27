class_name TouchScroll
extends RefCounted
## Rolagem só por toque: esconde as barras (nada de barra para o jogador "pegar") e deixa o arraste do dedo rolar.
## Toda ScrollContainer da interface passa por aqui, para o comportamento ser o mesmo em todas as telas.

## `vertical`: rola na vertical. A horizontal fica sempre desligada (regra da navegação: sem barras para arrastar).
static func apply(sc: ScrollContainer, vertical: bool = true) -> void:
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if vertical else ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 14   # só vira rolagem depois de arrastar um pouco; um toque simples continua sendo clique
	sc.follow_focus = true
