extends Page
## Escritório (tela inicial): cena 3D da empresa em tela cheia com o HUD modular por cima.
## Direita: Mercado e rendimento, Objetivos ativos, Gestão de operações. Rodapé: Projeto atual,
## faixa Breaking News e as ações principais. Os painéis podem ser recolhidos para ver só o prédio.

static var panels_hidden: bool = false

## Medidas da área do prédio (px do canvas). A cena fica sempre dentro do "palco":
## nada de painel, cartão ou botão é desenhado por cima dele.
const TOOLS_W := 150.0       # coluna de ferramentas à esquerda do palco
const RIGHT_W := 580.0       # coluna direita (Mercado/Objetivos/Operações)
const FOOT_H := 150.0        # linha do projeto atual + ações
const FOOT_GAP := 78.0       # faixa de notícias (64) + respiro
const NARROW_STAGE := 800.0  # palco menor que isto: painéis recolhem sozinhos

var scene: OfficeScene
var art: BuildingArt          # arte pronta do prédio; só aparece se houver imagem para a fase
var _stack: Control
var _right: VBoxContainer
var _foot: Control
var _foot_row: HBoxContainer
var _tools: VBoxContainer
var _narrow: bool = false      # tela estreita: painéis laterais recolhem sozinhos
var _force_show: bool = false  # jogador pediu os painéis mesmo em tela estreita
var _market_body: VBoxContainer
var _goals_body: VBoxContainer
var _ops_body: VBoxContainer
var _proj_body: VBoxContainer
var _news_l: Label
var _toggle_b: Button
var _news_i: int = 0
var _news_t: float = 0.0
var _view: String = "3d"

func build() -> void:
	var frame := PanelContainer.new()
	var fs := Palette.box(Color("0a1426"), 22, 0)
	fs.border_color = Color("1f3358")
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
	_stack.add_child(scene)
	art = BuildingArt.new()
	art.sector_selected.connect(_on_sector)
	art.view_bias = 0.05
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stack.add_child(art)

	# ferramentas do cenário: coluna à esquerda do palco (não cobre o prédio)
	_tools = UI.vbox(10)
	_tools.position = Vector2(14, 14)
	_tools.custom_minimum_size = Vector2(TOOLS_W - 24.0, 0)
	_stack.add_child(_tools)
	_toggle_b = UI.button("Ocultar", func(): _toggle_panels(), "normal", 64, 0)
	_tools.add_child(_toggle_b)
	_tools.add_child(UI.button("Zoom +", func(): _zoom_by(1.3), "normal", 64, 0))
	_tools.add_child(UI.button("Zoom −", func(): _zoom_by(1.0 / 1.3), "normal", 64, 0))
	_tools.add_child(UI.button("Centro", func(): _center_view(), "normal", 64, 0))

	# coluna direita
	_right = UI.vbox(12)
	_right.anchor_left = 1.0
	_right.anchor_right = 1.0
	_right.anchor_top = 0.0
	_right.anchor_bottom = 1.0
	_right.offset_left = -560
	_right.offset_right = -16
	_right.offset_top = 14
	_right.offset_bottom = -78
	_stack.add_child(_right)
	_market_body = _card_in(_right, "MERCADO E RENDIMENTO")
	_goals_body = _card_in(_right, "OBJETIVOS ATIVOS")
	_ops_body = _card_in(_right, "GESTÃO DE OPERAÇÕES")

	# rodapé: projeto atual (esquerda) e ações (direita)
	_foot = Control.new()
	_foot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(_foot)
	_foot_row = UI.hbox(12)
	_foot_row.anchor_left = 0.0
	_foot_row.anchor_right = 1.0
	_foot_row.anchor_top = 1.0
	_foot_row.anchor_bottom = 1.0
	_foot_row.offset_left = 16
	_foot_row.offset_bottom = -FOOT_GAP
	_foot_row.offset_top = -(FOOT_GAP + FOOT_H)
	_foot.add_child(_foot_row)
	var pc := _glass(Color(0.06, 0.1, 0.18, 0.86))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_stretch_ratio = 3.0
	_foot_row.add_child(pc)
	# o conteúdo do projeto fica num recorte sem largura mínima: texto longo nunca empurra os botões
	var holder := Control.new()
	holder.clip_contents = true
	holder.custom_minimum_size = Vector2(0, 0)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.add_child(holder)
	_proj_body = UI.vbox(6)
	_proj_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_proj_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_proj_body)
	var make := UI.button("+  Criar dispositivo", func(): Game.ui_request.emit("goto_products", 0), "good", 92, 0)
	make.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	make.size_flags_stretch_ratio = 2.0
	_foot_row.add_child(make)
	var proto := UI.button("Prototipar", func(): Game.ui_request.emit("goto_lab", 0), "normal", 92, 190)
	_foot_row.add_child(proto)

	# faixa Breaking News
	var strip := PanelContainer.new()
	var ss := Palette.box(Color(0.04, 0.07, 0.13, 0.92), 0, 0)
	ss.border_color = Color("1f3358")
	ss.border_width_top = 2
	strip.add_theme_stylebox_override("panel", ss)
	strip.anchor_left = 0.0
	strip.anchor_right = 1.0
	strip.anchor_top = 1.0
	strip.anchor_bottom = 1.0
	strip.offset_top = -64
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.add_child(strip)
	var srow := UI.hbox(16)
	strip.add_child(srow)
	var tag := PanelContainer.new()
	var ts := Palette.box(Color("d62839"), 0, 0)
	ts.content_margin_left = 22
	ts.content_margin_right = 22
	tag.add_theme_stylebox_override("panel", ts)
	var tl := UI.label("ÚLTIMAS NOTÍCIAS", 24, Color.WHITE)
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(tl)
	srow.add_child(tag)
	_news_l = UI.label("", 25, Palette.TEXT)
	_news_l.clip_text = true
	_news_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_news_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	srow.add_child(_news_l)
	resized.connect(_on_resized)
	_on_resized()
	_apply_layout()

