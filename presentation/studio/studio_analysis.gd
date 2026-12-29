class_name StudioAnalysis
extends VBoxContainer
## Coluna direita do Studio: nome, problemas, especificações, pontuação, posicionamento, custos e preço, previsão.
## Só lê o resultado de SmartphoneEval (StudioSession.ev); nenhuma conta é refeita aqui.

signal segment_picked(id: String)
signal price_requested(price: int)
signal rename_requested(name: String)

var compact: bool = false
var _name_edit: LineEdit
var _state_label: Label
var _dyn: VBoxContainer

## Linha "rótulo ........ valor" que encolhe o texto em vez de cortar.
class Row extends Control:
	var caption: String = ""
	var value: String = ""
	var value_color: Color = HudTheme.TEXT
	func _init(c: String = "", v: String = "", vc: Color = HudTheme.TEXT, h: float = 36.0) -> void:
		caption = c
		value = v
		value_color = vc
		custom_minimum_size = Vector2(0, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var font := get_theme_default_font()
		var fs := HudTheme.FS_SMALL
		var vw := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var vmax := size.x * 0.62
		var vfs := fs
		while vw > vmax and vfs > 11:
			vfs -= 1
			vw = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, vfs).x
		var by := size.y * 0.5 + fs * 0.36
		draw_string(font, Vector2(size.x - vw, by), value, HORIZONTAL_ALIGNMENT_LEFT, vmax, vfs, value_color)
		var cfs := fs
		var cmax := size.x - vw - 10.0
		while font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x > cmax and cfs > 11:
			cfs -= 1
		draw_string(font, Vector2(0, by), caption, HORIZONTAL_ALIGNMENT_LEFT, cmax, cfs, HudTheme.MUTED)
		draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), HudTheme.EDGE_SOFT, 1.0)

## Nota com barra fina embaixo.
class ScoreRow extends Control:
	var caption: String = ""
	var value: float = 0.0
	func _init(c: String = "", v: float = 0.0) -> void:
		caption = c
		value = v
		custom_minimum_size = Vector2(0, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var font := get_theme_default_font()
		var fs := HudTheme.FS_SMALL
		var col := StudioText.score_color(value)
		var t := "%d" % int(round(value))
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(0, 14.0), caption, HORIZONTAL_ALIGNMENT_LEFT, size.x - tw - 8.0, fs, HudTheme.TEXT)
		draw_string(font, Vector2(size.x - tw, 14.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		draw_rect(Rect2(0, size.y - 10.0, size.x, 5.0), Color(1, 1, 1, 0.10))
		draw_rect(Rect2(0, size.y - 10.0, size.x * clampf(value / 100.0, 0.0, 1.0), 5.0), col)

## Anel da nota geral.
class Ring extends Control:
	var value: float = 0.0
	func _init() -> void:
		custom_minimum_size = Vector2(104, 104)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 8.0
		draw_arc(c, r, 0.0, TAU, 56, Color(1, 1, 1, 0.10), 9.0, true)
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(value / 100.0, 0.0, 1.0), 56, StudioText.score_color(value), 9.0, true)
		var font := get_theme_default_font()
		var t := "%d" % int(round(value))
		var fs := int(r * 0.78)
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(c.x - tw * 0.5, c.y + fs * 0.20), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HudTheme.TEXT)
		var u := "/100"
		var us := maxi(11, int(r * 0.30))
		var uw := font.get_string_size(u, HORIZONTAL_ALIGNMENT_LEFT, -1, us).x
		draw_string(font, Vector2(c.x - uw * 0.5, c.y + fs * 0.20 + us + 4.0), u, HORIZONTAL_ALIGNMENT_LEFT, -1, us, HudTheme.MUTED)

