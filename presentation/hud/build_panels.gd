class_name BuildPanels
extends RefCounted
## Seção "Modo construção" do departamento Sede: explica e abre o modo construção.

static func build_entry(box: VBoxContainer, st: CompanyState, available: bool, on_open: Callable) -> void:
	var l := HudTheme.label("Monte a sede do seu jeito: escolha móveis, plantas e decoração no catálogo, arraste com o dedo até o lugar, gire e confirme. Verde cabe, vermelho não cabe. Tocar num item colocado permite mover, girar, trocar a cor ou vender (devolve parte do valor).", HudTheme.FS_BODY, HudTheme.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(l)
	var b := HudButton.make("building", "Entrar no modo construção", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 64))
	b.name = "EntrarConstrucao"
	b.gold = true
	b.radius = 18
	b.font_size = HudTheme.FS_BODY
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not available
	b.pressed.connect(on_open)
	box.add_child(b)
	box.add_child(HudRow.make("Itens colocados", HudFormat.count(st.build_items.size()), false, 46.0))
	if not available:
		var n := HudTheme.label("O modo construção não está disponível nesta tela.", HudTheme.FS_BODY, HudTheme.AMBER)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(n)
	else:
		var w := HudTheme.label("Os preços e a devolução da venda são regras provisórias de jogo.", HudTheme.FS_SMALL, HudTheme.MUTED)
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(w)
