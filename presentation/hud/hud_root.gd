class_name HudRoot
extends CanvasLayer
## Raiz da HUD definitiva (Liquid Glass). Monta os componentes, lê o CompanyState e envia comandos à GameSession.
## Não conhece a cena 3D: recebe informações do mundo por `set_world_info` e seleções por `select_*`; devolve pedidos por sinais.

signal preset_requested(name: String)
signal cutaway_requested()
signal time_requested()
signal quality_requested()
signal diag_toggled(on: bool)
signal selection_cleared()

var session: GameSession
var world: Dictionary = {}
## Seção aberta ao tocar em cada indicador da barra superior (financas: Caixa, mercado: Ações da empresa).
const CHIP_SECTION := {"financas": 0, "mercado": 5, "tecnologia": 0, "equipe": 0}

var navstate: NavState = NavState.new()
var compact: bool = false
var ui_scale: float = 1.0
var force_scale: float = 0.0     # >0 força a escala (testes e capturas); 0 = automático pelo dispositivo

var root: Control
var top: TopStatusBar
var ctx: ContextPanel
var right: RightInformationPanel
var bottom: BottomDepartmentNavigation
var dept_screen: DepartmentScreens
var notif: NotificationCenter
var settings: SettingsPanel
var tab_left: HudButton
var tab_right: HudButton
var diag_panel: PanelContainer
var diag_label: Label
var _dirty: bool = true
var _vp_size: Vector2 = Vector2(1920, 1080)
var _selection: String = ""     # "" | "employee" | "station"
var _sel_info: Dictionary = {}
var _right_on: bool = false      # painel direito desejado pelo jogador (só com um departamento aberto)
var _shown_dept: String = ""

func setup(s: GameSession) -> void:
	session = s
	layer = 10
	root = Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE   # áreas vazias deixam a câmera funcionar
	add_child(root)
	top = TopStatusBar.new()
	top.name = "TopStatusBar"
	root.add_child(top)
	top.build()
	ctx = ContextPanel.new()
	ctx.name = "ContextPanel"
	root.add_child(ctx)
	ctx.build(430.0)
	right = RightInformationPanel.new()
	right.name = "RightInformationPanel"
	root.add_child(right)
	right.build(410.0)
	bottom = BottomDepartmentNavigation.new()
	bottom.name = "BottomDepartmentNavigation"
	root.add_child(bottom)
	bottom.build()
	dept_screen = DepartmentScreens.new()
	dept_screen.name = "DepartmentScreens"
	root.add_child(dept_screen)
	dept_screen.build()
	notif = NotificationCenter.new()
	notif.name = "NotificationCenter"
	root.add_child(notif)
	notif.build()
	settings = SettingsPanel.new()
	settings.name = "SettingsPanel"
	root.add_child(settings)
	settings.build()
	tab_left = HudButton.make("chev_r", "Abrir painel", HudButton.Layout.ICON, Vector2(52, 52))
	tab_right = HudButton.make("chev_l", "Abrir painel", HudButton.Layout.ICON, Vector2(52, 52))
	for tb in [tab_left, tab_right]:
		root.add_child(tb)
	diag_panel = PanelContainer.new()
	diag_panel.add_theme_stylebox_override("panel", HudTheme.chip(12))
	diag_label = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	diag_panel.add_child(diag_label)
	diag_panel.visible = false
	root.add_child(diag_panel)
	_wire()
	session.state.changed.connect(func() -> void: _dirty = true)
	_on_nav_changed()
	if is_inside_tree():
		_apply_device_scale()
		get_viewport().size_changed.connect(func() -> void: _dirty = true)
		_layout()
		_refresh()

