class_name DepartmentScreens
extends PanelContainer
## Janela de departamento no padrão único de modal: cabeçalho "‹ TÍTULO | SUBTÍTULO" e botão X, seções à esquerda, conteúdo à direita.
## Seção cujo sistema não existe mostra aviso honesto.

signal closed()

var dept_id: String = ""
var section: int = 0
var _title: Label
var _sub: Label
var _tabs: VBoxContainer
var _content: VBoxContainer
var _st: CompanyState
var _world: Dictionary = {}

func build() -> void:
	add_theme_stylebox_override("panel", HudTheme.panel(26, HudTheme.GLASS_DEEP))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var back := HudButton.make("chev_l", "Voltar", HudButton.Layout.ICON, Vector2(52, 52))
	back.pressed.connect(close)
	head.add_child(back)
	_title = HudTheme.label("", HudTheme.FS_BIG, HudTheme.TEXT)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	head.add_child(HudTheme.label("|", HudTheme.FS_BIG, HudTheme.EDGE))
	_sub = HudTheme.label("", HudTheme.FS_TITLE, HudTheme.MUTED)
	_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_sub)
	var x := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(52, 52))
	x.pressed.connect(close)
	head.add_child(x)
	v.add_child(HudTheme.separator())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(250, 0)
	body.add_child(sc)
	_tabs = VBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 4)
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_tabs)
	var sc2 := ScrollContainer.new()
	sc2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sc2)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc2.add_child(_content)
	visible = false

func open(id: String, idx: int, st: CompanyState, world: Dictionary) -> void:
	_st = st
	_world = world
	dept_id = id
	section = idx
	var d := DepartmentModel.dept(id)
	_title.text = String(d.get("label", id)).to_upper()
	_build_tabs(d)
	_show_section()
	visible = true

func close() -> void:
	visible = false
	closed.emit()

func refresh(st: CompanyState, world: Dictionary) -> void:
	_st = st
	_world = world
	if visible:
		_show_section()

func _build_tabs(d: Dictionary) -> void:
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	var i := 0
	for s in d.get("sections", []):
		var b := HudButton.make("", String(s), HudButton.Layout.TEXT, Vector2(0, 50))
		b.radius = 12
		b.outlined = true
		b.font_size = HudTheme.FS_BODY
		b.active = i == section
		var idx := i
		b.pressed.connect(func() -> void:
			section = idx
			for k in _tabs.get_child_count():
				(_tabs.get_child(k) as HudButton).active = k == idx
			_show_section())
		_tabs.add_child(b)
		i += 1

func _show_section() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	var d := DepartmentModel.dept(dept_id)
	var secs: Array = d.get("sections", [])
	_sub.text = String(secs[section]) if section < secs.size() else ""
	var cnt := DepartmentModel.section_content(dept_id, section, _st, _world)
	for r in cnt.rows:
		_content.add_child(HudRow.make(String(r[0]), String(r[1]), false, 46.0))
	var note: String = cnt.note
	if note != "":
		var l := HudTheme.label(note, HudTheme.FS_BODY, HudTheme.AMBER if cnt.rows.is_empty() else HudTheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(300, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content.add_child(l)
