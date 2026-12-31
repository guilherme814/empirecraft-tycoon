class_name AnalyticsDashboard
extends PanelContainer
## Central de indicadores financeiros, operacionais, comerciais e de pessoas.

signal close_requested()

const GROUPS := [
	{"id": "growth", "label": "Crescimento"},
	{"id": "finance", "label": "Finanças e impostos"},
	{"id": "market", "label": "Mercado e produtos"},
	{"id": "operations", "label": "Operações"},
	{"id": "people", "label": "Pessoas e jornadas"}
]
const PERIODS := [
	{"days": 30, "label": "30 dias"},
	{"days": 90, "label": "90 dias"},
	{"days": 365, "label": "12 meses"},
	{"days": 1095, "label": "Tudo"}
]

var session: GameSession
var period_days: int = 90
var active_group: String = "growth"
var compact: bool = false
var _data: Dictionary = {}
var _kpi_grid: GridContainer
var _chart_grid: GridContainer
var _period_buttons: Dictionary = {}
var _group_buttons: Dictionary = {}
var _range_label: Label
var _count_label: Label
var _built: bool = false

func build(game_session: GameSession) -> void:
	session = game_session
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", HudTheme.panel(24, Color(0.018, 0.045, 0.065, 0.98)))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	root.add_child(_build_header())
	root.add_child(_build_periods())
	root.add_child(_build_groups())
	_kpi_grid = GridContainer.new()
	_kpi_grid.name = "IndicadoresPrincipais"
	_kpi_grid.columns = 4
	_kpi_grid.add_theme_constant_override("h_separation", 8)
	_kpi_grid.add_theme_constant_override("v_separation", 8)
	root.add_child(_kpi_grid)
	var scroll := ScrollContainer.new()
	scroll.name = "GraficosScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_chart_grid = GridContainer.new()
	_chart_grid.name = "Graficos"
	_chart_grid.columns = 2
	_chart_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chart_grid.add_theme_constant_override("h_separation", 10)
	_chart_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_chart_grid)
	_built = true
	refresh()

func _build_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 1)
	titles.add_child(HudTheme.label("CENTRAL DE DESEMPENHO", HudTheme.FS_TITLE + 3, HudTheme.TEXT))
	_range_label = HudTheme.label("Indicadores consolidados da campanha", HudTheme.FS_SMALL, HudTheme.MUTED)
	titles.add_child(_range_label)
	row.add_child(titles)
	var close := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(56, 56))
	close.name = "FecharAnalise"
	close.pressed.connect(func() -> void: close_requested.emit())
	row.add_child(close)
	return row

func _build_periods() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(HudTheme.label("PERÍODO", HudTheme.FS_SMALL, HudTheme.MUTED))
	for period in PERIODS:
		var days := int(period.days)
		var btn := HudButton.make("", String(period.label), HudButton.Layout.TEXT, Vector2(104, 48))
		btn.name = "Periodo_%d" % days
		btn.radius = 12
		btn.outlined = true
		btn.active = days == period_days
		btn.pressed.connect(func() -> void: set_period(days))
		_period_buttons[days] = btn
		row.add_child(btn)
	_count_label = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_count_label)
	return row

func _build_groups() -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	for group in GROUPS:
		var id := String(group.id)
		var btn := HudButton.make("", String(group.label), HudButton.Layout.TEXT, Vector2(0, 50))
		btn.name = "Grupo_" + id
		btn.radius = 13
		btn.outlined = true
		btn.custom_minimum_size = Vector2(160, 50)
		btn.active = id == active_group
		btn.pressed.connect(func() -> void: select_group(id))
		_group_buttons[id] = btn
		row.add_child(btn)
	return row