func _process(delta: float) -> void:
	_news_t += delta
	if _news_t >= 7.0:
		_news_t = 0.0
		_news_i += 1
		_show_news()

func _glass(color: Color) -> PanelContainer:
	var p := GlassPanel.new()
	var sb := Palette.box(color, 20, 18)
	sb.border_color = Color(0.45, 0.62, 0.95, 0.28)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	return p

func _card_in(parent: Control, title: String) -> VBoxContainer:
	var card := _glass(Color(0.06, 0.1, 0.18, 0.86))
	parent.add_child(card)
	var v := UI.vbox(8)
	card.add_child(v)
	v.add_child(UI.label(title, 22, Color("9db4dd")))
	var body := UI.vbox(7)
	v.add_child(body)
	return body

func _toggle_panels() -> void:
	if panels_hidden or (_narrow and not _force_show):
		panels_hidden = false
		_force_show = _narrow
	else:
		panels_hidden = true
		_force_show = false
	_apply_layout()

func _set_panels(hidden: bool) -> void:
	panels_hidden = hidden
	_force_show = false
	_apply_layout()

func _panels_off() -> bool:
	return panels_hidden or (_narrow and not _force_show)

## Recalcula o palco: coluna de ferramentas à esquerda, painéis à direita e a linha do
## projeto embaixo. O prédio (3D ou arte) só ocupa o que sobra.
func _apply_layout() -> void:
	var off := _panels_off()
	_right.visible = not off
	var rw := 0.0 if off else RIGHT_W
	scene.offset_left = 0.0   # a cena 3D é centrada no palco; a coluna de ferramentas fica livre à esquerda
	art.offset_left = TOOLS_W
	for n in [scene, art]:
		n.offset_right = -rw
		n.offset_top = 0.0
		n.offset_bottom = -(FOOT_GAP + FOOT_H + 10.0)
		n.call_deferred("reset_view")
	_foot_row.offset_right = -(rw + 16.0) if not off else -16.0
	_toggle_b.text = "Mostrar" if off else "Ocultar"

func _on_resized() -> void:
	if size.x < 100.0:
		return
	var stage_w := size.x - TOOLS_W - RIGHT_W
	var nw := stage_w < NARROW_STAGE
	if nw != _narrow:
		_narrow = nw
		_force_show = false
		_apply_layout()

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
	_market_body.add_child(UI.kv("Reputação", "%s  (%d/100)" % [Objectives.grade(c.reputation), int(c.reputation)], Palette.INFO, 24))
	_market_body.add_child(UI.kv("Receita média/dia", Fmt.money(_daily_revenue()), Palette.GOOD, 24))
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
	line.add_child(UI.label("Eficiência:", 24, Palette.MUTED))
	line.add_child(UI.label("%d%%" % int(eff * 100.0), 24, Palette.GOOD if eff >= 0.9 else Palette.WARN))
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
	if cur == null:
		_proj_body.add_child(UI.label("PROJETO ATUAL", 20, Color("9db4dd")))
		_proj_body.add_child(UI.wrap("Nenhum projeto em andamento.", 26, Palette.MUTED))
		_proj_body.add_child(UI.wrap("Toque em Criar dispositivo para começar um novo.", 21, Palette.MUTED))
		return
	var head := UI.hbox(12)
	head.add_child(UI.label("PROJETO", 20, Color("9db4dd")))
	head.add_child(UI.icon_label(cur.category, "%s  (%s)" % [cur.pname, GameData.category(cur.category).name], 26))
	head.add_child(UI.spacer())
	head.add_child(UI.label("%d%%" % int(cur.progress() * 100.0), 26, Palette.ACCENT))
	_proj_body.add_child(head)
	_proj_body.add_child(UI.bar(cur.progress(), Palette.ACCENT, 12))
	if cur.state == Product.STATE_READY:
		_proj_body.add_child(UI.label("Pronto: vá em Produtos para lançar.", 24, Palette.GOOD))
		return
	var bugs := c.dev_bugs(cur)
	var why := c.rush_block(cur)
	var row := UI.hbox(14)
	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.label("Erros: %d  ·  faltam %d%% do trabalho" % [bugs, int((1.0 - cur.progress()) * 100.0)], 21, Palette.BAD if bugs >= int(cur.work_required / 24.0) else Palette.MUTED))
	if why != "":
		var wl := UI.label(why, 19, Palette.MUTED)
		wl.clip_text = true
		wl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(wl)
	row.add_child(info)
	var rb := UI.button("Acelerar  (−%d pesquisa)" % int(Company.RUSH_RP), func():
		if company.rush_project(cur):
			Sfx.play("good")
		_last_sig = "\u0001"
		refresh(), "normal", 52, 0)
	rb.disabled = why != ""
	row.add_child(rb)
	_proj_body.add_child(row)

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
