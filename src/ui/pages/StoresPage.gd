extends Page
## Lojas: abra lojas nos países que quiser e personalize (tamanho, fachada, equipe). Prévia 3D ao lado.

var _spec: Dictionary = {}
var _draft: Dictionary = {}
var _sel: int = -1          # loja existente selecionada (-1 = nova)
var _scene: StoreScene
var _body: VBoxContainer
var _tab: String = "open"     # "open" = abrir (países) | "mine" = minhas lojas

func build() -> void:
	_spec = Stores.default_spec("br")
	var row := UI.hbox(14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	var sc := UI.scroll()
	sc.size_flags_stretch_ratio = 1.0
	row.add_child(sc)
	_body = UI.vbox(12)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_body)
	var frame := PanelContainer.new()
	var fs := Palette.box(Color("0b0f1c"), 22, 0)
	fs.border_color = Palette.PANEL_ALT
	fs.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", fs)
	frame.clip_contents = true
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = 1.15
	row.add_child(frame)
	_scene = StoreScene.new()
	frame.add_child(_scene)

func signature() -> String:
	var c := company
	var parts: Array = [_tab, str(_spec), str(_draft), _sel, int(c.reputation / 5.0), c.money >= 100000.0, c.money >= 500000.0]
	for s in c.stores:
		var display_stock: Array = []
		var inventory: Dictionary = s.get("inventory", {})
		for pid in inventory:
			var display_count := mini(2, maxi(0, int(inventory[pid])))
			if display_count > 0:
				display_stock.append("%s:%d" % [str(pid), display_count])
		parts.append("%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [str(s.id), str(s.facade), str(s.staff), str(int(s.units) / 200), str(s.get("layout", "open")), str(s.get("services", [])), str(s.get("display_level", 0)), str(s.get("service_level", 0)), str(s.get("local_marketing", 0)), str(display_stock)])
	return str(parts)

func _cur() -> Dictionary:
	if _sel != -1:
		var s: Variant = Stores.get_store(company, _sel)
		if s != null:
			var d: Dictionary = (s as Dictionary).duplicate()
			for k in _draft:
				d[k] = _draft[k]
			return d
		_sel = -1
	return _spec

func _pick(k: String, v: Variant) -> void:
	_spec[k] = v
	if k == "size":
		_spec.staff = clampi(int(_spec.staff), 1, int(GameData.store_opt("sizes", str(v)).max_staff))
	if k == "country":
		_spec.city = str(GameData.country(str(v)).cities[0])
	_last_sig = "\u0001"
	refresh()

func rebuild() -> void:
	var c := company
	UI.clear(_body)
	var cur := _cur()
	var editing := _sel != -1
	var ct := GameData.country(str(cur.country))
	_body.add_child(UI.label("Lojas (%d)  ·  %s/mês" % [c.stores.size(), Fmt.money(Stores.total_monthly(c))], 30, Palette.TEXT))

	_tabs_and_countries(cur, editing)

	# lista de lojas abertas
	if not c.stores.is_empty():
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 8)
		chips.add_theme_constant_override("v_separation", 8)
		_body.add_child(chips)
		for s in c.stores:
			var sid: int = s.id
			var cn := GameData.country(str(s.country))
			chips.add_child(UI.button("%s · %s" % [cn.name, s.city], func(): _sel = sid; _draft = {}; _last_sig = "\u0001"; refresh(), "primary" if sid == _sel else "normal", 64))
		chips.add_child(UI.button("+ Nova", func(): _sel = -1; _draft = {}; _last_sig = "\u0001"; refresh(), "good" if not editing else "normal", 64))

	var card := UI.card(Palette.PANEL, 16)
	_body.add_child(card)
	var v := UI.vbox(10)
	card.add_child(v)
	if editing:
		v.add_child(UI.label(str(cur.name), 28, Palette.ACCENT))
		v.add_child(UI.label("%s · %s · %s" % [ct.name, cur.city, GameData.store_opt("sizes", str(cur.size)).name], 24, Palette.MUTED))
	else:
		v.add_child(UI.label("Nova loja", 28, Palette.ACCENT))
		v.add_child(UI.label("Cidade", 24, Palette.MUTED))
		var cy := HBoxContainer.new()
		cy.add_theme_constant_override("separation", 8)
		v.add_child(cy)
		for city in ct.cities:
			var cs: String = city
			cy.add_child(UI.button(cs, func(): _pick("city", cs), "primary" if cs == str(cur.city) else "normal", 60))
		v.add_child(UI.label("Tamanho", 24, Palette.MUTED))
		var sz := HBoxContainer.new()
		sz.add_theme_constant_override("separation", 8)
		v.add_child(sz)
		for k in GameData.stores().sizes:
			var sid2: String = k.id
			var b2 := UI.button(str(k.name), func(): _pick("size", sid2), "primary" if sid2 == str(cur.size) else "normal", 60)
			b2.disabled = c.reputation < float(k.rep)
			sz.add_child(b2)
	v.add_child(UI.label("Fachada", 24, Palette.MUTED))
	var fc := HBoxContainer.new()
	fc.add_theme_constant_override("separation", 8)
	v.add_child(fc)
	for k in GameData.stores().facades:
		var fid: String = k.id
		fc.add_child(UI.button(str(k.name), func(): _facade(fid), "primary" if fid == str(cur.facade) else "normal", 60))
	v.add_child(UI.label("Layout e circulação", 24, Palette.MUTED))
	var layouts := HFlowContainer.new()
	v.add_child(layouts)
	for layout_data in GameData.stores().layouts:
		var layout_id := str(layout_data.id)
		layouts.add_child(UI.button(str(layout_data.name), func(): _layout(layout_id), "primary" if layout_id == str(cur.get("layout", "open")) else "normal", 58))
	v.add_child(UI.label("Produto em destaque", 24, Palette.MUTED))
	var featured_row := HFlowContainer.new()
	v.add_child(featured_row)
	featured_row.add_child(UI.button("Nenhum", func(): _feature_product(0), "primary" if int(cur.get("featured_product", 0)) == 0 else "normal", 58))
	for product in c.released_products():
		var featured_id := int(product.id)
		featured_row.add_child(UI.button(str(product.pname), func(): _feature_product(featured_id), "primary" if int(cur.get("featured_product", 0)) == featured_id else "normal", 58))
	if editing:
		v.add_child(UI.label("Investimentos da unidade", 24, Palette.ACCENT))
		var upgrades := UI.hbox(8)
		v.add_child(upgrades)
		var display_level := int(cur.get("display_level", 0))
		var service_level := int(cur.get("service_level", 0))
		var marketing_level := int(cur.get("local_marketing", 0))
		var display_btn := UI.button("Vitrine %d/3 · +4%% vendas" % display_level, func(): act(Stores.upgrade(c, _sel, "display")), "info", 66)
		display_btn.disabled = display_level >= 3
		upgrades.add_child(display_btn)
		var service_btn := UI.button("Atendimento %d/3" % service_level, func(): act(Stores.upgrade(c, _sel, "service")), "info", 66)
		service_btn.disabled = service_level >= 3
		upgrades.add_child(service_btn)
		var marketing_btn := UI.button("Marketing local %d/3" % marketing_level, func(): act(Stores.upgrade(c, _sel, "marketing")), "info", 66)
		marketing_btn.disabled = marketing_level >= 3
		upgrades.add_child(marketing_btn)
		v.add_child(UI.wrap("Vitrines elevam a conversão; atendimento melhora experiência e fidelidade; marketing local amplia o alcance. Cada melhoria tem CAPEX e manutenção mensal.", 19, Palette.MUTED))
	v.add_child(UI.label("Serviços da loja (custos mensais adicionais)", 24, Palette.MUTED))
	var services_row := HFlowContainer.new()
	v.add_child(services_row)
	for service_data in GameData.stores().services:
		var service_id := str(service_data.id)
		var enabled := (cur.get("services", []) as Array).has(service_id)
		services_row.add_child(UI.button("%s · %s" % [str(service_data.name), Fmt.money(float(service_data.month))],
			func(): _toggle_service(service_id), "good" if enabled else "normal", 58))
	var size := GameData.store_opt("sizes", str(cur.size))
	v.add_child(UI.stepper("Equipe", "%d / %d" % [int(cur.staff), int(size.max_staff)],
		func(): _staff(-1), func(): _staff(1), int(cur.staff) > 1, int(cur.staff) < int(size.max_staff), 160))

	# números
	var forecast := Stores.forecast(c, cur)
	v.add_child(UI.kv("Abertura", Fmt.money(Stores.open_cost(cur)), Palette.TEXT, 24))
	v.add_child(UI.kv("Custo mensal", Fmt.money(Stores.monthly_cost(cur)), Palette.WARN, 24))
	v.add_child(UI.kv("Vendas previstas", "%s un./dia" % Fmt.dec(forecast, 1) if not c.released_products().is_empty() else "lance um produto", Palette.GOOD, 24))
	v.add_child(UI.kv("Receita estimada/mês", Fmt.money(Stores.est_revenue(c, cur)), Palette.TEXT, 22))
	var estimated_net := Stores.est_net(c, cur)
	v.add_child(UI.kv("Resultado estimado/mês", Fmt.money(estimated_net), Palette.GOOD if estimated_net >= 0.0 else Palette.BAD, 22))
	v.add_child(UI.kv("Experiência da loja", "%d%%" % int(Stores.experience(cur) * 100.0), Palette.INFO, 24))
	v.add_child(UI.kv("Estoque na loja", "%d unidades" % Stores.store_inventory_total(c, int(cur.get("id", -1))) if editing else "Abastecimento automático", Palette.INFO, 22))
	if editing:
		v.add_child(UI.kv("Resultado do último mês", Fmt.money(float(cur.get("last_net", 0.0))), Palette.GOOD if float(cur.get("last_net", 0.0)) >= 0.0 else Palette.BAD, 22))
		v.add_child(UI.kv("Unidades vendidas no último mês", str(int(cur.get("last_units", 0))), Palette.TEXT, 22))
	if editing:
		v.add_child(UI.kv("Vendidas / receita", "%d un. · %s" % [int(cur.units), Fmt.money(float(cur.revenue))], Palette.TEXT, 24))
		var hb := UI.hbox(10)
		v.add_child(hb)
		hb.add_child(UI.button("Aplicar mudanças", func(): var r2 := Stores.update(c, _sel, str(cur.facade), int(cur.staff), str(cur.get("layout", "open")), cur.get("services", []), int(cur.get("featured_product", 0))); if r2.ok: _draft = {}; act(r2), "primary", 72))
		hb.add_child(UI.button("Fechar loja", func(): var r := Stores.close(c, _sel); _sel = -1; act(r), "danger", 72))
	else:
		var why := Stores.blocker(c, cur)
		if why != "":
			v.add_child(UI.label(why, 24, Palette.BAD))
		var ob := UI.button("Abrir loja", func(): var r := Stores.open(c, _spec); if r.ok: _spec = Stores.default_spec(str(_spec.country)); act(r), "good", 76)
		ob.disabled = why != ""
		v.add_child(ob)
	var view := cur.duplicate()
	if str(view.get("name", "")).strip_edges() == "":
		view["name"] = "%s %s" % [c.company_name, view.city]
	_scene.logo = c.logo
	var shelf_products: Array = []
	if editing:
		var inventory: Dictionary = cur.get("inventory", {})
		for product in c.released_products():
			var quantity := maxi(0, int(inventory.get(str(product.id), 0)))
			if quantity <= 0:
				continue
			shelf_products.append({
				"id": int(product.id), "name": str(product.pname), "category": str(product.category),
				"specs": product.specs, "design": product.design, "quality_ratio": float(product.quality) / maxf(c.market.expectation(c.day), 1.0),
				"stock": quantity, "price": float(product.price)
			})
	_scene.show_store(view, c.released_products().size(), Color(str(ct.color)), shelf_products, forecast)


