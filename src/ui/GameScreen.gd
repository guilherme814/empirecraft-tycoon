extends Control
## Tela principal: barra superior (caixa, data, velocidade), navegação lateral e páginas.

const PAGE_DEFS := [
	{"id": "home", "group": "Principal", "title": "Escritório", "icon": "nav_office", "script": "res://src/ui/pages/HomePage.gd"},
	{"id": "products", "group": "Principal", "title": "Desenvolver", "icon": "nav_products", "script": "res://src/ui/pages/ProductsPage.gd"},
	{"id": "stores", "group": "Principal", "title": "Minhas lojas", "icon": "nav_store", "script": "res://src/ui/pages/StoresPage.gd"},
	{"id": "research", "group": "Principal", "title": "Pesquisa e P&D", "icon": "nav_research", "script": "res://src/ui/pages/ResearchPage.gd"},
	{"id": "finance", "group": "Principal", "title": "Finanças", "icon": "nav_finance", "script": "res://src/ui/pages/FinancePage.gd"},
	{"id": "marketing", "group": "Principal", "title": "Marketing", "icon": "nav_marketing", "script": "res://src/ui/pages/MarketingPage.gd"},
	{"id": "team", "group": "Principal", "title": "Equipe / RH", "icon": "nav_team", "script": "res://src/ui/pages/TeamPage.gd"},
	{"id": "ops", "group": "Principal", "title": "Fábrica / Prod.", "icon": "nav_ops", "script": "res://src/ui/pages/OperationsPage.gd"},
	{"id": "goals", "group": "Principal", "title": "Conquistas", "icon": "trophy", "script": "res://src/ui/pages/GoalsPage.gd"},
	{"id": "dash", "group": "Mais", "title": "Resumo", "icon": "nav_dash", "script": "res://src/ui/pages/DashboardPage.gd"},
	{"id": "office", "group": "Mais", "title": "Decoração", "icon": "nav_office", "script": "res://src/ui/pages/OfficePage.gd"},
	{"id": "lab", "group": "Mais", "title": "Testes", "icon": "nav_test", "script": "res://src/ui/pages/LabPage.gd"},
	{"id": "chips", "group": "Mais", "title": "Hardware", "icon": "nav_chip", "script": "res://src/ui/pages/ChipsPage.gd"},
	{"id": "system", "group": "Mais", "title": "Sistema", "icon": "nav_system", "script": "res://src/ui/pages/SystemPage.gd"},
	{"id": "stocks", "group": "Mais", "title": "Bolsa", "icon": "nav_stocks", "script": "res://src/ui/pages/StocksPage.gd"},
	{"id": "acq", "group": "Mais", "title": "Aquisições", "icon": "nav_ops", "script": "res://src/ui/pages/AcquisitionsPage.gd"},
	{"id": "media", "group": "Mais", "title": "Mídia", "icon": "nav_media", "script": "res://src/ui/pages/MediaPage.gd"},
	{"id": "market", "group": "Mais", "title": "Mercado", "icon": "nav_market", "script": "res://src/ui/pages/MarketPage.gd"},
	{"id": "feedback", "group": "Mais", "title": "Feedback", "icon": "nav_feedback", "script": "res://src/ui/pages/FeedbackPage.gd"},
]
const SPEED_ICONS := ["pause", "speed1", "speed2", "speed3", "speed4"]

var _pages: Dictionary = {}
var _nav: Dictionary = {}
var _badges: Dictionary = {}
var _current: String = ""
var _content: Control
var _logo_v: LogoView
var _name_l: Label
var _money_l: Label
var _money_shown: float = 0.0
var _money_tween: Tween
var _date_l: Label
var _rep_l: Label
var _rp_l: Label
var _speed_btns: Array = []
var _bell: Button
var _bell_badge: Label
var _nf: String = "all"
var _toast: PanelContainer
var _toast_l: Label
var _toast_gen: int = 0
var _overlay: Control = null
var _coach: PanelContainer
var _coach_l: Label
var _coach_go: Button
var _coach_skip: Button
var _coach_key: String = ""
var _coach_host: VBoxContainer
var _coach_wrap: MarginContainer
var _title_l: Label
var _stage_l: Label
var _last_stage: int = -1
var _last_money: float = -1.0
var _title_i: TextureRect
var _stars_l: Label
var _reptitle_l: Label
var _rank_l: Label
var _level_l: Label
var _money_sub: Label
var _cust_l: Label
var _cust_sub: Label
var _stores_l: Label
var _office_l: Label
var _cust_chip: Control
var _stores_box: Control
var _top_bar: PanelContainer
var _subs: Dictionary = {}

