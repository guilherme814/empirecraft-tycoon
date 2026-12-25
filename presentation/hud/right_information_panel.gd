class_name RightInformationPanel
extends PanelContainer
## Painel direito: Tecnologia & P&D na visão geral; informações do departamento nos demais. Sem dados inventados.

signal closed()
signal open_department(dept_id: String)

class Progress extends Control:
	var value: float = 0.0
	func _draw() -> void:
		var r := Rect2(Vector2(0, size.y * 0.5 - 6), Vector2(size.x, 12))
		draw_style_box(_bar(Color(1, 1, 1, 0.12)), r)
		if value > 0.001:
			draw_style_box(_bar(HudTheme.CYAN), Rect2(r.position, Vector2(maxf(12.0, r.size.x * clampf(value, 0, 1)), r.size.y)))
	static func _bar(c: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(6)
		return s

var _title: Label
var _title_icon: HudIconView
var _body: VBoxContainer
var _dept: String = "tecnologia"

func build(width: float) -> void:
	custom_minimum_size = Vector2(width, 0)
	add_theme_stylebox_override("panel", HudTheme.panel(24))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	_title_icon = HudIconView.make("flask", 34, HudTheme.CYAN)
	head.add_child(_title_icon)
	_title = HudTheme.label("", HudTheme.FS_TITLE, HudTheme.TEXT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	var go := HudButton.make("chev_r", "Abrir", HudButton.Layout.ICON, Vector2(52, 52))
	go.pressed.connect(func() -> void: open_department.emit(_dept))
	head.add_child(go)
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

func show_for(id: String, label: String, icon: String, st: CompanyState, world: Dictionary) -> void:
	var overview := id == "geral"
	_dept = "tecnologia" if overview else id
	_title.text = "Tecnologia & P&D" if overview or id == "tecnologia" else label
	_title_icon.kind = "flask" if overview or id == "tecnologia" else icon
	_title_icon.queue_redraw()
	_clear()
	if overview or id == "tecnologia":
		var name_s := "Nenhuma pesquisa ativa"
		var prog := 0.0
		if not st.research_active.is_empty():
			name_s = String(st.research_active.get("name", "Pesquisa"))
			prog = float(st.research_active.get("progress", 0.0))
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 14)
		_body.add_child(top)
		top.add_child(HudIconView.make("flask", 64, HudTheme.MUTED if prog <= 0.0 else HudTheme.CYAN))
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(HudTheme.label(name_s, HudTheme.FS_BODY, HudTheme.TEXT))
		var pr := Progress.new()
		pr.value = prog
		pr.custom_minimum_size = Vector2(0, 22)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(pr)
		tv.add_child(HudTheme.label("%d%%" % int(round(prog * 100.0)), HudTheme.FS_SMALL, HudTheme.MUTED))
		top.add_child(tv)
		_body.add_child(HudTheme.separator())
		_body.add_child(HudRow.make("Pesquisas em andamento", str(st.research_count), false, 44.0))
		_body.add_child(HudRow.make("Fila de P&D", str(st.research_queue.size()), false, 44.0))
	else:
		for r in DepartmentModel.right_rows(id, st, world):
			_body.add_child(HudRow.make(String(r[0]), String(r[1]), false, 44.0))
	reset_size()