func build() -> void:
	add_theme_constant_override("separation", 10)
	var head := PanelContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_PASS   # card dentro de rolagem: o dedo que começa nele precisa poder rolar
	head.add_theme_stylebox_override("panel", HudTheme.chip(16))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	head.add_child(hv)
	_name_edit = LineEdit.new()
	_name_edit.name = "NomeDoProjeto"
	_name_edit.max_length = SmartphoneDraft.NAME_MAX
	_name_edit.custom_minimum_size = Vector2(0, 52)
	_name_edit.add_theme_font_size_override("font_size", HudTheme.FS_TITLE)
	_name_edit.add_theme_color_override("font_color", HudTheme.TEXT)
	_name_edit.add_theme_stylebox_override("normal", HudTheme.chip(12))
	_name_edit.add_theme_stylebox_override("focus", HudTheme.active_box(12))
	_name_edit.placeholder_text = "Nome do projeto"
	_name_edit.text_submitted.connect(func(t: String) -> void:
		rename_requested.emit(t)
		_name_edit.release_focus())
	_name_edit.focus_exited.connect(func() -> void: rename_requested.emit(_name_edit.text))
	hv.add_child(_name_edit)
	_state_label = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	hv.add_child(_state_label)
	add_child(head)
	_dyn = VBoxContainer.new()
	_dyn.add_theme_constant_override("separation", 10)
	add_child(_dyn)

## Confirma o nome digitado (o campo de texto não perde o foco ao tocar nos botões).
func commit_name() -> void:
	rename_requested.emit(_name_edit.text)

