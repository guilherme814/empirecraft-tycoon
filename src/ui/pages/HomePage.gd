extends Page
## Escritório (tela inicial): cena 3D da empresa em tela cheia com o HUD modular por cima.
## Direita: Mercado e rendimento, Objetivos ativos, Gestão de operações. Rodapé: Projeto atual,
## faixa Breaking News e as ações principais. Os painéis podem ser recolhidos para ver só o prédio.

static var panels_hidden: bool = false

var scene: OfficeScene
var art: BuildingArt          # arte pronta do prédio; só aparece se houver imagem para a fase
var _stack: Control
var _right: VBoxContainer
var _foot: Control
var _market_body: VBoxContainer
var _goals_body: VBoxContainer
var _ops_body: VBoxContainer
var _proj_body: VBoxContainer
var _news_l: Label
var _toggle_b: Button
var _news_i: int = 0
var _news_t: float = 0.0
var _view: String = "3d"
var _viewport_w: float = 1920.0
var _project_panel: Control
var _actions: Control

func build() -> void:
	var frame := PanelContainer.new()
	var fs := Palette.box(Color("081629"), 22, 0)
	fs.border_color = Color("294866")
	fs.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", fs)
	frame.clip_contents = true
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(frame)
	_stack = Control.new()
	_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(_stack)
	scene = OfficeScene.new()
	scene.sector_selected.connect(_on_sector)
	scene.view_bias = 0.05
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.offset_bottom = -58
	_stack.add_child(scene)
	art = BuildingArt.new()
	art.sector_selected.connect(_on_sector)
	art.view_bias = 0.05
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.offset_bottom = -58
	_stack.add_child(art)

	# controles do cenário (canto superior esquerdo)
	var tools := UI.hbox(10)
	tools.position = Vector2(16, 14)
	_stack.add_child(tools)
	_toggle_b = UI.button("Painéis", func(): _set_panels(not panels_hidden), "normal", 54, 0)
	tools.add_child(_toggle_b)
	tools.add_child(UI.button("−", func(): _zoom_by(1.0 / 1.3), "normal", 54, 58))
	tools.add_child(UI.button("+", func(): _zoom_by(1.3), "normal", 54, 58))
	tools.add_child(UI.button("Centralizar", func(): _center_view(), "normal", 54))
	tools.add_child(UI.button("Decorar", func(): Game.ui_request.emit("goto_decor", 0), "normal", 54))

	# coluna direita
	_right = UI.vbox(10)
	_right.anchor_left = 1.0
	_right.anchor_right = 1.0
	_right.anchor_top = 0.0
	_right.anchor_bottom = 1.0
	_right.offset_left = -390
	_right.offset_right = -14
	_right.offset_top = 12
	_right.offset_bottom = -72
	_stack.add_child(_right)
	_market_body = _card_in(_right, "MERCADO E RENDIMENTO")
	_goals_body = _card_in(_right, "OBJETIVOS ATIVOS")
	_ops_body = _card_in(_right, "GESTÃO DE OPERAÇÕES")

	# rodapé: projeto atual (esquerda) e ações (direita)
	_foot = Control.new()
	_foot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(_foot)
	var pc := _glass(Color(0.045, 0.085, 0.15, 0.91))
	pc.anchor_top = 1.0
	pc.anchor_bottom = 1.0
	pc.anchor_left = 0.0
	pc.anchor_right = 0.40
	pc.offset_left = 14
	pc.offset_right = 0
	pc.offset_bottom = -72
	pc.offset_top = -238
	pc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.add_child(pc)
	_project_panel = pc
	_proj_body = UI.vbox(8)
	pc.add_child(_proj_body)

	var acts := UI.hbox(10)
	acts.anchor_left = 0.41
	acts.anchor_right = 1.0
	acts.anchor_top = 1.0
	acts.anchor_bottom = 1.0
	acts.offset_left = 0
	acts.offset_right = -410
	acts.offset_bottom = -72
	acts.offset_top = -146
	acts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.add_child(acts)
	_actions = acts
	var make := UI.button("+  Criar dispositivo", func(): Game.ui_request.emit("goto_products", 0), "good", 76, 0)
	make.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(make)
	var proto := UI.button("Prototipar", func(): Game.ui_request.emit("goto_lab", 0), "normal", 76, 180)
	acts.add_child(proto)

	# faixa Breaking News
	var strip := PanelContainer.new()
	var ss := Palette.box(Color(0.025, 0.055, 0.105, 0.96), 0, 0)
	ss.border_color = Color("1f3358")
	ss.border_width_top = 2
	strip.add_theme_stylebox_override("panel", ss)
	strip.anchor_left = 0.0
	strip.anchor_right = 1.0
	strip.anchor_top = 1.0
	strip.anchor_bottom = 1.0
	strip.offset_top = -58
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.add_child(strip)
	var srow := UI.hbox(16)
	strip.add_child(srow)
	var tag := PanelContainer.new()
	var ts := Palette.box(Color("d62839"), 0, 0)
	ts.content_margin_left = 22
	ts.content_margin_right = 22
	tag.add_theme_stylebox_override("panel", ts)
	var tl := UI.label("BREAKING NEWS", 21, Color.WHITE)
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(tl)
	srow.add_child(tag)
	_news_l = UI.label("", 21, Palette.TEXT)
	_news_l.clip_text = true
	_news_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_news_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	srow.add_child(_news_l)
	_stack.resized.connect(_layout_overlay)
	_layout_overlay()
	_set_panels(panels_hidden)