func _ready() -> void:
	theme = Palette.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UI.background())
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)

	var root := UI.vbox(0)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_root = root
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	get_viewport().size_changed.connect(_fit_top)
	root.add_child(_build_top_bar())

	var body := UI.hbox(0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(_build_nav())
	var right := UI.vbox(0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_content = Control.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.clip_contents = true
	right.add_child(_content)
	_coach_host = right

	_build_toast()
	_build_coach()
	Clock.active = true
	Clock.set_speed(0)
	Game.ticked.connect(_on_ticked)
	Game.changed.connect(_refresh_all)
	Game.notice.connect(_on_notice)
	Game.ui_request.connect(_on_ui_request)
	Clock.speed_changed.connect(_on_speed)
	_show_page("home")
	_refresh_all()
	_on_speed(0)

var _root: Control

## Afasta o HUD de entalhes, câmeras e barras do sistema (o fundo continua em tela cheia).
func _apply_safe_area() -> void:
	if _root == null:
		return
	var m := SafeArea.current(get_viewport())
	_root.offset_left = m.x
	_root.offset_top = m.y
	_root.offset_right = -m.z
	_root.offset_bottom = -m.w

func _notification(what: int) -> void:
	# Botão "voltar" do Android: fecha o painel aberto ou abre o menu, em vez de sair do jogo.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _overlay != null and not Game.company.game_over:
			_close_overlay()
		elif _overlay == null:
			_open_menu()

func _exit_tree() -> void:
	Clock.active = false
	Clock.pause()
	if get_viewport() != null:
		for cb in [_apply_safe_area, _fit_top]:
			if get_viewport().size_changed.is_connected(cb):
				get_viewport().size_changed.disconnect(cb)
	for sig in [[Game.ticked, _on_ticked], [Game.changed, _refresh_all], [Game.notice, _on_notice], [Game.ui_request, _on_ui_request], [Clock.speed_changed, _on_speed]]:
		if sig[0].is_connected(sig[1]):
			sig[0].disconnect(sig[1])

# ───────────── construção ─────────────

func _glass(color: Color = Color(0.06, 0.1, 0.18, 0.9), pad: int = 10) -> PanelContainer:
	var p := GlassPanel.new()
	var sb := Palette.box(color, 16, pad)
	sb.border_color = Color(0.45, 0.62, 0.95, 0.28)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	return p

## Bloco de status do topo: ícone, valor grande e legenda pequena embaixo.
func _stat(icon_name: String, color: Color, value: Label, sub: Label = null, action: Callable = Callable()) -> Control:
	var g := _glass(Color(0.06, 0.1, 0.18, 0.9), 8)
	var h := UI.hbox(10)
	g.add_child(h)
	var sic := UI.icon(icon_name, 36, color)
	sic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sic)
	var v := UI.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(value)
	if sub != null:
		v.add_child(sub)
	h.add_child(v)
	if action.is_valid():
		h.add_child(UI.button("+", action, "normal", 48, 52))
	return g

func _build_top_bar() -> Control:
	var bar := PanelContainer.new()
	_top_bar = bar
	bar.add_theme_stylebox_override("panel", Palette.box(Color(0.03, 0.06, 0.12, 0.96), 0, 10))
	var h := UI.hbox(14)
	bar.add_child(h)

	# perfil da empresa (esquerda)
	var prof := _glass(Color(0.06, 0.1, 0.18, 0.9), 8)
	var ph := UI.hbox(14)
	prof.add_child(ph)
	_logo_v = LogoView.new().setup(Game.company.logo, 64.0)
	_logo_v.mouse_filter = Control.MOUSE_FILTER_STOP
	_logo_v.gui_input.connect(func(e: InputEvent):
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
			Sfx.play("nav")
			_show_page("home"))
	ph.add_child(_logo_v)
	var pv := UI.vbox(0)
	_level_l = UI.label("", 19, Palette.INFO)
	pv.add_child(_level_l)
	var nrow := UI.hbox(10)
	_name_l = UI.label(Game.company.company_name, 30, Palette.TEXT)
	nrow.add_child(_name_l)
	_stars_l = UI.label("", 24, Palette.WARN)
	nrow.add_child(_stars_l)
	pv.add_child(nrow)
	_reptitle_l = UI.label("", 20, Palette.GOOD)
	pv.add_child(_reptitle_l)
	ph.add_child(pv)
	_rank_l = UI.label("", 20, Palette.MUTED)
	_rank_l.size_flags_vertical = Control.SIZE_SHRINK_END
	ph.add_child(_rank_l)
	h.add_child(prof)
	_stage_l = Label.new()   # (estágio agora aparece em _level_l)

	# recursos (centro)
	_rp_l = UI.label("", 28, Palette.TEXT)
	h.add_child(_stat("flask", Palette.INFO, _rp_l, null, func(): _show_page("research")))
	_money_l = UI.label("", 28, Palette.GOOD)
	_money_sub = UI.label("", 18, Palette.GOOD)
	h.add_child(_stat("coin", Palette.GOOD, _money_l, _money_sub))
	_cust_l = UI.label("", 28, Palette.TEXT)
	_cust_sub = UI.label("", 18, Palette.GOOD)
	_cust_chip = _stat("users", Palette.INFO, _cust_l, _cust_sub)
	h.add_child(_cust_chip)
	_rep_l = Label.new()   # (reputação agora aparece no perfil)

	h.add_child(UI.spacer())
	_title_i = TextureRect.new()
	_title_l = Label.new()

	# data e velocidade
	_date_l = UI.label("", 26)
	var dg := _glass(Color(0.06, 0.1, 0.18, 0.9), 8)
	dg.add_child(_chip("calendar", Palette.MUTED, _date_l))
	h.add_child(dg)
	for i in SPEED_ICONS.size():
		var b := UI.button("", func(): Clock.set_speed(i), "normal", 64, 72, SPEED_ICONS[i], "nav")
		_speed_btns.append(b)
		h.add_child(b)

	# lojas e escritório
	_stores_l = UI.label("", 22, Palette.TEXT)
	_office_l = UI.label("", 22, Palette.TEXT)
	var sg := _glass(Color(0.06, 0.1, 0.18, 0.9), 8)
	var sv := UI.vbox(0)
	sv.add_child(_chip("nav_store", Palette.MUTED, _stores_l))
	sv.add_child(_chip("nav_office", Palette.MUTED, _office_l))
	sg.add_child(sv)
	_stores_box = sg
	h.add_child(sg)

	# atalhos: notificações, conquistas, configurações
	_bell = UI.button("", _open_notifs, "normal", 64, 72, "bell", "nav")
	_bell_badge = Label.new()
	_bell_badge.add_theme_font_size_override("font_size", 18)
	_bell_badge.add_theme_color_override("font_color", Color.WHITE)
	var bbs := Palette.box(Palette.BAD, 14, 2)
	bbs.content_margin_left = 8
	bbs.content_margin_right = 8
	_bell_badge.add_theme_stylebox_override("normal", bbs)
	_bell_badge.position = Vector2(42, 0)
	_bell_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bell_badge.visible = false
	_bell.add_child(_bell_badge)
	h.add_child(_bell)
	h.add_child(UI.button("", func(): _show_page("goals"), "normal", 64, 72, "trophy", "nav"))
	h.add_child(UI.button("", _open_menu, "normal", 64, 72, "gear", "nav"))
	return bar

## Barra superior responsiva: tira o que é secundário até caber na largura real da tela.
## (Mede a largura do viewport, não a da barra: a barra cresce junto com o conteúdo.)
var _fit_sig: String = ""

func _fit_top() -> void:
	if _top_bar == null or _stores_box == null:
		return
	var m := SafeArea.current(get_viewport())
	var avail := get_viewport().get_visible_rect().size.x - m.x - m.z
	var optional: Array = [_stores_box, _cust_chip, _rank_l]
	for n in optional:
		(n as Control).visible = true
	for n in optional:
		if _top_bar.get_combined_minimum_size().x <= avail:
			break
		(n as Control).visible = false

## Assinatura do que muda a largura da barra (textos dos chips e do perfil).
func _fit_signature() -> String:
	return "%s|%s|%s|%s|%d" % [_money_l.text, _cust_l.text, _rp_l.text, _rank_l.text, int(get_viewport().get_visible_rect().size.x)]

func _chip(icon_name: String, color: Color, value: Label) -> Control:
	var c := UI.hbox(8)
	var cic := UI.icon(icon_name, 28, color)
	cic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.add_child(cic)
	c.add_child(value)
	return c

## Menu lateral agrupado (Empresa / Produtos / Negócios). Pode recolher para só ícones.
const RAIL_W := 312
const RAIL_W_SMALL := 100
var _rail: PanelContainer
var _rail_heads: Array = []
var _rail_toggle: Button

func _rail_width() -> int:
	return RAIL_W_SMALL if Saves.nav_collapsed else RAIL_W

func _build_nav() -> Control:
	_rail = PanelContainer.new()
	_rail.custom_minimum_size = Vector2(_rail_width(), 0)
	var rs := Palette.box(Color(0.05, 0.09, 0.18, 0.80), 26, 10)
	rs.set_border_width_all(2)
	rs.border_color = Color(0.45, 0.62, 0.95, 0.28)
	if Saves.gfx != "eco":
		rs.shadow_color = Color(0, 0, 0, 0.35)
		rs.shadow_size = 14
	_rail.add_theme_stylebox_override("panel", rs)
	var outer := UI.vbox(0)
	_rail.add_child(outer)
	var sc := UI.scroll()
	outer.add_child(sc)
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var last_group := ""
	for d in PAGE_DEFS:
		if str(d.group) != last_group:
			last_group = str(d.group)
			var head := Label.new()
			head.text = "" if last_group == "Principal" else last_group.to_upper()
			head.add_theme_font_size_override("font_size", 20)
			head.add_theme_color_override("font_color", Palette.MUTED)
			head.custom_minimum_size = Vector2(0, 8 if last_group == "Principal" else 28)
			head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			head.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_rail_heads.append(head)
			v.add_child(head)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 70 if str(d.group) == "Principal" else 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = str(d.title)
		b.pressed.connect(func(): Sfx.play("nav"); _show_page(d.id))
		var row := UI.hbox(14)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 14
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		var ic := UI.icon(str(d.icon), 38, Palette.TEXT)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := UI.label(str(d.title), 25, Palette.TEXT)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(l)
		var sub := UI.label("", 18, Palette.MUTED)
		sub.clip_text = true
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub.visible = str(d.group) == "Principal"
		tv.add_child(sub)
		_subs[d.id] = sub
		row.add_child(tv)
		b.add_child(row)
		var badge := Label.new()
		badge.add_theme_font_size_override("font_size", 18)
		badge.add_theme_color_override("font_color", Color.WHITE)
		var bs := Palette.box(Palette.BAD, 14, 2)
		bs.content_margin_left = 9
		bs.content_margin_right = 9
		badge.add_theme_stylebox_override("normal", bs)
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)
		_nav[d.id] = b
		_badges[d.id] = badge
		_style_nav(str(d.id), false)
		v.add_child(b)
	_rail_toggle = UI.button("", _toggle_rail, "normal", 48, 0, "", "nav")
	outer.add_child(_rail_toggle)
	_apply_rail()
	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", 12)
	wrap.add_theme_constant_override("margin_top", 10)
	wrap.add_theme_constant_override("margin_right", 6)
	wrap.add_theme_constant_override("margin_bottom", 10)
	wrap.add_child(_rail)
	return wrap

