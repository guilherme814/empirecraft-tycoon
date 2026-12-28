extends Page
## Mídia: jornal do setor com notícias ligadas a fatos reais, tecnologia, negociações e rankings.
## Notícias não dão dinheiro: mudam a percepção das marcas, que pesa pouco na demanda.

const TABS := ["Notícias", "Tecnologia", "Negociações", "Rankings"]
const TAB_KIND := ["", "tecnologia", "negocio", ""]
const MAX_SHOWN := 24

var _body: VBoxContainer
var _tab: int = 0
var _cat: String = ""

func build() -> void:
	var sc := UI.scroll()
	add_child(sc)
	_body = UI.vbox(14)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_body)

func signature() -> String:
	var m := company.market
	return "%d|%d|%s|%d|%d" % [m.headlines.size(), _tab, _cat, int(company.reputation), company.day / 15]

func rebuild() -> void:
	UI.clear(_body)
	var row := UI.hbox(8)
	_body.add_child(row)
	for i in TABS.size():
		var b := UI.button(TABS[i], func(): _tab = i; _last_sig = "\u0001"; refresh(), "info" if i == _tab else "normal", 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	if _tab == 3:
		_rankings()
	else:
		_feed(TAB_KIND[_tab])

func _feed(kind: String) -> void:
	var list := Media.headlines(company.market, kind)
	if list.is_empty():
		var e := UI.card(Palette.PANEL, 18)
		_body.add_child(e)
		e.add_child(UI.wrap("Nenhuma notícia ainda. O jornal publica lançamentos, avanços tecnológicos, contratos e crises do setor conforme eles acontecem.", 24, Palette.MUTED))
		return
	for i in mini(list.size(), MAX_SHOWN):
		_body.add_child(_headline_card(list[i]))

func _headline_card(h: Dictionary) -> Control:
	var k: Dictionary = Media.KINDS.get(str(h.kind), Media.KINDS.mercado)
	var card := UI.card(Palette.PANEL, 16)
	var row := UI.hbox(12)
	card.add_child(row)
	var bar := ColorRect.new()
	bar.color = k.color
	bar.custom_minimum_size = Vector2(8, 0)
	row.add_child(bar)
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var top := UI.hbox(10)
	v.add_child(top)
	var who := str(h.get("who", ""))
	if who != "":
		if who == company.company_name:
			top.add_child(LogoView.new().setup(company.logo, 28.0))
		else:
			top.add_child(LogoView.new().setup(Identity.brand_logo(who), 28.0))
	top.add_child(UI.label(str(k.name).to_upper(), 19, k.color))
	top.add_child(UI.label(Fmt.date(int(h.day)), 19, Palette.MUTED))
	v.add_child(UI.wrap(str(h.title), 28, Palette.TEXT))
	if str(h.body) != "":
		v.add_child(UI.wrap(str(h.body), 22, Palette.MUTED))
	if str(h.impact) != "":
		var tone := Palette.ACCENT
		v.add_child(UI.wrap(str(h.impact), 21, tone))
	return card

func _rankings() -> void:
	var c := company
	var m := c.market
	var card := UI.card(Palette.PANEL, 18)
	_body.add_child(card)
	var v := UI.vbox(8)
	card.add_child(v)
	v.add_child(UI.heading("Marcas mais admiradas"))
	v.add_child(UI.wrap("Percepção pública (0–100). Lançamentos bem avaliados e boas notícias sobem; recalls e demissões derrubam. Pesa até ±15% na atratividade dos produtos.", 21, Palette.MUTED))
	var rank := Media.brand_ranking(m, c)
	for i in mini(rank.size(), 10):
		var e: Dictionary = rank[i]
		var r := UI.hbox(10)
		if bool(e.mine):
			r.add_child(LogoView.new().setup(c.logo, 30.0))
		else:
			r.add_child(LogoView.new().setup(Identity.brand_logo(str(e.name)), 30.0))
		var nm := UI.label("%d. %s" % [i + 1, e.name], 24, Palette.ACCENT if e.mine else Palette.TEXT)
		nm.custom_minimum_size = Vector2(300, 0)
		r.add_child(nm)
		r.add_child(UI.bar(float(e.perception) / 100.0, Palette.ACCENT if e.mine else Palette.INFO, 12))
		var pc := UI.label("%d" % int(round(float(e.perception))), 24, Palette.TEXT)
		pc.custom_minimum_size = Vector2(70, 0)
		pc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(pc)
		v.add_child(r)
	var cats: Array = GameData.categories()
	if _cat == "":
		_cat = str(cats[0].id)
	var card2 := UI.card(Palette.PANEL, 18)
	_body.add_child(card2)
	var v2 := UI.vbox(8)
	card2.add_child(v2)
	v2.add_child(UI.heading("Melhores produtos"))
	var tabs := UI.hbox(8)
	v2.add_child(tabs)
	for cat in cats:
		var id := str(cat.id)
		tabs.add_child(UI.button(str(cat.name), func(): _cat = id; _last_sig = "\u0001"; refresh(), "primary" if id == _cat else "normal", 60))
	var tops := Media.top_products(m, c, _cat, 6)
	if tops.is_empty():
		v2.add_child(UI.wrap("Nenhum produto nesta categoria ainda.", 22, Palette.MUTED))
	for i in tops.size():
		var t: Dictionary = tops[i]
		var r2 := UI.hbox(10)
		if bool(t.mine):
			r2.add_child(LogoView.new().setup(c.logo, 30.0))
		else:
			r2.add_child(LogoView.new().setup(Identity.brand_logo(str(t.company)), 30.0))
		var tl := UI.vbox(0)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r2.add_child(tl)
		tl.add_child(UI.label("%d. %s" % [i + 1, t.name], 24, Palette.ACCENT if t.mine else Palette.TEXT))
		tl.add_child(UI.label("%s · %s" % [t.company, Fmt.money(float(t.price))], 20, Palette.MUTED))
		r2.add_child(UI.label("%s/10" % Fmt.dec(float(t.score), 1), 28, Palette.GOOD if float(t.score) >= 7.0 else Palette.TEXT))
		v2.add_child(r2)