func _layout_overlay() -> void:
	if _stack == null or _right == null or _project_panel == null or _actions == null:
		return
	var w := maxf(_stack.size.x, 1.0)
	var h := maxf(_stack.size.y, 1.0)
	_viewport_w = w
	var compact := w < 1120.0
	var right_w := clampf(w * 0.27, 270.0, 390.0) if compact else 376.0
	_right.offset_left = -right_w - 14.0
	_right.offset_right = -14.0
	_right.offset_top = 10.0
	_right.offset_bottom = -150.0 if compact else -72.0
	_right.visible = not panels_hidden
	if compact:
		# Em paisagem estreita, os cartões de projeto e ações ocupam faixas separadas.
		_project_panel.anchor_left = 0.02
		_project_panel.anchor_right = 1.0
		_project_panel.offset_left = 0.0
		_project_panel.offset_right = -(right_w + 26.0)
		_project_panel.offset_top = -250.0 if h >= 620.0 else -205.0
		_project_panel.offset_bottom = -136.0 if h >= 620.0 else -118.0
		_actions.anchor_left = 0.02
		_actions.anchor_right = 0.98
		_actions.offset_left = 0.0
		_actions.offset_right = 0.0
		_actions.offset_top = -130.0 if h >= 620.0 else -112.0
		_actions.offset_bottom = -70.0
	else:
		_project_panel.anchor_left = 0.0
		_project_panel.anchor_right = 0.40
		_project_panel.offset_left = 14.0
		_project_panel.offset_right = 0.0
		_project_panel.offset_top = -238.0
		_project_panel.offset_bottom = -72.0
		_actions.anchor_left = 0.41
		_actions.anchor_right = 1.0
		_actions.offset_left = 0.0
		_actions.offset_right = -410.0
		_actions.offset_top = -146.0
		_actions.offset_bottom = -72.0
	var reserve := right_w + (26.0 if compact else 190.0)
	scene.offset_right = 0.0 if panels_hidden else -reserve
	art.offset_right = scene.offset_right

func _process(delta: float) -> void:
	_news_t += delta
	if _news_t >= 7.0:
		_news_t = 0.0
		_news_i += 1
		_show_news()

func _glass(color: Color) -> PanelContainer:
	var p := GlassPanel.new()
	var sb := Palette.box(color, 18, 14)
	sb.border_color = Color(0.48, 0.72, 0.92, 0.24)
	sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	return p

func _card_in(parent: Control, title: String) -> VBoxContainer:
	var card := _glass(Color(0.06, 0.1, 0.18, 0.86))
	parent.add_child(card)
	var v := UI.vbox(8)
	card.add_child(v)
	v.add_child(UI.label(title, 19, Color("9db4dd")))
	var body := UI.vbox(7)
	v.add_child(body)
	return body