func _toggle_rail() -> void:
	Saves.nav_collapsed = not Saves.nav_collapsed
	Saves.save_settings()
	_apply_rail()
	_update_coach()

func _apply_rail() -> void:
	var small := Saves.nav_collapsed
	_rail.custom_minimum_size = Vector2(_rail_width(), 0)
	_rail.size = Vector2(_rail_width(), _rail.size.y)
	for d in PAGE_DEFS:
		var b: Button = _nav[d.id]
		((b.get_child(0) as HBoxContainer).get_child(1) as Control).visible = not small
		var badge: Label = _badges[d.id]
		badge.position = Vector2(62, 0) if small else Vector2(float(_rail_width()) - 58.0, 12.0)
	var groups: Array = []
	for d in PAGE_DEFS:
		if not groups.has(str(d.group)):
			groups.append(str(d.group))
	for i in _rail_heads.size():
		(_rail_heads[i] as Label).text = "" if (small or str(groups[i]) == "Principal") else str(groups[i]).to_upper()
	_rail_toggle.text = "»" if small else "«  Recolher menu"

func _style_nav(pid: String, selected: bool) -> void:
	var b: Button = _nav[pid]
	var flat := Palette.box(Color(0, 0, 0, 0), 14, 0)
	var act := Palette.box(Color(0.1, 0.32, 0.27, 0.9), 14, 0)
	act.border_color = Palette.GOOD
	act.set_border_width_all(2)
	if Saves.gfx != "eco":
		act.shadow_color = Color(Palette.GOOD.r, Palette.GOOD.g, Palette.GOOD.b, 0.32)
		act.shadow_size = 10
	b.add_theme_stylebox_override("normal", act if selected else flat)
	b.add_theme_stylebox_override("hover", act if selected else Palette.box(Color(0.14, 0.2, 0.34, 0.8), 14, 0))
	b.add_theme_stylebox_override("pressed", Palette.box(Color(0.08, 0.26, 0.22, 0.95), 14, 0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := b.get_child(0) as HBoxContainer
	(row.get_child(0) as TextureRect).modulate = Palette.GOOD if selected else Palette.TEXT
	var tv := row.get_child(1) as VBoxContainer
	(tv.get_child(0) as Label).add_theme_color_override("font_color", Color.WHITE if selected else Palette.TEXT)
	(tv.get_child(1) as Label).add_theme_color_override("font_color", Palette.GOOD if selected else Palette.MUTED)

func _badge_count(id: String) -> int:
	var c: Company = Game.company
	var n := 0
	match id:
		"products":
			for p in c.products:
				if p.state == Product.STATE_READY:
					n += 1
		"feedback":
			n = c.requests.size()
		"lab":
			for p in c.products:
				for f in p.flaws:
					if bool(f.found) and not bool(f.fixed):
						n += 1
		"chips":
			n = 1 if c.chip_dev == null and not c.chips.is_empty() and false else 0
	return n

## Linha pequena embaixo do título de cada aba principal (dado real do jogo).
func _nav_sub(id: String) -> String:
	var c: Company = Game.company
	match id:
		"home":
			return "Matriz · %s" % str(Founding.stage(c).name)
		"products":
			var dev := 0
			var ready := 0
			for p in c.products:
				if p.state == Product.STATE_DEV:
					dev += 1
				elif p.state == Product.STATE_READY:
					ready += 1
			if ready > 0:
				return "%d pronto para lançar" % ready
			return "%d em desenv." % dev if dev > 0 else "Criar dispositivo"
		"stores":
			return "%d aberta%s" % [c.stores.size(), "" if c.stores.size() == 1 else "s"] if not c.stores.is_empty() else "Nenhuma aberta"
		"research":
			return "%s pontos" % ("∞" if c.sandbox else str(int(c.research_points)))
		"finance":
			var inc := c.income_month
			if inc <= 0.0:
				return "Sem receita no mês"
			var m := (inc - c.expense_month) / inc * 100.0
			return "Lucro %+d%%" % int(m)
		"marketing":
			return "%d campanha%s ativa%s" % [c.campaigns.size(), "" if c.campaigns.size() == 1 else "s", "" if c.campaigns.size() == 1 else "s"] if not c.campaigns.is_empty() else "Sem campanha"
		"team":
			return "%d colaborador%s" % [c.staff.size(), "" if c.staff.size() == 1 else "es"]
		"ops":
			var st := 0
			for p in c.released_products():
				st += (p as Product).stock
			return "Estoque: %s un." % Objectives.short(float(st))
		"goals":
			return "%d/%d cumpridas" % [Objectives.done_count(c), Objectives.all(c).size()]
	return ""

func _update_badges() -> void:
	for id in _subs:
		(_subs[id] as Label).text = _nav_sub(str(id))
	for id in _badges:
		var n := _badge_count(id)
		var l: Label = _badges[id]
		l.visible = n > 0
		l.text = str(n)

## Faixa do tutorial/dicas: fica embaixo do conteúdo (ocupa espaço, não cobre nada).
func _build_coach() -> void:
	_coach = PanelContainer.new()
	var st := Palette.card_box(Color("1c2a4a"), 16, 14)
	st.border_color = Palette.INFO
	st.set_border_width_all(2)
	_coach.add_theme_stylebox_override("panel", st)
	_coach.visible = false
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_bottom", 8)
	var h := UI.hbox(14)
	_coach.add_child(h)
	_coach_l = UI.wrap("", 25, Palette.TEXT)
	_coach_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coach_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_coach_l)
	_coach_go = UI.button("", func(): _coach_action(), "primary", 64, 0)
	h.add_child(_coach_go)
	_coach_skip = UI.button("", func(): _coach_dismiss(), "normal", 64, 0)
	h.add_child(_coach_skip)
	m.add_child(_coach)
	_coach_host.add_child(m)
	_coach_wrap = m

func _coach_action() -> void:
	var c: Company = Game.company
	var step := Tutorial.current(c)
	if not step.is_empty():
		_show_page(str(step.page))
	else:
		_coach_dismiss()

func _coach_dismiss() -> void:
	var c: Company = Game.company
	if Tutorial.active(c):
		Tutorial.skip(c)
	else:
		Tutorial.tip_seen(c, _current)
	_update_coach()

func _update_coach() -> void:
	var c: Company = Game.company
	if c == null or _coach == null:
		return
	Tutorial.mark_visit(c, _current)
	Tutorial.update(c)
	var step := Tutorial.current(c)
	var text := ""
	if not step.is_empty():
		text = str(step.text)
		_coach_go.text = "Ir para a aba" if str(step.page) != _current else "Entendi"
		_coach_go.visible = str(step.page) != _current
		_coach_skip.text = "Pular tutorial"
	else:
		text = Tutorial.tip_for(c, _current)
		_coach_go.visible = false
		_coach_skip.text = "Entendi"
	if _overlay != null or c.game_over:
		text = ""
	_coach.visible = text != ""
	_coach_wrap.visible = text != ""
	if text != "" and _coach_l.text != text:
		_coach_l.text = text

func _build_toast() -> void:
	_toast = PanelContainer.new()
	var ts := Palette.card_box(Palette.PANEL_ALT, 16, 18)
	ts.border_color = Palette.ACCENT.darkened(0.2)
	ts.border_width_left = 6
	_toast.add_theme_stylebox_override("panel", ts)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	_toast_l = UI.wrap("", 26, Palette.TEXT)
	_toast_l.custom_minimum_size = Vector2(560, 0)
	_toast.add_child(_toast_l)
	add_child(_toast)

# ───────────── páginas ─────────────

func _show_page(id: String) -> void:
	_current = id
	for d in PAGE_DEFS:
		if d.id == id and not _pages.has(id):
			var page: Control = (load(d.script) as GDScript).new()
			_content.add_child(page)
			_pages[id] = page
	for pid in _pages:
		_pages[pid].visible = (pid == id)
	for pid in _nav:
		_style_nav(pid, pid == id)
	if _title_l != null:
		for d in PAGE_DEFS:
			if d.id == id:
				_title_l.text = str(d.title)
				_title_i.texture = Icons.tex(str(d.icon))
	if _pages.has(id):
		var pg: Control = _pages[id]
		pg.modulate.a = 0.0
		create_tween().tween_property(pg, "modulate:a", 1.0, 0.18)
	if _pages.has(id):
		_pages[id].refresh()
	_update_coach()

## Dinheiro do topo "rola" até o valor novo (curto, para não atrasar a leitura).
func _count_money(target: float) -> void:
	if _money_tween != null and _money_tween.is_valid():
		_money_tween.kill()
	if absf(target - _money_shown) < 1.0 or absf(target - _money_shown) > absf(target) * 0.5 + 5000.0:
		_money_shown = target
		_money_l.text = Fmt.money(target)
		return
	_money_tween = create_tween()
	_money_tween.tween_method(func(v: float):
		_money_shown = v
		_money_l.text = Fmt.money(v), _money_shown, target, 0.3)

func _refresh_all() -> void:
	var c: Company = Game.company
	if c == null:
		return
	_update_coach()
	_update_badges()
	if _logo_v.logo != c.logo:
		_logo_v.setup(c.logo, 64.0)
	var unread := c.unread_count()
	_bell_badge.visible = unread > 0
	_bell_badge.text = str(mini(unread, 99))
	if c.sandbox:
		_money_l.text = "R$ ∞"
	else:
		_count_money(c.money)
	_money_l.add_theme_color_override("font_color", Palette.GOOD if c.money >= 0.0 else Palette.BAD)
	_date_l.text = Fmt.date(c.day)
	_rp_l.text = "∞" if c.sandbox else str(int(c.research_points))
	var cu := Objectives.customers(c)
	_cust_l.text = Objectives.short(float(cu.total))
	_cust_sub.text = "+%s/semana" % Objectives.short(float(cu.weekly))
	_money_sub.text = "+%s/dia" % Fmt.money(Objectives.daily_revenue(c))
	_stars_l.text = "★".repeat(clampi(int(round(c.reputation / 20.0)), 0, 5))
	_reptitle_l.text = "REPUTAÇÃO: " + Objectives.rep_title(c.reputation).to_upper()
	_rank_l.text = "Rank #%d" % Objectives.rank(c)
	var fs := _fit_signature()
	if fs != _fit_sig:
		_fit_sig = fs
		call_deferred("_fit_top")
	_stores_l.text = "%d loja%s" % [c.stores.size(), "" if c.stores.size() == 1 else "s"]
	var top_lv := 1
	for k in c.office_level:
		top_lv = maxi(top_lv, int(c.office_level[k]))
	_office_l.text = "Escritório nv. %d" % top_lv
	if _pages.has(_current):
		_pages[_current].refresh()
	var st := Founding.stage(c)
	_stage_l.text = str(st.name)
	_level_l.text = "NÍVEL %02d · %s" % [int(st.level) + 1, str(st.name).to_upper()]
	if _last_stage >= 0 and int(st.level) > _last_stage:
		Game.notice.emit("Sua empresa agora é uma %s!" % st.name, "good")
		UIFx.confetti(self, Vector2(size.x * 0.5, 160.0))
	_last_stage = int(st.level)
	if c.game_over and _overlay == null:
		_show_game_over()
	elif not c.pending_decision.is_empty() and _overlay == null:
		_show_decision()

func _on_ticked(_day: int) -> void:
	_refresh_all()

func _on_speed(i: int) -> void:
	for k in _speed_btns.size():
		Palette.style_button(_speed_btns[k], "primary" if k == i else "normal")

# ───────────── avisos e menus ─────────────

func _on_notice(text: String, kind: String) -> void:
	if kind == "good" and _money_l != null:
		UIFx.coins(self, _money_l.get_global_rect().get_center())
	_toast_l.text = text
	_toast_l.add_theme_color_override("font_color", UI.kind_color(kind))
	_toast.visible = true
	_toast.reset_size()
	_toast.position = Vector2(size.x - _toast.size.x - 24.0, 108.0)   # abaixo da barra superior, à direita
	_toast_gen += 1
	var gen := _toast_gen
	await get_tree().create_timer(3.0).timeout
	if gen == _toast_gen and is_instance_valid(_toast):
		_toast.visible = false

# ───────────── central de notificações ─────────────

func _open_notifs() -> void:
	if _overlay != null:
		return
	Clock.pause()
	_overlay = _modal("Central de notificações")
	_fill_notifs()

func _fill_notifs() -> void:
	var c: Company = Game.company
	var v: VBoxContainer = _overlay.get_meta("box")
	UI.clear(v)
	v.add_child(UI.heading("Central de notificações"))
	var chips := UI.hbox(8)
	v.add_child(chips)
	for f in [["all", "Todas"], ["good", "Boas"], ["bad", "Alertas"], ["info", "Informações"]]:
		var b := UI.button(str(f[1]), func(): _nf = str(f[0]); _fill_notifs(), "primary" if _nf == str(f[0]) else "normal", 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 22)
		chips.add_child(b)
	var sc := UI.scroll()
	sc.custom_minimum_size = Vector2(0, 420)
	v.add_child(sc)
	var list := UI.vbox(8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var entries: Array = c.log_entries.duplicate()
	entries.reverse()
	var shown := 0
	for e in entries:
		var k := str(e.kind)
		var cat := "good" if k == "good" else ("bad" if (k == "bad" or k == "warn") else "info")
		if _nf != "all" and cat != _nf:
			continue
		shown += 1
		var unread := int(e.get("n", 0)) > c.notif_seen
		var card := PanelContainer.new()
		var cs := Palette.card_box(Palette.PANEL_ALT if unread else Palette.PANEL_DEEP, 14, 12)
		cs.border_color = UI.kind_color(k) if k != "info" else Palette.INFO
		cs.border_width_left = 6
		card.add_theme_stylebox_override("panel", cs)
		var h := UI.hbox(10)
		card.add_child(h)
		h.add_child(UI.icon("bell", 28, cs.border_color))
		var t := UI.wrap(str(e.text), 24, Palette.TEXT if unread else Palette.MUTED)
		h.add_child(t)
		h.add_child(UI.label(Fmt.date(int(e.day)), 23, Palette.MUTED))
		list.add_child(card)
	if shown == 0:
		list.add_child(UI.wrap("Nenhuma notificação por aqui.", 26, Palette.MUTED))
	var row := UI.hbox(10)
	v.add_child(row)
	var mr := UI.button("Marcar como lidas", func(): c.mark_notifs_read(); _refresh_all(); _fill_notifs(), "normal", 76)
	mr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mr)
	var cl := UI.button("Limpar", func(): c.clear_notifs(); _refresh_all(); _fill_notifs(), "danger", 76)
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cl)
	v.add_child(UI.button("Fechar", func(): c.mark_notifs_read(); _close_overlay(); _refresh_all(), "primary", 84))