func apply_layout(viewport_size: Vector2) -> void:
	compact = viewport_size.x < 920.0 or viewport_size.y < 650.0
	if _built:
		_kpi_grid.columns = 2 if compact else 4
		_chart_grid.columns = 1 if compact else 2
		for btn in _period_buttons.values():
			(btn as Control).custom_minimum_size.x = 76.0 if compact else 104.0
		for btn in _group_buttons.values():
			(btn as Control).custom_minimum_size = Vector2(122.0 if compact else 160.0, 48.0 if compact else 50.0)
		_count_label.visible = not compact

func set_period(days: int) -> void:
	period_days = clampi(days, 30, 1095)
	refresh()

func select_group(group_id: String) -> void:
	for group in GROUPS:
		if String(group.id) == group_id:
			active_group = group_id
			refresh()
			return

func refresh() -> void:
	if not _built or session == null:
		return
	_data = session.query_analytics(period_days)
	for days in _period_buttons:
		(_period_buttons[days] as HudButton).active = int(days) == period_days
	for group_id in _group_buttons:
		(_group_buttons[group_id] as HudButton).active = String(group_id) == active_group
	_range_label.text = "%s — %s · %d dias selecionados" % [
		String(_data.get("period_start", "—")), String(_data.get("period_end", "—")), period_days]
	_count_label.text = "%d dias de dados · %d fechamentos mensais" % [
		int(_data.get("data_points", 0)), int(_data.get("monthly_points", 0))]
	_render_kpis()
	_render_charts()

func _render_kpis() -> void:
	for child in _kpi_grid.get_children():
		_kpi_grid.remove_child(child)
		child.queue_free()
	for kpi in _data.get("kpis", []):
		_kpi_grid.add_child(_kpi_card(kpi))

func _kpi_card(kpi: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", HudTheme.chip(15))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	box.add_child(HudTheme.label(String(kpi.get("label", "")), HudTheme.FS_SMALL, HudTheme.MUTED))
	var fmt := String(kpi.get("format", "integer"))
	var value := float(kpi.get("value", 0.0))
	var value_text := _format_kpi(value, fmt)
	var number := HudTheme.label(value_text, HudTheme.FS_TITLE + 1, HudTheme.TEXT)
	number.add_theme_font_size_override("font_size", HudTheme.FS_TITLE + (0 if compact else 3))
	box.add_child(number)
	var delta := float(kpi.get("delta", 0.0))
	var delta_text := ("+" if delta > 0.0 else "") + _format_kpi(delta, fmt) + " vs. dia anterior"
	var delta_color := HudTheme.POS if delta > 0.0 else (HudTheme.NEG if delta < 0.0 else HudTheme.MUTED)
	box.add_child(HudTheme.label(delta_text, HudTheme.FS_SMALL - 2, delta_color))
	return card

func _render_charts() -> void:
	for child in _chart_grid.get_children():
		_chart_grid.remove_child(child)
		child.queue_free()
	for group in _data.get("groups", []):
		if String(group.get("id", "")) != active_group:
			continue
		for chart_def in group.get("charts", []):
			_chart_grid.add_child(_chart_card(chart_def))
		return

func _chart_card(definition: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", HudTheme.chip(18))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 252)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	box.add_child(HudTheme.label(String(definition.get("title", "")), HudTheme.FS_BODY, HudTheme.TEXT))
	var subtitle := HudTheme.label(String(definition.get("subtitle", "")), HudTheme.FS_SMALL - 2, HudTheme.MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(subtitle)
	var graph := AnalyticsChart.new()
	graph.name = "Grafico_" + String(definition.get("id", "chart"))
	graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graph.custom_minimum_size = Vector2(0, 195)
	graph.set_chart(definition)
	box.add_child(graph)
	return card

static func _format_kpi(value: float, value_format: String) -> String:
	match value_format:
		"money":
			return MoneyText.usd(int(round(value)))
		"percent":
			return "%.1f%%" % value
		"decimal":
			return "%.1f" % value
		"rating":
			return "%.1f / 5" % value
		"runway":
			return "Sem queima" if value < 0.0 else "%.0f dias" % value
		_:
			return HudFormat.count(int(round(value)))
