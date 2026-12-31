class_name DepartmentScreens
extends PanelContainer
## Painel padrão de departamento (acoplado ao lado do trilho), igual para as oito áreas.
## Nível 2: lista VERTICAL de subcategorias (sem faixa que role na horizontal). Nível 3: conteúdo ao lado.
## Cabeçalho "‹ TÍTULO | Subtítulo" + X. Quem decide para onde ir é o NavState; este painel só desenha o estado.

signal back_requested()
signal close_requested()
signal section_requested(idx: int)
signal hire_requested(id: String)
signal fire_requested(id: String)
signal shift_requested(id: String, shift: String)
signal schedule_requested(id: String, schedule_id: String, hours_per_day: int)
signal vacation_requested(id: String, days: int)
signal studio_requested()
signal analytics_requested()

const THUMB := "res://assets/ui/sede_miniatura.png"

var dept_id: String = ""
var section: int = 0
var _title: Label
var _sub: Label
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _content: VBoxContainer
var _st: CompanyState
var _world: Dictionary = {}
var _built_dept: String = ""
var _tween: Tween
var _shown_section: String = ""
var _row_h: float = 56.0
var _pending_fire: String = ""      # funcionário aguardando o segundo toque para demitir

func build() -> void:
	add_theme_stylebox_override("panel", HudTheme.panel(26, HudTheme.GLASS_DEEP))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var back := HudButton.make("chev_l", "Voltar", HudButton.Layout.ICON, Vector2(52, 52))
	back.name = "Voltar"
	back.pressed.connect(func() -> void: back_requested.emit())
	head.add_child(back)
	_title = HudTheme.label("", HudTheme.FS_TITLE, HudTheme.TEXT)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	head.add_child(HudTheme.label("|", HudTheme.FS_TITLE, HudTheme.EDGE))
	_sub = HudTheme.label("", HudTheme.FS_BODY, HudTheme.MUTED)
	_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_sub)
	var x := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(52, 52))
	x.name = "Fechar"
	x.pressed.connect(func() -> void: close_requested.emit())
	head.add_child(x)
	v.add_child(HudTheme.separator())
	var body := HBoxContainer.new()
	body.name = "Corpo"
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	# nível 2: subcategorias, uma por linha (só rola na vertical)
	_list_scroll = ScrollContainer.new()
	_list_scroll.name = "Subcategorias"
	TouchScroll.apply(_list_scroll)
	_list_scroll.custom_minimum_size = Vector2(220, 0)
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_list_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_scroll.add_child(_list)
	var div := ColorRect.new()
	div.color = HudTheme.EDGE_SOFT
	div.custom_minimum_size = Vector2(2, 0)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(div)
	# nível 3: conteúdo da subcategoria
	var sc := ScrollContainer.new()
	sc.name = "Conteudo"
	TouchScroll.apply(sc)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sc)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_content)
	visible = false

## Largura da coluna de subcategorias e altura de cada linha (a HUD ajusta no modo compacto).
func set_metrics(list_w: float, row_h: float) -> void:
	_list_scroll.custom_minimum_size.x = list_w
	if not is_equal_approx(row_h, _row_h):
		_row_h = row_h
		for c in _list.get_children():
			(c as Control).custom_minimum_size.y = row_h

## Desenha o estado de navegação. A entrada suave só acontece quando o painel acabou de abrir.
func render(nav: NavState, st: CompanyState, world: Dictionary) -> void:
	_st = st
	_world = world
	if not nav.is_open:
		visible = false
		return
	var was_hidden := not visible
	dept_id = nav.dept
	section = nav.section
	var d := DepartmentModel.dept(dept_id)
	_title.text = String(d.get("label", dept_id)).to_upper()
	if _built_dept != dept_id:
		_build_list(d)
		_built_dept = dept_id
	for k in _list.get_child_count():
		(_list.get_child(k) as HudButton).active = k == section
	if _shown_section != dept_id + "/" + str(section):
		_pending_fire = ""
		_shown_section = dept_id + "/" + str(section)
	_show_section()
	visible = true
	if was_hidden and is_inside_tree():
		if _tween != null:
			_tween.kill()
		modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", 1.0, 0.16)
	elif not was_hidden:
		modulate.a = 1.0

func section_buttons() -> Array:
	return _list.get_children()

func refresh_section() -> void:
	if visible and _st != null:
		_show_section()

func _build_list(d: Dictionary) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_list_scroll.scroll_vertical = 0
	var i := 0
	for s in d.get("sections", []):
		var b := HudButton.make("", String(s), HudButton.Layout.TEXT_LEFT, Vector2(0, _row_h))
		b.radius = 14
		b.outlined = true
		b.font_size = HudTheme.FS_SMALL
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func() -> void: section_requested.emit(idx))
		_list.add_child(b)
		i += 1

func _show_section() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	var d := DepartmentModel.dept(dept_id)
	var secs: Array = d.get("sections", [])
	_sub.text = String(secs[section]) if section < secs.size() else ""
	if dept_id == "equipe" and (section == 0 or section == 1) and _st.founded:
		if section == 0:
			HrPanels.build_staff(_content, _st, _pending_fire, _on_fire_tap, func(id: String, shift: String) -> void: shift_requested.emit(id, shift), func(id: String, schedule_id: String, hours: int) -> void: schedule_requested.emit(id, schedule_id, hours), func(id: String, days: int) -> void: vacation_requested.emit(id, days))
		else:
			HrPanels.build_hiring(_content, _st, int(_world.get("seats_total", 0)), func(id: String) -> void: hire_requested.emit(id))
		return
	if dept_id == "produtos" and section == 0:
		ProductPanels.build_portfolio(_content, _st)
		return
	if dept_id == "produtos" and section == 1:
		ProductPanels.build_creation(_content, _st, func() -> void: studio_requested.emit())
		return
	if dept_id == "financas" and section == 6:
		var analytics_title := HudTheme.label("Análise detalhada", HudTheme.FS_BODY, HudTheme.CYAN)
		_content.add_child(analytics_title)
		var analytics_button := HudButton.make("", "Abrir central de gráficos", HudButton.Layout.TEXT, Vector2(0, 56))
		analytics_button.name = "AbrirAnalise"
		analytics_button.radius = 14
		analytics_button.outlined = true
		analytics_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		analytics_button.pressed.connect(func() -> void: analytics_requested.emit())
		_content.add_child(analytics_button)
	var cnt := DepartmentModel.section_content(dept_id, section, _st, _world)
	if cnt.get("thumb", false) and ResourceLoader.exists(THUMB):
		var tr := TextureRect.new()
		tr.texture = load(THUMB)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(0, 150)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content.add_child(tr)
	for r in cnt.rows:
		_content.add_child(HudRow.make(String(r[0]), String(r[1]), false, 46.0))
	var note: String = cnt.note
	if note != "":
		var l := HudTheme.label(note, HudTheme.FS_BODY, HudTheme.AMBER if cnt.rows.is_empty() else HudTheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(200, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content.add_child(l)

## Primeiro toque pede confirmação; o segundo, no mesmo funcionário, demite.
func _on_fire_tap(id: String) -> void:
	if _pending_fire == id:
		_pending_fire = ""
		fire_requested.emit(id)
	else:
		_pending_fire = id
		_show_section()