func _open_menu() -> void:
	if _overlay != null:
		return
	Clock.pause()
	_overlay = _modal("Menu")
	var v: VBoxContainer = _overlay.get_meta("box")
	v.add_child(UI.button("Continuar jogando", _close_overlay, "primary", 90))
	v.add_child(UI.button("Salvar", func(): Game.save(); Game.notice.emit("Jogo salvo.", "good"); _close_overlay(), "normal", 90))
	v.add_child(UI.button("Salvar e voltar ao menu", _to_menu, "normal", 90))

## Decisão pendente: o relógio pausa até o jogador escolher uma opção.
func _show_decision() -> void:
	var c: Company = Game.company
	var d := Decisions.def(str(c.pending_decision.id))
	if d.is_empty():
		c.pending_decision = {}
		return
	Clock.pause()
	_overlay = _modal(str(d.title))
	var v: VBoxContainer = _overlay.get_meta("box")
	v.add_child(UI.wrap(str(d.text), 26, Palette.TEXT))
	var opts: Array = d.options
	for i in opts.size():
		var opt: Dictionary = opts[i]
		var can := Decisions.affordable(c, opt)
		var col := UI.vbox(2)
		var b := UI.button(str(opt.label), func():
			var res := Decisions.resolve(c, i)
			_close_overlay()
			Game.notice.emit(str(res.msg), "bad" if bool(res.get("risk_hit", false)) else "info")
			Game.changed.emit(), "primary" if can else "normal", 76)
		b.disabled = not can
		col.add_child(b)
		col.add_child(UI.wrap(Decisions.describe(c, opt) + ("" if can else "\nCaixa insuficiente."), 21, Palette.MUTED if can else Palette.BAD))
		v.add_child(col)

