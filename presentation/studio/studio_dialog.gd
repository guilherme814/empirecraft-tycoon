class_name StudioDialog
extends Control
## Janela por cima do Studio (carregar, modelos, simulação). Toque fora ou no X fecha. O conteúdo rola só com o dedo.

signal closed()

var _margin: MarginContainer
var _title: Label
var _content: VBoxContainer

func build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.58)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not (e as InputEventMouseButton).pressed:
			close())
	add_child(dim)
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", HudTheme.panel(24, HudTheme.GLASS_DEEP))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_margin.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	_title = HudTheme.label("", HudTheme.FS_TITLE, HudTheme.TEXT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_title)
	var x := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(52, 52))
	x.name = "Fechar"
	x.pressed.connect(close)
	head.add_child(x)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	TouchScroll.apply(sc)
	v.add_child(sc)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_content)
	resized.connect(_fit)

func _fit() -> void:
	if _margin == null:
		return
	var mx := maxf(16.0, (size.x - 780.0) * 0.5)
	var my := 12.0 if size.y < 700.0 else 28.0
	_margin.add_theme_constant_override("margin_left", int(mx))
	_margin.add_theme_constant_override("margin_right", int(mx))
	_margin.add_theme_constant_override("margin_top", int(my))
	_margin.add_theme_constant_override("margin_bottom", int(my))

## Abre com o título e devolve a caixa vazia para o chamador preencher.
func open(title: String) -> VBoxContainer:
	_title.text = title
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_fit()
	visible = true
	return _content

func close() -> void:
	if visible:
		visible = false
		closed.emit()
