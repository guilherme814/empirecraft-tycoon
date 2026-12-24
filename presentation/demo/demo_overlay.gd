class_name DemoOverlay
extends CanvasLayer
## Interface da demonstração: predefinições de câmera, corte do prédio, dia/noite, qualidade e diagnóstico.
## Só emite sinais; não conhece a cena (camada de apresentação).

signal preset_requested(name: String)
signal cutaway_requested()
signal time_requested()
signal quality_requested()
signal diag_toggled(on: bool)

const MIN_H := 72.0
var _btns: Dictionary = {}
var _diag: Label
var _bar: PanelContainer
var _title: PanelContainer
var _diag_panel: PanelContainer
var _active: String = ""

static func _box(c: Color, r: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_border_width_all(1)
	s.border_color = Color(0.35, 0.8, 0.85, 0.35)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# título
	_title = PanelContainer.new()
	_title.add_theme_stylebox_override("panel", _box(Color(0.03, 0.08, 0.1, 0.78)))
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_title)
	_title.position = Vector2(24, 20)
	var tl := Label.new()
	tl.text = "EMPIRECRAFT TYCOON  ·  Demonstração visual (remake)"
	tl.add_theme_font_size_override("font_size", 22)
	tl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	_title.add_child(tl)
	# diagnóstico
	_diag_panel = PanelContainer.new()
	_diag_panel.add_theme_stylebox_override("panel", _box(Color(0.03, 0.08, 0.1, 0.8)))
	_diag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diag_panel.visible = false
	root.add_child(_diag_panel)
	_diag_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_diag_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_diag_panel.offset_right = -24
	_diag_panel.offset_top = 20
	_diag = Label.new()
	_diag.add_theme_font_size_override("font_size", 18)
	_diag.add_theme_color_override("font_color", Color(0.8, 1.0, 0.95))
	_diag_panel.add_child(_diag)
	# barra inferior (coluna: espaçador elástico + barra centralizada + margem)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vb)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(spacer)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(cc)
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", _box(Color(0.03, 0.08, 0.1, 0.84), 22))
	cc.add_child(_bar)
	var margin := Control.new()
	margin.custom_minimum_size = Vector2(0, 18)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_bar.add_child(row)
	for p in ["Fachada", "Recepção", "Escritório", "Aérea"]:
		_add(row, p, func() -> void: preset_requested.emit(p), true)
	row.add_child(VSeparator.new())
	_add(row, "Corte: Fechado", func() -> void: cutaway_requested.emit(), false, "corte")
	_add(row, "Dia", func() -> void: time_requested.emit(), false, "hora")
	_add(row, "Qualidade: Equilibrado", func() -> void: quality_requested.emit(), false, "qualidade")
	_add(row, "Diagnóstico", func() -> void: _toggle_diag(), false, "diag")

func _add(row: HBoxContainer, text: String, cb: Callable, preset: bool, id: String = "") -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150 if text.length() < 12 else 230, MIN_H)
	b.add_theme_font_size_override("font_size", 20)
	var normal := _box(Color(0.08, 0.17, 0.2, 0.95), 14)
	var hover := _box(Color(0.12, 0.26, 0.3, 0.98), 14)
	var press := _box(Color(0.1, 0.5, 0.5, 1.0), 14)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", press)
	b.add_theme_stylebox_override("focus", normal)
	b.pressed.connect(cb)
	row.add_child(b)
	_btns[id if id != "" else text] = b

func _toggle_diag() -> void:
	_diag_panel.visible = not _diag_panel.visible
	diag_toggled.emit(_diag_panel.visible)

func set_label(id: String, text: String) -> void:
	if _btns.has(id):
		(_btns[id] as Button).text = text

func set_active_preset(name: String) -> void:
	_active = name
	for p in ["Fachada", "Recepção", "Escritório", "Aérea"]:
		var b: Button = _btns[p]
		var st := _box(Color(0.1, 0.5, 0.5, 1.0) if p == name else Color(0.08, 0.17, 0.2, 0.95), 14)
		b.add_theme_stylebox_override("normal", st)

func set_diag_text(t: String) -> void:
	if _diag_panel.visible:
		_diag.text = t

func blocked_rects() -> Array[Rect2]:
	var r: Array[Rect2] = []
	for c in [_bar, _title, _diag_panel]:
		if c.visible:
			r.append(Rect2((c as Control).get_global_rect()))
	return r