func _show_game_over() -> void:
	Clock.pause()
	_overlay = _modal("Falência")
	var v: VBoxContainer = _overlay.get_meta("box")
	v.add_child(UI.wrap("Sua empresa não aguentou as dívidas. Dia %d (%s)." % [Game.company.day, Fmt.date(Game.company.day)], 28, Palette.TEXT))
	v.add_child(UI.button("Voltar ao menu", func(): Saves.delete_save(Game.company.sandbox); _to_menu_nosave(), "primary", 90))

func _modal(title: String) -> Control:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var card := UI.card(Palette.PANEL, 28)
	card.custom_minimum_size = Vector2(760, 0)
	center.add_child(card)
	var v := UI.vbox(16)
	card.add_child(v)
	v.add_child(UI.heading(title))
	shade.set_meta("box", v)
	return shade

func _on_ui_request(kind: String, pid: int) -> void:
	if kind.begins_with("goto_"):
		var dest := {"team": "team", "dash": "dash", "products": "products", "lab": "lab", "decor": "office", "stores": "stores", "research": "research", "system": "system"}
		var key := kind.substr(5)
		if dest.has(key):
			_show_page(str(dest[key]))
		return
	if kind == "presentation":
		_show_presentation()
		return
	var c: Company = Game.company
	var p: Product = c.get_product(pid)
	if p == null:
		return
	if kind == "reviews":
		_show_reviews(p, true)
	elif kind == "reviews_list":
		_show_reviews(p, false)
	elif kind == "launch":
		_show_launch(p)
	elif kind == "update":
		_show_update(p)
	elif kind == "teardown":
		_show_teardown(p)

