class_name TopStatusBar
extends PanelContainer
## Barra superior: logotipo, controle de tempo, data, saldo, ações, P&D, funcionários, notificações e configurações.
## Só mostra dados do CompanyState; envia comandos por sinais.

signal menu_pressed()
signal pause_pressed()
signal speed_pressed(s: int)
signal notifications_pressed()
signal settings_pressed()
signal chip_pressed(dept_id: String)

var logo: BrandLogo
var b_menu: HudButton
var b_pause: HudButton
var b_speed: Array[HudButton] = []
var b_bell: HudButton
var b_gear: HudButton
var chip_date: StatChip
var chip_money: StatChip
var chip_stock: StatChip
var chip_rd: StatChip
var chip_emp: StatChip
var _bar_rd: Control
var _rd_progress: float = 0.0

class MiniBar extends Control:
	var value: float = 0.0
	func _draw() -> void:
		var r := Rect2(Vector2(0, size.y * 0.5 - 4), Vector2(size.x, 8))
		draw_rect(r, Color(1, 1, 1, 0.12))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(value, 0.0, 1.0), r.size.y)), HudTheme.CYAN)

func build() -> void:
	add_theme_stylebox_override("panel", HudTheme.panel(24))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	add_child(h)
	b_menu = HudButton.make("menu", "Menu", HudButton.Layout.ICON, Vector2(60, 60))
	b_menu.pressed.connect(func() -> void: menu_pressed.emit())
	h.add_child(b_menu)
	logo = BrandLogo.new()
	h.add_child(logo)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(8, 0)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	# controle de tempo
	var tc := PanelContainer.new()
	tc.add_theme_stylebox_override("panel", HudTheme.chip(18))
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 4)
	tc.add_child(th)
	b_pause = HudButton.make("pause", "Pausar", HudButton.Layout.ICON, Vector2(54, 54))
	b_pause.pressed.connect(func() -> void: pause_pressed.emit())
	th.add_child(b_pause)
	var kinds := ["play", "ff", ""]
	var caps := ["Velocidade 1x", "Velocidade 2x", "Velocidade 3x"]
	for i in 3:
		var lay := HudButton.Layout.ICON if kinds[i] != "" else HudButton.Layout.TEXT
		var sb := HudButton.make(kinds[i], caps[i], lay, Vector2(54, 54))
		if kinds[i] == "":
			sb.caption = "3x"
			sb.font_size = HudTheme.FS_BODY
		var spd := i + 1
		sb.pressed.connect(func() -> void: speed_pressed.emit(spd))
		th.add_child(sb)
		b_speed.append(sb)
	h.add_child(tc)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(fill)
	chip_date = StatChip.make("calendar")
	chip_money = StatChip.make("wallet")
	chip_stock = StatChip.make("chart", HudTheme.GREEN)
	chip_rd = StatChip.make("flask")
	for c in [chip_date, chip_money, chip_stock, chip_rd]:
		h.add_child(c)
	# barra de progresso de P&D dentro do chip
	_bar_rd = MiniBar.new()
	_bar_rd.custom_minimum_size = Vector2(90, 14)
	_bar_rd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	((chip_rd.get_child(0) as HBoxContainer).get_child(1) as VBoxContainer).add_child(_bar_rd)
	chip_stock.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			chip_pressed.emit("mercado"))
	chip_rd.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			chip_pressed.emit("tecnologia"))
	chip_money.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			chip_pressed.emit("financas"))
	var fill2 := Control.new()
	fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(fill2)
	chip_emp = StatChip.make("user", HudTheme.TEXT)
	chip_emp.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			chip_pressed.emit("equipe"))
	h.add_child(chip_emp)
	b_bell = HudButton.make("bell", "Notificações", HudButton.Layout.ICON, Vector2(60, 60))
	b_bell.pressed.connect(func() -> void: notifications_pressed.emit())
	h.add_child(b_bell)
	b_gear = HudButton.make("gear", "Configurações", HudButton.Layout.ICON, Vector2(60, 60))
	b_gear.pressed.connect(func() -> void: settings_pressed.emit())
	h.add_child(b_gear)

func set_compact(c: bool) -> void:
	logo.compact = c
	for ch in [chip_date, chip_money, chip_stock, chip_rd, chip_emp]:
		(ch as StatChip).set_compact(c)

func refresh(st: CompanyState) -> void:
	chip_date.set_values(st.day_label(), st.month_label())
	var dcol := HudTheme.MUTED
	if st.daily_delta > 0:
		dcol = HudTheme.POS
	elif st.daily_delta < 0:
		dcol = HudTheme.NEG
	chip_money.set_values(HudFormat.usd(st.money), HudFormat.usd_delta_per_day(st.daily_delta), dcol)
	if st.stock_price < 0.0:
		chip_stock.set_values("Ações", "Sem cotação")
	else:
		var up := st.stock_change_pct >= 0.0
		chip_stock.set_values("US$ %.2f" % st.stock_price, HudFormat.pct(st.stock_change_pct, true), HudTheme.POS if up else HudTheme.NEG)
	chip_rd.set_values("P&D (%d)" % st.research_count, "")
	var prog := 0.0
	if not st.research_active.is_empty():
		prog = float(st.research_active.get("progress", 0.0))
	(_bar_rd as MiniBar).value = prog
	_bar_rd.queue_redraw()
	chip_emp.set_values(HudFormat.count(st.employee_count()), "")
	b_bell.badge = st.unread_count()
	b_pause.active = st.paused
	for i in 3:
		b_speed[i].active = (not st.paused) and st.speed == i + 1