func _card(title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS   # card dentro de rolagem: o dedo que começa nele precisa poder rolar
	p.add_theme_stylebox_override("panel", HudTheme.chip(16))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(HudTheme.label(title, HudTheme.FS_BODY, HudTheme.TEXT))
	_dyn.add_child(p)
	return v

func refresh(s: StudioSession) -> void:
	if not _name_edit.has_focus() and _name_edit.text != s.draft.name:
		_name_edit.text = s.draft.name
	_state_label.text = ("Projeto em rascunho · alterações não salvas" if s.dirty else ("Rascunho salvo" if s.draft.id != "" else "Projeto novo · ainda não salvo"))
	_state_label.add_theme_color_override("font_color", HudTheme.AMBER if s.dirty else HudTheme.MUTED)
	for c in _dyn.get_children():
		_dyn.remove_child(c)
		c.queue_free()
	var ev := s.ev
	if not bool(ev.get("complete", false)):
		var v := _card("Projeto incompleto")
		v.add_child(_wrap("Falta escolher componentes para avaliar o projeto.", HudTheme.AMBER))
		return
	_issues(ev)
	_specs(s)
	_scores(ev)
	_segments(s)
	_costs(s)
	_forecast()

func _wrap(text: String, col: Color) -> Label:
	var l := HudTheme.label(text, HudTheme.FS_SMALL, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(120, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _issues(ev: Dictionary) -> void:
	var list: Array = ev.issues
	if list.is_empty():
		return
	var errs := 0
	for i in list:
		if String(i.level) == "error":
			errs += 1
	var v := _card("Problemas do projeto" if errs > 0 else "Avisos do projeto")
	for i in list:
		var is_err := String(i.level) == "error"
		v.add_child(_wrap(("● " if is_err else "▲ ") + String(i.text), HudTheme.NEG if is_err else HudTheme.AMBER))

func _specs(s: StudioSession) -> void:
	var v := _card("Especificações")
	var sel := s.draft.selections
	var names := func(cid: String) -> String:
		return String(s.cat.component(String(sel.get(cid, ""))).get("name", "—"))
	var extra_n := (sel.get("camera_extra", []) as Array).size()
	v.add_child(Row.new("Tela", names.call("display")))
	v.add_child(Row.new("Processador", names.call("soc")))
	v.add_child(Row.new("Memória", names.call("ram")))
	v.add_child(Row.new("Armazenamento", names.call("storage")))
	v.add_child(Row.new("Câmera principal", names.call("camera_main") + (" +%d" % extra_n if extra_n > 0 else "")))
	v.add_child(Row.new("Bateria", names.call("battery")))
	v.add_child(Row.new("Software", names.call("software")))

func _scores(ev: Dictionary) -> void:
	var v := _card("Pontuação do projeto")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var ring := Ring.new()
	ring.value = float(ev.overall)
	ring.custom_minimum_size = Vector2(88, 88) if compact else Vector2(104, 104)
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ring)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(col)
	for dim in SmartphoneEval.DIMENSIONS:
		col.add_child(ScoreRow.new(String(SmartphoneEval.DIMENSION_NAMES[dim]), float(ev.scores[dim])))

func _segments(s: StudioSession) -> void:
	var v := _card("Posicionamento de mercado")
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 6)
	fl.add_theme_constant_override("v_separation", 6)
	v.add_child(fl)
	for seg in SmartphoneDraft.SEGMENTS:
		var b := HudButton.make("", String(SmartphoneDraft.SEGMENT_NAMES[seg]), HudButton.Layout.TEXT, Vector2(104, 52))
		b.radius = 14
		b.outlined = true
		b.active = s.draft.segment == seg
		var id: String = seg
		b.pressed.connect(func() -> void: segment_picked.emit(id))
		fl.add_child(b)
	v.add_child(_wrap("O segmento define a margem-alvo do preço sugerido: %d%%." % int(round(float(SmartphoneEval.TARGET_MARGIN[s.draft.segment]) * 100.0)), HudTheme.MUTED))

func _costs(s: StudioSession) -> void:
	var ev := s.ev
	var v := _card("Custos e preço")
	v.add_child(Row.new("Custo de produção (unidade)", MoneyText.usd(int(round(float(ev.cost.unit_total))))))
	v.add_child(Row.new("Investimento em P&D", MoneyText.usd(int(round(float(ev.dev.rnd_investment))))))
	# preço de venda com − e +
	var price := int(ev.price)
	var step := maxi(10, int(round(float(price) * 0.02 / 10.0)) * 10)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 8)
	v.add_child(pr)
	var minus := HudButton.make("", "−", HudButton.Layout.TEXT, Vector2(56, 52))
	minus.outlined = true
	minus.font_size = HudTheme.FS_TITLE
	minus.pressed.connect(func() -> void: price_requested.emit(maxi(1, price - step)))
	pr.add_child(minus)
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	pr.add_child(mid)
	var pl := HudTheme.label(MoneyText.usd(price), HudTheme.FS_TITLE, HudTheme.AMBER)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(pl)
	var sl := HudTheme.label("Preço de venda" + (" (sugerido)" if s.draft.price == 0 else ""), HudTheme.FS_SMALL - 2, HudTheme.MUTED)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(sl)
	var plus := HudButton.make("", "+", HudButton.Layout.TEXT, Vector2(56, 52))
	plus.outlined = true
	plus.font_size = HudTheme.FS_TITLE
	plus.pressed.connect(func() -> void: price_requested.emit(price + step))
	pr.add_child(plus)
	if s.draft.price != 0:
		var reset := HudButton.make("", "Usar preço sugerido (%s)" % MoneyText.usd(int(ev.suggested_price)), HudButton.Layout.TEXT, Vector2(0, 48))
		reset.outlined = true
		reset.radius = 14
		reset.pressed.connect(func() -> void: price_requested.emit(0))
		v.add_child(reset)
	var m := float(ev.margin_pct)
	v.add_child(Row.new("Margem estimada", ("%s%%" % StudioText.f1(m)), HudTheme.POS if m >= 20.0 else (HudTheme.AMBER if m >= 0.0 else HudTheme.NEG)))
	var be := int(ev.break_even_units)
	v.add_child(Row.new("Para pagar o P&D", ("%s unidades" % HudFormat.count(be)) if be > 0 else "sem lucro por unidade", HudTheme.TEXT if be > 0 else HudTheme.NEG))
	v.add_child(Row.new("Preço justo pelo nível do aparelho", MoneyText.usd(int(ev.fair_price))))

func _forecast() -> void:
	var v := _card("Previsão de mercado")
	v.add_child(_wrap("Demanda, receita e participação de mercado dependem do sistema de mercado, que ainda não existe. Por isso não mostro estimativas aqui: o que o jogo já calcula é o custo, a margem e quantas unidades pagam o P&D.", HudTheme.MUTED))