func _feature_product(product_id: int) -> void:
	if _sel != -1:
		_draft["featured_product"] = product_id
		_last_sig = "\u0001"
		refresh()
	else:
		_pick("featured_product", product_id)

func _layout(layout_id: String) -> void:
	if _sel != -1:
		_draft["layout"] = layout_id
		_last_sig = "\u0001"
		refresh()
	else:
		_pick("layout", layout_id)

func _toggle_service(service_id: String) -> void:
	var services: Array = (_cur().get("services", []) as Array).duplicate()
	if services.has(service_id):
		services.erase(service_id)
	else:
		services.append(service_id)
	if _sel != -1:
		_draft["services"] = services
		_last_sig = "\u0001"
		refresh()
	else:
		_pick("services", services)

func _facade(fid: String) -> void:
	if _sel != -1:
		_draft["facade"] = fid
		_last_sig = "\u0001"
		refresh()
	else:
		_pick("facade", fid)

func _staff(d: int) -> void:
	if _sel != -1:
		var cur := _cur()
		var mx := int(GameData.store_opt("sizes", str(cur.size)).max_staff)
		_draft["staff"] = clampi(int(cur.staff) + d, 1, mx)
		_last_sig = "\u0001"
		refresh()
	else:
		_pick("staff", int(_spec.staff) + d)

