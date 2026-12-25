class_name BottomDepartmentNavigation
extends PanelContainer
## Barra inferior com exatamente oito departamentos. O ativo recebe destaque verde.

signal selected(id: String)

var buttons: Dictionary = {}

func build(btn_w: float = 140.0, btn_h: float = 88.0) -> void:
	add_theme_stylebox_override("panel", HudTheme.panel(28))
	var h := HBoxContainer.new()
	h.name = "Departamentos"
	h.add_theme_constant_override("separation", 6)
	add_child(h)
	for d in DepartmentModel.DEPTS:
		var b := HudButton.make(d.icon, d.label, HudButton.Layout.ICON_LABEL_BELOW, Vector2(btn_w, btn_h))
		b.font_size = HudTheme.FS_BODY
		var id: String = d.id
		b.pressed.connect(func() -> void: selected.emit(id))
		h.add_child(b)
		buttons[id] = b

func set_selected(id: String) -> void:
	for k in buttons:
		(buttons[k] as HudButton).active = (k == id)

func set_metrics(btn_w: float, btn_h: float, fs: int) -> void:
	for k in buttons:
		var b: HudButton = buttons[k]
		b.custom_minimum_size = Vector2(btn_w, btn_h)
		b.font_size = fs
		b.queue_redraw()
	reset_size()
