class_name ContextPanel
extends PanelContainer
## Inspetor da direita: perfil de funcionário ou estação de trabalho tocados no mundo 3D. Fechar limpa a seleção.

signal closed()
signal selection_cleared()

var _title_icon: HudIconView
var _title: Label
var _body: VBoxContainer
var _w: float = 430.0
var mode: String = "employee"     # employee | station

func build(width: float) -> void:
	_w = width
	custom_minimum_size = Vector2(width, 0)
	add_theme_stylebox_override("panel", HudTheme.panel(24))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	_title_icon = HudIconView.make("building", 34, HudTheme.CYAN)
	head.add_child(_title_icon)
	_title = HudTheme.label("", HudTheme.FS_TITLE, HudTheme.TEXT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	var x := HudButton.make("close", "Fechar painel", HudButton.Layout.ICON, Vector2(52, 52))
	x.pressed.connect(func() -> void:
		visible = false
		closed.emit())
	head.add_child(x)
	v.add_child(HudTheme.separator())
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 4)
	v.add_child(_body)

func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()

func _fact(k: String, val: String) -> void:
	var r := HudRow.make(k, val, false, 40.0)
	_body.add_child(r)

func show_employee(info: Dictionary) -> void:
	mode = "employee"
	_title.text = String(info.get("name", "Funcionário"))
	_title_icon.kind = "user"
	_title_icon.queue_redraw()
	_clear()
	_fact("Cargo", String(info.get("role", "—")))
	_fact("Atividade", String(info.get("activity", "—")))
	_fact("Local", String(info.get("place", "—")))
	var back := HudButton.make("chev_l", "Voltar à sede", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 52))
	back.outlined = true
	back.font_size = HudTheme.FS_BODY
	back.pressed.connect(func() -> void: selection_cleared.emit())
	_body.add_child(back)
	reset_size()

func show_station(info: Dictionary) -> void:
	mode = "station"
	_title.text = String(info.get("title", "Estação de trabalho"))
	_title_icon.kind = "layers"
	_title_icon.queue_redraw()
	_clear()
	_fact("Setor", String(info.get("sector", "—")))
	_fact("Ocupante", String(info.get("occupant", "Livre")))
	_fact("Equipamento", "Monitor, teclado e mouse")
	var back := HudButton.make("chev_l", "Voltar à sede", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 52))
	back.outlined = true
	back.font_size = HudTheme.FS_BODY
	back.pressed.connect(func() -> void: selection_cleared.emit())
	_body.add_child(back)
	reset_size()