func _set_panels(hidden: bool) -> void:
	panels_hidden = hidden
	_right.visible = not hidden
	_layout_overlay()
	scene.call_deferred("reset_view")
	art.call_deferred("reset_view")
	_toggle_b.text = "Mostrar painéis" if hidden else "Ocultar painéis"

# ---- dados ----------------------------------------------------------------

func _daily_revenue() -> float:
	return Objectives.daily_revenue(company)

func _best_seller() -> Product:
	var best: Product = null
	for p in company.released_products():
		if best == null or (p as Product).ema_units > best.ema_units:
			best = p
	return best

func _efficiency() -> float:
	var sold := 0.0
	var lost := 0.0
	for p in company.released_products():
		sold += (p as Product).ema_units + (p as Product).store_ema
		lost += (p as Product).lost_ema
	return 1.0 if sold + lost <= 0.01 else clampf(sold / (sold + lost), 0.0, 1.0)

func _active_sectors() -> int:
	var n := 0
	for pr in GameData.professions():
		if not company.staff_of(str(pr.id)).is_empty():
			n += 1
	return n

func signature() -> String:
	var c := company
	var dev := ""
	for p in c.products:
		if p.state == Product.STATE_DEV:
			dev += "%d:%d:%d|" % [p.id, int(p.progress() * 100.0), p.rushes]
			break
	var goals := ""
	for o in Objectives.active(c, 2):
		goals += "%s%d," % [o.id, int(float(o.progress) * 20.0)]
	return "%d|%s|%s|%d|%d" % [c.day, dev, goals, int(c.research_points), c.staff.size()]

func rebuild() -> void:
	var c := company
	art.gfx = Saves.gfx
	art.sync(c)
	scene.visible = not art.active
	if not art.active:
		scene.sync(c)
	_fill_market(c)
	_fill_goals(c)
	_fill_ops(c)
	_fill_project(c)
	_show_news()

func _fill_market(c: Company) -> void:
	UI.clear(_market_body)
	_market_body.add_child(_kv_bar("Lealdade da marca", "%d%%  %s" % [int(c.loyalty), Loyalty.tier(c.loyalty)], c.loyalty / 100.0, Palette.GOOD))
	_market_body.add_child(UI.kv("Reputação", "%s  (%d/100)" % [Objectives.grade(c.reputation), int(c.reputation)], Palette.INFO, 21))
	_market_body.add_child(UI.kv("Receita diária", Fmt.money(_daily_revenue()), Palette.GOOD, 21))
	var b := _best_seller()
	var bt := "Nenhum ainda"
	if b != null:
		bt = "%s  (+%s/dia)" % [b.pname, Fmt.money(b.ema_units * b.price)]
	_market_body.add_child(UI.kv("Mais vendido", bt, Palette.TEXT, 24))

func _kv_bar(key: String, value: String, v01: float, color: Color) -> Control:
	var v := UI.vbox(4)
	v.add_child(UI.kv(key, value, color, 24))
	v.add_child(UI.bar(v01, color, 10))
	return v

func _fill_goals(c: Company) -> void:
	UI.clear(_goals_body)
	var act := Objectives.active(c, 2)
	if act.is_empty():
		_goals_body.add_child(UI.label("Todos os objetivos cumpridos!", 24, Palette.GOOD))
		return
	for o in act:
		var line := UI.hbox(10)
		line.add_child(UI.label(str(o.title), 23, Palette.TEXT))
		line.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.get_child(0).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(UI.label("%d%%" % int(float(o.progress) * 100.0), 22, Palette.ACCENT))
		_goals_body.add_child(line)
		_goals_body.add_child(UI.bar(float(o.progress), Palette.ACCENT, 8))