func _stars(n: float) -> String:
	var full := clampi(int(round(n)), 0, 5)
	return "★".repeat(full) + "☆".repeat(5 - full)

func _score_color(score: float) -> Color:
	return Palette.GOOD if score >= 70.0 else (Palette.WARN if score >= 45.0 else Palette.BAD)

func _show_reviews(p: Product, fresh: bool) -> void:
	if _overlay != null:
		_close_overlay()
	Clock.pause()
	_overlay = _modal(("Avaliações de lançamento: %s" if fresh else "Avaliações: %s") % p.pname)
	var v: VBoxContainer = _overlay.get_meta("box")
	var top := UI.hbox(24)
	var cs := UI.vbox(2)
	cs.add_child(UI.label("Crítica", 24, Palette.MUTED))
	cs.add_child(UI.label("%d/100" % int(p.critic), 52, _score_color(p.critic)))
	top.add_child(cs)
	var cu := UI.vbox(2)
	cu.add_child(UI.label("Clientes", 24, Palette.MUTED))
	cu.add_child(UI.label("%.1f/5" % p.rating, 52, _score_color(p.rating * 20.0)))
	cu.add_child(UI.label(_stars(p.rating), 28, Palette.WARN))
	top.add_child(cu)
	v.add_child(top)
	if p.promise > 0.0:
		var ok_p := p.promise_gap <= 0.0
		v.add_child(UI.wrap("Promessa de +%d%% sobre a concorrência: %s" % [int(p.promise * 100.0), "cumprida!" if ok_p else "NÃO cumprida (reputação cai)."], 24, Palette.GOOD if ok_p else Palette.BAD))
	var sc := UI.scroll()
	sc.custom_minimum_size = Vector2(0, 520)
	v.add_child(sc)
	var list := UI.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var shown := 0
	for i in range(p.reviews.size() - 1, -1, -1):
		var r: Dictionary = p.reviews[i]
		var crit: bool = r.kind == "critica"
		var card := UI.card(Palette.PANEL_ALT, 14)
		var cv := UI.vbox(4)
		card.add_child(cv)
		var hd := UI.hbox(10)
		hd.add_child(UI.label(str(r.who), 24, Palette.ACCENT if crit else Palette.TEXT))
		hd.add_child(UI.spacer())
		if crit:
			hd.add_child(UI.label("%d/100" % int(r.stars), 26, _score_color(float(r.stars))))
		else:
			hd.add_child(UI.label(_stars(float(r.stars)), 26, Palette.WARN))
		cv.add_child(hd)
		cv.add_child(UI.wrap(str(r.text), 22, Palette.MUTED))
		list.add_child(card)
		shown += 1
		if shown >= 12:
			break
	v.add_child(UI.button("Fechar", _close_overlay, "primary", 84))

