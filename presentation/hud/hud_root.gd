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
signal draft_saved()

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
var rail: NavigationRail
var dept_screen: DepartmentScreens
var studio: StudioScreen
var notif: NotificationCenter
var release_center: ReleaseCenter
var analytics: AnalyticsDashboard
var settings: SettingsPanel
var tab_right: HudButton
var diag_panel: PanelContainer
var diag_label: Label
var _dirty: bool = true
var _vp_size: Vector2 = Vector2(1920, 1080)
var _selection: String = ""     # "" | "employee" | "station"
var _sel_info: Dictionary = {}
var _right_on: bool = false      # painel direito desejado pelo jogador (só com um departamento aberto)
var _shown_dept: String = ""
var _studio_open: bool = false
var _analytics_open: bool = false
var _studio_session: StudioSession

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
	rail = NavigationRail.new()
	rail.name = "NavigationRail"
	root.add_child(rail)
	rail.build()
	dept_screen = DepartmentScreens.new()
	dept_screen.name = "DepartmentScreens"
	root.add_child(dept_screen)
	dept_screen.build()
	studio = StudioScreen.new()
	studio.name = "StudioScreen"
	studio.visible = false
	root.add_child(studio)
	notif = NotificationCenter.new()
	notif.name = "NotificationCenter"
	root.add_child(notif)
	notif.build()
	release_center = ReleaseCenter.new()
	release_center.name = "ReleaseCenter"
	root.add_child(release_center)
	release_center.build()
	settings = SettingsPanel.new()
	settings.name = "SettingsPanel"
	root.add_child(settings)
	settings.build()
	tab_right = HudButton.make("chev_l", "Abrir painel", HudButton.Layout.ICON, Vector2(52, 52))
	root.add_child(tab_right)
	diag_panel = PanelContainer.new()
	diag_panel.add_theme_stylebox_override("panel", HudTheme.chip(12))
	diag_label = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	diag_panel.add_child(diag_label)
	diag_panel.visible = false
	root.add_child(diag_panel)
	analytics = AnalyticsDashboard.new()
	analytics.name = "AnalyticsDashboard"
	analytics.visible = false
	analytics.z_index = 50
	root.add_child(analytics)
	analytics.build(session)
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
		release_center.visible = false
		analytics.visible = false
		_analytics_open = false
		_studio_open = false
		settings.visible = false
		if compact:
			navstate.close()
		notif.toggle(session.state)
		_layout())
	top.settings_pressed.connect(func() -> void:
		release_center.visible = false
		analytics.visible = false
		_analytics_open = false
		_studio_open = false
		notif.visible = false
		if not settings.visible:
			navstate.close()   # um painel por vez: abrir as configurações fecha o departamento (em qualquer tela)
		settings.visible = not settings.visible
		_layout())
	top.chip_pressed.connect(func(id: String) -> void: open_department(id, CHIP_SECTION.get(id, 0)))
	rail.selected.connect(func(id: String) -> void: _select_dept(id))
	notif.read_all.connect(session.cmd_mark_notifications_read)
	notif.release_center_requested.connect(open_release_center)
	release_center.closed.connect(func() -> void: _layout())
	ctx.selection_cleared.connect(clear_selection)
	ctx.closed.connect(func() -> void: clear_selection())
	right.closed.connect(func() -> void:
		_right_on = false
		_layout())
	right.open_department.connect(func(id: String) -> void: open_department(id, 0))
	dept_screen.back_requested.connect(func() -> void: navstate.back())
	dept_screen.close_requested.connect(func() -> void: navstate.close())
	dept_screen.section_requested.connect(func(idx: int) -> void: navstate.open_section(idx))
	dept_screen.hire_requested.connect(func(id: String) -> void: session.cmd_hire(id))
	dept_screen.fire_requested.connect(func(id: String) -> void: session.cmd_fire(id))
	dept_screen.shift_requested.connect(func(id: String, shift: String) -> void: session.cmd_set_employee_shift(id, shift))
	dept_screen.schedule_requested.connect(func(id: String, schedule_id: String, hours: int) -> void: session.cmd_set_employee_schedule(id, schedule_id, hours))
	dept_screen.vacation_requested.connect(func(id: String, days: int) -> void: session.cmd_request_vacation(id, days))
	dept_screen.studio_requested.connect(open_studio)
	dept_screen.analytics_requested.connect(open_analytics)
	analytics.close_requested.connect(close_analytics)
	studio.close_requested.connect(close_studio)
	studio.draft_saved.connect(func() -> void: draft_saved.emit())
	navstate.changed.connect(_on_nav_changed)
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
	if analytics.visible:
		analytics.refresh()
	dept_screen.render(navstate, st, world)
	if navstate.is_open:
		var d := DepartmentModel.dept(navstate.dept)
		right.show_for(navstate.dept, String(d.get("label", "")), String(d.get("icon", "flask")), st, world)

# ------------------------------------------------------------------ navegação (hierarquia única: trilho lateral -> painel -> subcategorias -> conteúdo)

## Toque no trilho lateral: abre o departamento na última seção vista; tocar de novo no ativo fecha o painel.
func _select_dept(id: String) -> void:
	navstate.toggle_dept(id)

## Atalho para uma seção (chips do topo, seta do painel direito): mantém o histórico para o "voltar".
func open_department(id: String, idx: int) -> void:
	navstate.jump(id, idx)

## Abre o Studio de Smartphone no lugar do painel de departamento. O projeto em edição fica guardado enquanto o jogo roda.
func open_release_center() -> void:
	notif.visible = false
	settings.visible = false
	analytics.visible = false
	_analytics_open = false
	_studio_open = false
	release_center.open_center()
	_layout()