func _wire() -> void:
	top.pause_pressed.connect(session.cmd_toggle_pause)
	top.speed_pressed.connect(session.cmd_set_speed)
	top.notifications_pressed.connect(func() -> void:
		settings.visible = false
		if compact:
			navstate.close()
		notif.toggle(session.state)
		_layout())
	top.settings_pressed.connect(func() -> void:
		notif.visible = false
		if compact:
			navstate.close()
		settings.visible = not settings.visible
		_layout())
	top.chip_pressed.connect(func(id: String) -> void: open_department(id, CHIP_SECTION.get(id, 0)))
	bottom.selected.connect(func(id: String) -> void: _select_dept(id))
	notif.read_all.connect(session.cmd_mark_notifications_read)
	ctx.selection_cleared.connect(clear_selection)
	ctx.closed.connect(func() -> void: clear_selection())
	right.closed.connect(func() -> void:
		_right_on = false
		_layout())
	right.open_department.connect(func(id: String) -> void: open_department(id, 0))
	dept_screen.back_requested.connect(func() -> void: navstate.back())
	dept_screen.close_requested.connect(func() -> void: navstate.close())
	dept_screen.section_requested.connect(func(idx: int) -> void: navstate.open_section(idx))
	navstate.changed.connect(_on_nav_changed)
	tab_left.pressed.connect(func() -> void:
		if navstate.dept == "":
			navstate.open_dept("sede")
		else:
			navstate.open_dept(navstate.dept))
	tab_right.pressed.connect(func() -> void:
		right.visible = true
		if compact:
			navstate.close()
		_layout())
	settings.preset_requested.connect(func(n: String) -> void: preset_requested.emit(n))
	settings.cutaway_requested.connect(func() -> void: cutaway_requested.emit())
	settings.time_requested.connect(func() -> void: time_requested.emit())
	settings.quality_requested.connect(func() -> void: quality_requested.emit())
	settings.diag_toggled.connect(func(on: bool) -> void:
		diag_panel.visible = on
		diag_toggled.emit(on))

func _ready() -> void:
	if session == null:
		return   # setup() ainda não foi chamado
	_apply_device_scale()
	get_viewport().size_changed.connect(func() -> void: _dirty = true)
	_layout()
	_refresh()

func _apply_device_scale() -> void:
	var w := get_window()
	if w == null:
		return
	var dpi := float(DisplayServer.screen_get_dpi())
	var sh := float(DisplayServer.screen_get_size().y)
	ui_scale = HudMetrics.scale_for(dpi, sh) if OS.has_feature("mobile") or OS.get_name() == "Android" else 1.0
	if force_scale > 0.0:
		ui_scale = force_scale
	w.content_scale_factor = ui_scale

# ------------------------------------------------------------------ dados

func set_world_info(d: Dictionary) -> void:
	world = d
	_dirty = true

func _process(_dt: float) -> void:
	if _dirty:
		_dirty = false
		_layout()
		_refresh()

func _refresh() -> void:
	var st := session.state
	top.refresh(st)
	if notif.visible:
		notif.refresh(st)
	dept_screen.render(navstate, st, world)
	if navstate.is_open:
		var d := DepartmentModel.dept(navstate.dept)
		right.show_for(navstate.dept, String(d.get("label", "")), String(d.get("icon", "flask")), st, world)

# ------------------------------------------------------------------ navegação (hierarquia única: barra inferior -> painel -> seções)

## Toque na barra inferior: abre o departamento na última seção vista; tocar de novo no ativo fecha o painel.
func _select_dept(id: String) -> void:
	navstate.toggle_dept(id)

## Atalho para uma seção (chips do topo, seta do painel direito): mantém o histórico para o "voltar".
func open_department(id: String, idx: int) -> void:
	navstate.jump(id, idx)

func _on_nav_changed() -> void:
	bottom.set_selected(navstate.dept if navstate.is_open else "")
	if navstate.is_open:
		settings.visible = false
		notif.visible = false
		if _shown_dept != navstate.dept:
			_right_on = not compact
			_shown_dept = navstate.dept
	else:
		_right_on = false
		_shown_dept = ""
	_refresh()
	_layout()

# ------------------------------------------------------------------ seleção vinda do mundo 3D

func select_employee(info: Dictionary) -> void:
	_selection = "employee"
	_sel_info = info
	ctx.show_employee(info)
	_layout()

func select_station(info: Dictionary) -> void:
	_selection = "station"
	_sel_info = info
	ctx.show_station(info)
	_layout()

func select_building() -> void:
	clear_selection()
	navstate.open_dept("sede")

func clear_selection() -> void:
	if _selection == "":
		return
	_selection = ""
	_layout()
	selection_cleared.emit()

func has_selection() -> bool:
	return _selection != ""

# ------------------------------------------------------------------ layout

func _logical_size() -> Vector2:
	if is_inside_tree():
		return get_viewport().get_visible_rect().size
	return _vp_size

