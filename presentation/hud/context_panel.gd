class_name ContextPanel
extends PanelContainer
## Painel esquerdo contextual: Sede Principal (visão geral), resumo do departamento selecionado, perfil de funcionário
## ou estação de trabalho (quando algo é selecionado no mundo 3D). Pode ser fechado e reaberto sem afetar a câmera nem a simulação.

signal closed()
signal section_requested(dept_id: String, idx: int)
signal selection_cleared()

const THUMB := "res://assets/ui/sede_miniatura.png"
var _title_icon: HudIconView
var _title: Label
var _body: VBoxContainer
var _w: float = 430.0
var mode: String = "dept"     # dept | employee | station
var dept_id: String = "sede"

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

## Resumo do departamento (ou Sede Principal na visão geral).
func show_department(id: String, label: String, icon: String, st: CompanyState, world: Dictionary, overview: bool) -> void:
	mode = "dept"
	dept_id = id
	_title.text = "Sede Principal" if overview else label
	_title_icon.kind = "building" if overview else icon
	_title_icon.queue_redraw()
	_clear()
	if id == "sede" or overview:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		_body.add_child(row)
		var tr := TextureRect.new()
		if ResourceLoader.exists(THUMB):
			tr.texture = load(THUMB)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(140, 90)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tr)
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(HudTheme.label("Sede · Nível %d" % st.hq_level, HudTheme.FS_BODY, HudTheme.TEXT))
		tv.add_child(HudTheme.label("%d postos de trabalho" % int(world.get("seats_total", 0)), HudTheme.FS_SMALL, HudTheme.MUTED))
		row.add_child(tv)
		_body.add_child(HudTheme.separator())
	var did := "sede" if overview else id
	for r in DepartmentModel.summary_rows(did, st, world):
		var hr := HudRow.make(String(r[0]), String(r[1]), true, 48.0)
		var idx: int = r[2]
		hr.pressed.connect(func() -> void: section_requested.emit(did, idx))
		_body.add_child(hr)
	reset_size()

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