func open_analytics() -> void:
	if analytics == null:
		return
	_analytics_open = true
	analytics.visible = true
	analytics.refresh()
	notif.visible = false
	settings.visible = false
	release_center.visible = false
	_studio_open = false
	navstate.close()
	_layout()

func close_analytics() -> void:
	if not _analytics_open:
		return
	_analytics_open = false
	analytics.visible = false
	navstate.jump("financas", 6)
	_layout()

func open_studio() -> void:
	analytics.visible = false
	_analytics_open = false
	if _studio_session == null or _studio_session.state != session.state:
		_studio_session = StudioSession.create(session.state, null, null, session)
		if not _studio_session.ready():
			session.state.notify("Studio indisponível", _studio_session.load_error)
			_studio_session = null
			return
		studio.build(_studio_session)
	_studio_open = true
	settings.visible = false
	notif.visible = false
	navstate.close()
	_layout()

func close_studio() -> void:
	if not _studio_open:
		return
	_studio_open = false
	navstate.open_dept("produtos")

func studio_is_open() -> bool:
	return _studio_open

func _on_nav_changed() -> void:
	if release_center != null and release_center.visible:
		release_center.visible = false
	rail.set_selected(navstate.dept if navstate.is_open else "")
	if navstate.is_open:
		analytics.visible = false
		_analytics_open = false
		_studio_open = false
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
	if release_center != null:
		release_center.apply_layout()
	var vp := _logical_size()
	var was_compact := compact
	compact = HudMetrics.is_compact(vp)
	var m := 12.0
	var sf := _safe()
	var top_h := 76.0 if compact else 92.0
	top.set_compact(compact)
	if compact and not was_compact:
		_right_on = false
	# exclusão mútua dos painéis laterais do lado direito (aviso > seleção > informação do departamento)
	ctx.visible = _selection != "" and not notif.visible and not _studio_open
	right.visible = _right_on and navstate.is_open and _selection == "" and not notif.visible and not compact and not _studio_open
	# barra superior
	_place(top, Vector2(0, 0), Vector2(1, 0), m + sf.x, m + sf.y, -(m + sf.z), m + sf.y + top_h)
	var below := m + sf.y + top_h + 10.0
	var bottom_margin := m + sf.w
	# nível 1: trilho vertical; a altura dos botões se ajusta à tela para caber sem rolagem
	var rail_w := 92.0 if compact else 108.0
	var gap := 3.0 if compact else 6.0
	var avail := vp.y - below - bottom_margin
	var btn_h := clampf((avail - 16.0 - 7.0 * gap) / 8.0, 56.0, 92.0)
	rail.set_metrics(rail_w - 16.0, btn_h, gap, HudTheme.FS_SMALL if compact else HudTheme.FS_BODY)
	var rail_x := m + sf.x
	_place(rail, Vector2(0, 0), Vector2(0, 0), rail_x, below, rail_x + rail_w, below + NavigationRail.total_height(btn_h, gap))
	# níveis 2 e 3: painel acoplado ao lado do trilho (o cenário continua visível e arrastável)
	var panel_w := 600.0 if compact else 700.0
	var panel_x := rail_x + rail_w + 10.0
	studio.visible = _studio_open
	if _studio_open:
		studio.set_compact(compact)
		studio.set_narrow(vp.x < 1160.0)
		_place(studio, Vector2(0, 0), Vector2(1, 1), panel_x, below, -(m + sf.z), -bottom_margin)
	dept_screen.set_metrics(200.0 if compact else 230.0, 54.0 if compact else 58.0)
	_place(dept_screen, Vector2(0, 0), Vector2(0, 1), panel_x, below, panel_x + panel_w, -bottom_margin)
	var right_w := 340.0 if compact else 410.0
	right.custom_minimum_size.x = right_w
	ctx.custom_minimum_size.x = right_w
	_place(ctx, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - right_w, below, -(m + sf.z), below + 100.0)
	_place(right, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - right_w, below, -(m + sf.z), below + 100.0)
	# abas de borda para reabrir (nunca duas ao mesmo tempo sobre o mesmo painel)
	tab_right.visible = navstate.is_open and not right.visible and _selection == "" and not compact and not notif.visible and not _studio_open
	_place(tab_right, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - 52.0, below, -(m + sf.z), below + 52.0)
	# janelas centrais (somente configurações; os departamentos usam a gaveta)
	var max_h := vp.y - below - bottom_margin
	settings.fit(max_h)
	var cx := (rail_x + rail_w) * 0.5   # centraliza no espaço à direita do trilho
	_place(settings, Vector2(0.5, 0), Vector2(0.5, 0), -280.0 + cx, below, 280.0 + cx, below + 100.0)
	_place(notif, Vector2(1, 0), Vector2(1, 0), -(m + sf.z) - 430.0, below, -(m + sf.z), below + 100.0)
	_place(diag_panel, Vector2(0, 1), Vector2(0, 1), m + sf.x, -(m + sf.w) - 150.0, m + sf.x + 330.0, -(m + sf.w))
	analytics.visible = _analytics_open
	analytics.apply_layout(vp)
	_place(analytics, Vector2(0, 0), Vector2(1, 1), m + sf.x, m + sf.y, -(m + sf.z), -(m + sf.w))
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
	for c in [top, ctx, right, rail, dept_screen, studio, notif, settings, tab_right, diag_panel, analytics]:
		var ctl := c as Control
		if ctl != null and ctl.visible:
			out.append(ctl.get_global_rect())
	return out