func _tabs_and_countries(cur: Dictionary, editing: bool) -> void:
	var c := company
	var tabs := UI.hbox(8)
	_body.add_child(tabs)
	tabs.add_child(UI.button("Abrir loja", func(): _tab = "open"; _last_sig = "\u0001"; refresh(), "primary" if _tab == "open" else "normal", 64, 220))
	tabs.add_child(UI.button("Minhas lojas (%d)" % c.stores.size(), func(): _tab = "mine"; _last_sig = "\u0001"; refresh(), "primary" if _tab == "mine" else "normal", 64, 280))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	if _tab == "mine":
		var sm := Stores.country_summary(c)
		if sm.is_empty():
			_body.add_child(UI.wrap("Nenhuma loja aberta ainda. Escolha um país na aba Abrir loja.", 24, Palette.MUTED))
		for e in sm:
			var eid := str(e.id)
			var t := _tile(str(e.name), "x%d" % int(e.count), "%s/mês" % Fmt.money(float(e.net)), Color(str(e.color)),
				Palette.GOOD if float(e.net) >= 0.0 else Palette.BAD, false)
			t.pressed.connect(func():
				for s in c.stores:
					if str(s.country) == eid:
						_sel = int(s.id)
						break
				_draft = {}
				_last_sig = "\u0001"
				refresh())
			grid.add_child(t)
		return
	for k in GameData.countries():
		var cid: String = k.id
		var locked := c.reputation < float(k.rep)
		var n := Stores.count_in(c, cid)
		var sub := "reputação %d" % int(k.rep) if locked else ("%d aberta%s" % [n, "" if n == 1 else "s"] if n > 0 else "livre")
		var t := _tile(str(k.name), "x%d" % n if n > 0 else "", sub, Color(str(k.color)), Palette.MUTED if locked else Palette.TEXT, cid == str(cur.country) and not editing)
		t.disabled = locked
		t.pressed.connect(func():
			_sel = -1
			_draft = {}
			_pick("country", cid))
		grid.add_child(t)

func _tile(title: String, badge: String, sub: String, col: Color, sub_col: Color, selected: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 78)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Palette.style_button(b, "primary" if selected else "normal")
	b.text = "%s %s\n%s" % [title, badge, sub]
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_color_override("font_color", Palette.TEXT)
	b.add_theme_color_override("font_disabled_color", Palette.MUTED)
	var st := Palette.box(col.darkened(0.6), 12)
	st.border_color = col
	st.border_width_left = 8
	b.add_theme_stylebox_override("normal", st if not selected else Palette.box(col, 12))
	return b