func _show_launch(p: Product) -> void:
	if _overlay != null:
		return
	var c: Company = Game.company
	Clock.pause()
	_overlay = _modal("Lançar %s" % p.pname)
	var v: VBoxContainer = _overlay.get_meta("box")
	var best := c.market.best_quality(p.category)
	var mine := c.effective_quality(p)
	var adv := mine / maxf(best, 1.0) - 1.0
	var line := "Sua qualidade: %d" % int(round(mine))
	if best > 0.0:
		line += "  ·  melhor rival: %d  (%s%d%%)" % [int(round(best)), "+" if adv >= 0.0 else "", int(round(adv * 100.0))]
	v.add_child(UI.wrap(line, 26, Palette.TEXT))
	var known := p.flaws.filter(func(f): return bool(f.found) and not bool(f.fixed)).size()
	var tested := p.tests.size()
	if known > 0:
		v.add_child(UI.wrap("%d falha(s) conhecida(s) sem correção: o lançamento será criticado." % known, 23, Palette.BAD))
	elif tested == 0:
		v.add_child(UI.wrap("Este produto não passou por nenhum ensaio. Defeitos escondidos podem aparecer só depois do lançamento.", 23, Palette.WARN))
	else:
		v.add_child(UI.wrap("%d ensaio(s) concluído(s)." % tested, 23, Palette.GOOD))
	v.add_child(UI.button("Ir ao Laboratório de testes", func(): _close_overlay(); _show_page("lab"), "info", 66))
	var fan_n := Loyalty.preorders(c, p.category)
	v.add_child(UI.wrap("Fãs (lealdade %d%%): %d pré-vendas no primeiro dia." % [int(c.loyalty), fan_n], 24, Palette.INFO))
	v.add_child(UI.wrap("Prometa uma vantagem na campanha: mais atenção no lançamento, mas se o produto não entregar, a reputação cai.", 22, Palette.MUTED))
	for pr in [0.0, 0.1, 0.25, 0.4]:
		var fee: float = float(Company.PROMISE_COSTS[pr])
		var ok_adv: bool = adv >= float(pr)
		var txt: String = "Lançar sem promessa" if pr == 0.0 else "Prometer +%d%%  ·  campanha %s  ·  %s" % [int(pr * 100.0), Fmt.money(fee), "você entrega" if ok_adv else "risco!"]
		var kind: String = "primary" if pr == 0.0 else ("good" if ok_adv else "danger")
		var b := UI.button(txt, func():
			_close_overlay()
			var res: Dictionary = c.release(p.id, -1.0, pr)
			if not res.get("ok", true):
				Game.notice.emit(str(res.get("msg", "Não foi possível lançar")), "bad")
			Game.changed.emit(), kind, 84)
		b.disabled = c.money < fee
		v.add_child(b)
	v.add_child(UI.button("Cancelar", _close_overlay, "normal", 72))

