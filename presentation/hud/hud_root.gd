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
var current: String = "geral"
var compact: bool = false
var ui_scale: float = 1.0
var force_scale: float = 0.0     # >0 força a escala (testes e capturas); 0 = automático pelo dispositivo

var root: Control
var top: TopStatusBar
var nav: LeftNavigation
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
	nav = LeftNavigation.new()
	nav.name = "LeftNavigation"
	root.add_child(nav)
	nav.build()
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
	_select_dept("geral", false)
	if is_inside_tree():
		_apply_device_scale()
		get_viewport().size_changed.connect(func() -> void: _dirty = true)
		_layout()
		_refresh()

func _wire() -> void:
	top.menu_pressed.connect(func() -> void:
		nav.set_expanded(not nav.expanded, nav.btn_size)
		_layout())
	top.pause_pressed.connect(session.cmd_toggle_pause)
	top.speed_pressed.connect(session.cmd_set_speed)
	top.notifications_pressed.connect(func() -> void:
		settings.visible = false
		notif.toggle(session.state))
	top.settings_pressed.connect(func() -> void:
		notif.visible = false
		dept_screen.visible = false
		settings.visible = not settings.visible
		_layout())
	top.chip_pressed.connect(func(id: String) -> void: _select_dept(id, true))
	nav.selected.connect(func(id: String) -> void: _select_dept(id, true))
	bottom.selected.connect(func(id: String) -> void: _select_dept(id, true))
	notif.read_all.connect(session.cmd_mark_notifications_read)
	ctx.section_requested.connect(func(id: String, idx: int) -> void: open_department(id, idx))
	ctx.selection_cleared.connect(clear_selection)
	ctx.closed.connect(func() -> void: _layout())
	right.closed.connect(func() -> void: _layout())
	right.open_department.connect(func(id: String) -> void: open_department(id, 0))
	dept_screen.closed.connect(func() -> void: _layout())
	tab_left.pressed.connect(func() -> void:
		ctx.visible = true
		if compact:
			right.visible = false
		_layout())
	tab_right.pressed.connect(func() -> void:
		right.visible = true
		if compact:
			ctx.visible = false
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
	if _selection == "":
		_show_dept_panels()
	if notif.visible:
		notif.refresh(st)
	dept_screen.refresh(st, world)

func _show_dept_panels() -> void:
	var st := session.state
	var overview := current == "geral"
	var id := "sede" if overview else current
	var d := DepartmentModel.dept(id)
	ctx.show_department(id, String(d.get("label", "")), String(d.get("icon", "building")), st, world, overview)
	right.show_for(current, String(d.get("label", "")), String(d.get("icon", "flask")), st, world)

# ------------------------------------------------------------------ navegação

func _select_dept(id: String, user: bool) -> void:
	current = id
	_selection = ""
	nav.set_selected(id)
	bottom.set_selected("sede" if id == "geral" else id)
	if dept_screen.visible:
		dept_screen.visible = false
	if user:
		ctx.visible = true
		right.visible = not compact
	elif compact:
		ctx.visible = false
		right.visible = false
	_show_dept_panels()
	_layout()

func open_department(id: String, idx: int) -> void:
	settings.visible = false
	notif.visible = false
	dept_screen.open(id, idx, session.state, world)
	if compact:
		ctx.visible = false
		right.visible = false
	_layout()

# ------------------------------------------------------------------ seleção vinda do mundo 3D

func select_employee(info: Dictionary) -> void:
	_selection = "employee"
	_sel_info = info
	ctx.visible = true
	ctx.show_employee(info)
	_layout()

func select_station(info: Dictionary) -> void:
	_selection = "station"
	_sel_info = info
	ctx.visible = true
	ctx.show_station(info)
	_layout()

func select_building() -> void:
	clear_selection()
	_select_dept("geral", true)

func clear_selection() -> void:
	if _selection == "":
		return
	_selection = ""
	_show_dept_panels()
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
	var btn := 46.0 if compact else 64.0
	top.set_compact(compact)
	nav.set_expanded(nav.expanded, btn)
	bottom.set_metrics(104.0 if compact else 140.0, 72.0 if compact else 88.0, HudTheme.FS_SMALL if compact else HudTheme.FS_BODY)
	if compact != was_compact and compact:
		ctx.visible = false
		right.visible = false
	# barra superior
	_place(top, Vector2(0, 0), Vector2(1, 0), m + sf.x, m + sf.y, -(m + sf.z), m + sf.y + top_h)
	var below := m + sf.y + top_h + 10.0
	_place(nav, Vector2(0, 0), Vector2(0, 0), m + sf.x, below, m + sf.x + 80.0, below + 100.0)
	var nav_w := nav.get_combined_minimum_size().x
	var ctx_w := 360.0 if compact else 430.0
	var right_w := 340.0 if compact else 410.0
	ctx.custom_minimum_size.x = ctx_w
	right.custom_minimum_size.x = right_w
	var cx := m + sf.x + nav_w + 10.0
	_place(ctx, Vector2(0, 0), Vector2(0, 0), cx, below, cx + ctx_w, below + 100.0)
	_place(right, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - right_w, below, -(m + sf.z), below + 100.0)
	_place(bottom, Vector2(0.5, 1), Vector2(0.5, 1), -300.0, -(m + sf.w) - 100.0, 300.0, -(m + sf.w))
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tab_left.visible = not ctx.visible
	tab_right.visible = not right.visible
	_place(tab_left, Vector2(0, 0), Vector2(0, 0), cx, below, cx + 52.0, below + 52.0)
	_place(tab_right, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - 52.0, below, -(m + sf.z), below + 52.0)
	# janelas centrais
	var cw := minf(1020.0, vp.x - 2.0 * (m + 140.0))
	var ch := minf(600.0, vp.y - top_h - 120.0 - 40.0)
	var cy := (top_h - 70.0) * 0.5
	_place(dept_screen, Vector2(0.5, 0.5), Vector2(0.5, 0.5), -cw * 0.5, -ch * 0.5 + cy, cw * 0.5, ch * 0.5 + cy)
	_place(settings, Vector2(0.5, 0.5), Vector2(0.5, 0.5), -280.0, -ch * 0.5 + cy, 280.0, -ch * 0.5 + cy + 100.0)
	_place(notif, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - 430.0, below, -(m + sf.z), below + 100.0)
	_place(diag_panel, Vector2(0, 1), Vector2(0, 1), m + sf.x, -(m + sf.w) - 150.0, m + sf.x + 330.0, -(m + sf.w))
	dept_screen.custom_minimum_size = Vector2(cw, ch)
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
	for c in [top, nav, ctx, right, bottom, dept_screen, notif, settings, tab_left, tab_right, diag_panel]:
		var ctl := c as Control
		if ctl != null and ctl.visible:
			out.append(ctl.get_global_rect())
	return out