func _safe() -> Vector4:
	if not is_inside_tree():
		return Vector4.ZERO
	var win := DisplayServer.window_get_size()
	var lpp := _logical_size().x / maxf(1.0, float(win.x))
	return HudMetrics.safe_insets(DisplayServer.get_display_safe_area(), DisplayServer.screen_get_size(), lpp)

func layout_for(size_v: Vector2) -> void:
	_vp_size = size_v
	_layout()

func _layout() -> void:
	if top == null:
		return
	var vp := _logical_size()
	var was_compact := compact
	compact = HudMetrics.is_compact(vp)
	var m := 12.0
	var sf := _safe()
	var top_h := 76.0 if compact else 92.0
	top.set_compact(compact)
	if compact and not was_compact:
		_right_on = false
	bottom.set_metrics(104.0 if compact else 140.0, 72.0 if compact else 88.0, HudTheme.FS_SMALL if compact else HudTheme.FS_BODY)
	# exclusão mútua dos painéis laterais do lado direito (aviso > seleção > informação do departamento)
	ctx.visible = _selection != "" and not notif.visible
	right.visible = _right_on and navstate.is_open and _selection == "" and not notif.visible and not compact
	# barra superior
	_place(top, Vector2(0, 0), Vector2(1, 0), m + sf.x, m + sf.y, -(m + sf.z), m + sf.y + top_h)
	var below := m + sf.y + top_h + 10.0
	var bottom_h := bottom.get_combined_minimum_size().y
	var dock_b := -(m + sf.w) - bottom_h - 12.0
	var panel_w := 430.0 if compact else 520.0
	var right_w := 340.0 if compact else 410.0
	right.custom_minimum_size.x = right_w
	ctx.custom_minimum_size.x = right_w
	# gaveta do departamento, acoplada à esquerda (o cenário continua visível e arrastável ao lado)
	_place(dept_screen, Vector2(0, 0), Vector2(0, 1), m + sf.x, below, m + sf.x + panel_w, dock_b)
	_place(ctx, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - right_w, below, -(m + sf.z), below + 100.0)
	_place(right, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - right_w, below, -(m + sf.z), below + 100.0)
	_place(bottom, Vector2(0.5, 1), Vector2(0.5, 1), -300.0, -(m + sf.w) - 100.0, 300.0, -(m + sf.w))
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# abas de borda para reabrir (nunca duas ao mesmo tempo sobre o mesmo painel)
	tab_left.visible = not navstate.is_open and not settings.visible and not notif.visible
	tab_right.visible = navstate.is_open and not right.visible and _selection == "" and not compact and not notif.visible
	_place(tab_left, Vector2(0, 0), Vector2(0, 0), m + sf.x, below, m + sf.x + 52.0, below + 52.0)
	_place(tab_right, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - 52.0, below, -(m + sf.z), below + 52.0)
	# janelas centrais (somente configurações; os departamentos usam a gaveta)
	var ch := minf(600.0, vp.y - top_h - 120.0 - 40.0)
	var cy := (top_h - 70.0) * 0.5
	_place(settings, Vector2(0.5, 0.5), Vector2(0.5, 0.5), -280.0, -ch * 0.5 + cy, 280.0, -ch * 0.5 + cy + 100.0)
	_place(notif, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - 430.0, below, -(m + sf.z), below + 100.0)
	_place(diag_panel, Vector2(0, 1), Vector2(0, 1), m + sf.x, -(m + sf.w) - 150.0, m + sf.x + 330.0, -(m + sf.w))
	for c in [ctx, right, settings, notif, diag_panel]:
		(c as Control).reset_size()

func _place(c: Control, a_min: Vector2, a_max: Vector2, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = a_min.x
	c.anchor_top = a_min.y
	c.anchor_right = a_max.x
	c.anchor_bottom = a_max.y
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b

func set_diag_text(t: String) -> void:
	diag_label.text = t
	diag_panel.reset_size()

## Retângulos ocupados pela HUD (a câmera não deve reagir a toques dentro deles).
func blocked_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c in [top, ctx, right, bottom, dept_screen, notif, settings, tab_left, tab_right, diag_panel]:
		var ctl := c as Control
		if ctl != null and ctl.visible:
			out.append(ctl.get_global_rect())
	return out