func _fill_ops(c: Company) -> void:
	UI.clear(_ops_body)
	var eff := _efficiency()
	var line := UI.hbox(10)
	line.add_child(UI.label("Eficiência:", 21, Palette.MUTED))
	line.add_child(UI.label("%d%%" % int(eff * 100.0), 21, Palette.GOOD if eff >= 0.9 else Palette.WARN))
	line.add_child(UI.spacer())
	line.add_child(UI.label("%d setores ativos" % _active_sectors(), 22, Palette.TEXT))
	_ops_body.add_child(line)
	var tabs := UI.hbox(8)
	for t in [["3d", "3D"], ["data", "Dados"], ["team", "Equipe"]]:
		var key: String = t[0]
		var b := UI.button(str(t[1]), func(): _pick_view(key), "info" if _view == key else "normal", 60, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	_ops_body.add_child(tabs)

func _pick_view(key: String) -> void:
	_view = key
	match key:
		"data": Game.ui_request.emit("goto_dash", 0)
		"team": Game.ui_request.emit("goto_team", 0)
		_: _center_view()
	_last_sig = "\u0001"
	refresh()

func _fill_project(c: Company) -> void:
	UI.clear(_proj_body)
	var cur: Product = null
	for p in c.products:
		if p.state == Product.STATE_DEV or p.state == Product.STATE_READY:
			cur = p
			break
	_proj_body.add_child(UI.label("PROJETO ATUAL", 22, Color("9db4dd")))
	if cur == null:
		_proj_body.add_child(UI.label("Nenhum projeto em andamento.", 26, Palette.MUTED))
		_proj_body.add_child(UI.label("Toque em Criar dispositivo para começar um novo.", 22, Palette.MUTED))
		return
	var head := UI.hbox(12)
	head.add_child(UI.icon_label(cur.category, "%s  (%s)" % [cur.pname, GameData.category(cur.category).name], 28))
	head.add_child(UI.spacer())
	head.add_child(UI.label("%d%%" % int(cur.progress() * 100.0), 28, Palette.ACCENT))
	_proj_body.add_child(head)
	_proj_body.add_child(UI.bar(cur.progress(), Palette.ACCENT, 14))
	if cur.state == Product.STATE_READY:
		_proj_body.add_child(UI.label("Pronto: vá em Produtos para lançar.", 24, Palette.GOOD))
		return
	var bugs := c.dev_bugs(cur)
	var row := UI.hbox(12)
	row.add_child(UI.label("Erros: %d" % bugs, 23, Palette.BAD if bugs >= int(cur.work_required / 24.0) else Palette.MUTED))
	row.add_child(UI.spacer())
	row.add_child(UI.label("Faltam %d%% do trabalho" % int((1.0 - cur.progress()) * 100.0), 23, Palette.MUTED))
	_proj_body.add_child(row)
	var why := c.rush_block(cur)
	var txt := "Acelerar projeto  (−%d pesquisa)" % int(Company.RUSH_RP)
	var rb := UI.button(txt, func():
		if company.rush_project(cur):
			Sfx.play("good")
		_last_sig = "\u0001"
		refresh(), "normal", 56, 0)
	rb.disabled = why != ""
	_proj_body.add_child(rb)
	if why != "":
		_proj_body.add_child(UI.label(why, 20, Palette.MUTED))

func _show_news() -> void:
	var hs: Array = company.market.headlines
	if hs.is_empty():
		_news_l.text = "Sem notícias por enquanto. O mercado está calmo."
		return
	var h: Dictionary = hs[hs.size() - 1 - (_news_i % mini(hs.size(), 6))]
	_news_l.text = "%s: %s" % [str(Media.KINDS.get(str(h.kind), {}).get("name", "Notícia")), str(h.title)]
	_news_l.modulate.a = 0.0
	create_tween().tween_property(_news_l, "modulate:a", 1.0, 0.4)


## Toque num setor do prédio: abre a aba do setor; setor bloqueado mostra o que falta para liberar.
func _on_sector(id: String) -> void:
	if id.begins_with("locked_"):
		var step := int(id.substr(7)) + 1
		Game.notice.emit("Setor bloqueado: exige %s." % Sectors.unlock_text(step), "bad")
		return
	for d in Sectors.DEFS:
		if str(d.id) == id:
			Sfx.play("nav")
			Game.ui_request.emit("goto_" + str(d.page), 0)
			return


func _zoom_by(f: float) -> void:
	if art.active:
		art.set_zoom(art.zoom * f)
	else:
		scene.set_zoom(scene.zoom * f)

func _center_view() -> void:
	if art.active:
		art.reset_view()
	else:
		scene.reset_view()
