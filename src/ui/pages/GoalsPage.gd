extends Page
## Conquistas: todos os objetivos da empresa, com progresso. (A 1C acrescenta recompensas.)

var _body: VBoxContainer

func build() -> void:
	var sc := UI.scroll()
	add_child(sc)
	_body = UI.vbox(14)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_body)

func signature() -> String:
	var parts: Array = []
	for o in Objectives.all(company):
		parts.append("%s%d" % [o.id, int(float(o.progress) * 50.0)])
	return str(parts)

func rebuild() -> void:
	UI.clear(_body)
	var c := company
	var all := Objectives.all(c)
	var head := UI.hbox(14)
	head.add_child(UI.label("Conquistas", 36, Palette.TEXT))
	head.add_child(UI.spacer())
	head.add_child(UI.label("%d de %d cumpridas" % [Objectives.done_count(c), all.size()], 28, Palette.GOOD))
	_body.add_child(head)
	_body.add_child(UI.bar(float(Objectives.done_count(c)) / float(maxi(all.size(), 1)), Palette.GOOD, 14))
	for o in all:
		var card := UI.card(Color(0.06, 0.1, 0.18, 0.9), 16)
		var v := UI.vbox(8)
		card.add_child(v)
		var line := UI.hbox(12)
		var done: bool = bool(o.done)
		line.add_child(UI.icon("check" if done else "trophy", 34, Palette.GOOD if done else Palette.MUTED))
		line.add_child(UI.label(str(o.title), 28, Palette.TEXT if done else Palette.TEXT))
		line.add_child(UI.spacer())
		line.add_child(UI.label(str(o.text), 24, Palette.GOOD if done else Palette.MUTED))
		v.add_child(line)
		v.add_child(UI.bar(float(o.progress), Palette.GOOD if done else Palette.ACCENT, 10))
		_body.add_child(card)