## Atualizações de software do produto: custo, efeito e motivo quando bloqueada.
func _show_update(p: Product) -> void:
	if _overlay != null:
		_close_overlay()
	var c: Company = Game.company
	Clock.pause()
	_overlay = _modal("Atualizar %s" % p.pname)
	var v: VBoxContainer = _overlay.get_meta("box")
	var own := p.os_id == "own"
	v.add_child(UI.wrap("Qualidade por atualizações: +%.1f%% · %d atualização(ões) · próximas rendem %d%% do ganho cheio%s" % [
		p.update_q * 100.0, p.updates, int(round(Updates.diminish(p) * 100.0)),
		"  ·  sistema próprio: mais barato e mais eficaz" if own else ""], 24, Palette.TEXT))
	for t in Updates.TIERS:
		var id := str(t.id)
		var why := Updates.blocker(c, p, id)
		var g := Updates.gain(c, p, id)
		var txt := "%s  ·  %s" % [str(t.name), Fmt.money(Updates.cost(c, p, id))]
		var b := UI.button(txt, func():
			var res := Updates.apply(c, p.id, id)
			_close_overlay()
			Game.notice.emit(str(res.msg), "good" if bool(res.ok) else "bad")
			Game.changed.emit(), "primary" if why == "" else "normal", 72)
		b.disabled = why != ""
		v.add_child(b)
		var info := str(t.desc)
		if g > 0.0 and id == "chip":
			info += " Ganho estimado: +%d%%." % int(round(g * 100.0))
		v.add_child(UI.wrap(info if why == "" else "%s — %s" % [info, why], 21, Palette.MUTED if why == "" else Palette.WARN))
	v.add_child(UI.button("Fechar", _close_overlay, "normal", 72))

## Desmontagem: vista explodida das peças e nota de reparabilidade.
func _show_teardown(p: Product) -> void:
	if _overlay != null:
		_close_overlay()
	var c: Company = Game.company
	Clock.pause()
	_overlay = _modal("Desmontagem: %s" % p.pname)
	var v: VBoxContainer = _overlay.get_meta("box")
	var tv := TeardownView.new()
	tv.set_layers(Teardown.layers(c, p))
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(tv)
	var score := Teardown.repair_score(p.category, p.design)
	var col := Palette.GOOD if score >= 60 else (Palette.WARN if score >= 35 else Palette.BAD)
	v.add_child(UI.kv("Reparabilidade", "%d/100" % score, col, 26))
	v.add_child(UI.bar(float(score) / 100.0, col, 12))
	v.add_child(UI.kv("Custo de componentes", Fmt.money(p.unit_cost) + " /un.", Palette.TEXT, 24))
	v.add_child(UI.wrap("Aparelhos difíceis de abrir (finos, dobráveis, vidro e cerâmica, peças avançadas) saem mais caros nos recalls: custo ×%.2f." % Teardown.recall_mult(score), 21, Palette.MUTED))
	v.add_child(UI.button("Fechar", _close_overlay, "primary", 76))

## Planejar uma apresentação ao vivo (assunto, país, formato) e assistir ao palco.
func _show_presentation() -> void:
	if _overlay != null:
		_close_overlay()
	Clock.pause()
	_overlay = _modal("Apresentação ao vivo")
	var v: VBoxContainer = _overlay.get_meta("box")
	var w := PresentationWizard.new().setup(Game.company)
	w.closed.connect(func():
		_close_overlay()
		Game.changed.emit())
	v.add_child(w)

func _close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null

func _to_menu() -> void:
	Game.save()
	_to_menu_nosave()

func _to_menu_nosave() -> void:
	get_tree().change_scene_to_file("res://src/scenes/MainMenu.tscn")
