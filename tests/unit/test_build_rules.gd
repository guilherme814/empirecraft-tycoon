extends RefCounted
## Construção: catálogo, geometria da grade, colisão, custo, edição, venda e save. Sem cena nem autoload.

static func _plan() -> BuildPlan:
	var p := BuildPlan.new()
	p.set_floor("ground", Rect2(-20.0, -26.0, 40.0, 26.0))
	p.set_floor("upper", Rect2(-20.0, -26.0, 40.0, 26.0))
	p.add_hard("ground", Rect2(-0.2, -13.2, 0.4, 0.4))        # coluna
	p.add_soft("ground", Rect2(-14.0, -8.0, 5.0, 1.2))        # balcão fixo
	return p

static func _state(money: int = 100000) -> CompanyState:
	var s := CompanyState.new()
	s.money = money
	return s

static func run(t) -> void:
	var cat := BuildDataLoader.load_catalog()
	t.ok(cat.is_valid(), "o catálogo real é válido: " + str(cat.errors))
	t.eq(cat.ids().size(), 15, "15 itens no catálogo")
	t.eq(cat.categories.size(), 5, "5 categorias visíveis")
	t.ok(cat.is_provisional(), "o catálogo se declara provisório")
	for id in cat.ids():
		var it := cat.item(id)
		t.ok(cat.price_of(id) > 0, "preço positivo: " + id)
		t.ok(cat.refund_of(id) < cat.price_of(id), "vender devolve menos que o preço: " + id)
		t.ok(not cat.items_in(String(it.category)).is_empty(), "categoria com itens: " + id)
	_catalog_validation(t)
	_geometry(t, cat)
	_collision(t, cat)
	_commands(t, cat)
	_save(t, cat)
	_footprints(t, cat)

static func _catalog_validation(t) -> void:
	var base := {"schema_version": 1, "cell_m": 0.4, "refund_rate": 0.5, "categories": [{"id": "a", "label": "A", "icon": "cube"}],
		"items": [{"id": "x", "category": "a", "size": [2, 2], "price": 10, "floors": ["ground"], "parts": [{"spec": "desk"}]}]}
	t.ok(BuildCatalog.parse(base).is_valid(), "catálogo mínimo é válido")
	var bad := base.duplicate(true)
	bad.schema_version = 9
	t.ok(not BuildCatalog.parse(bad).is_valid(), "esquema futuro é recusado")
	bad = base.duplicate(true)
	bad.items.append(bad.items[0].duplicate(true))
	t.ok(not BuildCatalog.parse(bad).is_valid(), "id repetido é recusado")
	bad = base.duplicate(true)
	bad.items[0].size = [0, 2]
	t.ok(not BuildCatalog.parse(bad).is_valid(), "tamanho zero é recusado")
	bad = base.duplicate(true)
	bad.items[0].category = "z"
	t.ok(not BuildCatalog.parse(bad).is_valid(), "categoria desconhecida é recusada")
	bad = base.duplicate(true)
	bad.items[0].price = -5
	t.ok(not BuildCatalog.parse(bad).is_valid(), "preço negativo é recusado")
	bad = base.duplicate(true)
	bad.items[0].parts = [{"spec": "sofa:{c}"}]
	t.ok(not BuildCatalog.parse(bad).is_valid(), "{c} sem cores é recusado")
	bad = base.duplicate(true)
	bad.items[0].parts = [{"spec": "sofa:{c}"}]
	bad.items[0].colors = ["ZZZZZZ"]
	t.ok(not BuildCatalog.parse(bad).is_valid(), "cor que não é hexadecimal é recusada")
	bad = base.duplicate(true)
	bad.items[0].floors = ["roof"]
	t.ok(not BuildCatalog.parse(bad).is_valid(), "andar desconhecido é recusado")
	bad = base.duplicate(true)
	bad.items[0].parts = []
	t.ok(not BuildCatalog.parse(bad).is_valid(), "item sem partes é recusado")

static func _geometry(t, cat: BuildCatalog) -> void:
	var desk := cat.item("desk")
	t.eq(BuildRules.size_cells(desk, 0), Vector2i(4, 2), "mesa 4x2 sem giro")
	t.eq(BuildRules.size_cells(desk, 1), Vector2i(2, 4), "giro de 90° troca largura e fundo")
	t.eq(BuildRules.size_cells(desk, 2), Vector2i(4, 2), "giro de 180° mantém")
	t.eq(BuildRules.size_cells(desk, 3), Vector2i(2, 4), "giro de 270° troca")
	t.eq(BuildRules.rect_m(desk, 10, 5, 0, 0.4), Rect2(4.0, 2.0, 1.6, 0.8), "retângulo em metros")
	t.eq(BuildRules.center_m(desk, 10, 5, 0, 0.4), Vector2(4.8, 2.4), "centro em metros")
	# ida e volta: centro -> canto -> centro cai na mesma célula
	for rot in 4:
		var o := BuildRules.origin_for_center(desk, Vector2(4.8, 2.4), rot, 0.4)
		var c := BuildRules.center_m(desk, o.x, o.y, rot, 0.4)
		t.ok(c.distance_to(Vector2(4.8, 2.4)) <= 0.2 + 0.001, "o encaixe fica a no máximo meia célula do ponto (rot %d)" % rot)
	# girar mantém o centro a menos de meia célula, para todos os itens e giros
	for id in cat.ids():
		var it := cat.item(id)
		var c0 := BuildRules.center_m(it, 7, 3, 0, 0.4)
		for rot in range(1, 4):
			var o2 := BuildRules.rotated_origin(it, 7, 3, 0, rot)
			var c1 := BuildRules.center_m(it, o2.x, o2.y, rot, 0.4)
			t.ok(c0.distance_to(c1) <= 0.4 * 0.71 + 0.001, "girar mantém o centro: %s rot %d (%s)" % [id, rot, str(c0.distance_to(c1))])

static func _collision(t, cat: BuildCatalog) -> void:
	# piso: x de -20 a 20 m (células -50..50), z de -26 a 0 m (células -65..0); célula = 0,4 m
	var plan := _plan()
	var st := _state()
	t.ok(bool(BuildRules.check(st, cat, plan, "desk", "ground", 10, -20, 0).ok), "mesa em área livre cabe")
	t.ok(not bool(BuildRules.check(st, cat, plan, "desk", "ground", -60, -20, 0).ok), "fora do limite esquerdo")
	t.ok(not bool(BuildRules.check(st, cat, plan, "desk", "ground", 10, 1, 0).ok), "fora do limite da frente (z>0)")
	t.ok(not bool(BuildRules.check(st, cat, plan, "desk", "ground", 10, -66, 0).ok), "fora do limite do fundo")
	t.ok(bool(BuildRules.check(st, cat, plan, "desk", "ground", 46, -20, 0).ok), "encostar exatamente na borda do piso é permitido")
	t.ok(not bool(BuildRules.check(st, cat, plan, "desk", "ground", 47, -20, 0).ok), "um passo além da borda não cabe")
	var col := BuildRules.check(st, cat, plan, "desk", "ground", -2, -33, 0)   # sobre a coluna em (0,-13)
	t.ok(not bool(col.ok) and String(col.reason).contains("coluna"), "a coluna bloqueia: " + String(col.reason))
	var fixed := BuildRules.check(st, cat, plan, "desk", "ground", -33, -19, 0)   # sobre o balcão fixo
	t.ok(not bool(fixed.ok) and String(fixed.reason).contains("fixo"), "o móvel fixo bloqueia: " + String(fixed.reason))
	t.ok(bool(BuildRules.check(st, cat, plan, "rug", "ground", -35, -22, 0).ok), "tapete pode cobrir móvel fixo")
	t.ok(not bool(BuildRules.check(st, cat, plan, "rug", "ground", -2, -33, 0).ok), "tapete não atravessa coluna")
	t.ok(bool(BuildRules.check(st, cat, plan, "desk", "upper", -33, -19, 0).ok), "o móvel fixo do térreo não vale no 1º andar")
	t.ok(not bool(BuildRules.check(st, cat, plan, "desk", "roof", 10, -20, 0).ok), "andar inexistente")
	t.ok(not bool(BuildRules.check(st, cat, plan, "xyz", "ground", 10, -20, 0).ok), "item inexistente")
	# colisão entre itens colocados
	var r1 := BuildRules.place(st, cat, plan, "desk", "ground", 10, -20, 0)
	t.ok(bool(r1.ok), "primeira mesa colocada")
	t.ok(not bool(BuildRules.check(st, cat, plan, "desk", "ground", 11, -20, 0).ok), "sobreposição parcial é recusada")
	t.ok(bool(BuildRules.check(st, cat, plan, "desk", "ground", 14, -20, 0).ok), "encostar sem sobrepor é permitido")
	t.ok(bool(BuildRules.check(st, cat, plan, "desk", "ground", 10, -20, 0, int(r1.uid)).ok), "o item movido não colide consigo mesmo")
	t.ok(bool(BuildRules.check(st, cat, plan, "desk", "upper", 10, -20, 0).ok), "o mesmo lugar em outro andar é livre")
	# tapete: móvel por cima é permitido; dois tapetes não se sobrepõem
	var rg := BuildRules.place(st, cat, plan, "rug", "ground", 30, -30, 0)
	t.ok(bool(rg.ok), "tapete colocado")
	t.ok(bool(BuildRules.check(st, cat, plan, "sofa", "ground", 31, -29, 0).ok), "móvel sobre o tapete é permitido")
	t.ok(not bool(BuildRules.check(st, cat, plan, "rug", "ground", 32, -30, 0).ok), "dois tapetes não se sobrepõem")
	var under := BuildRules.place(st, cat, plan, "desk", "ground", 8, -20, 0)
	t.ok(not bool(under.ok), "mesa sobre outra mesa é recusada mesmo com o tapete por perto")

static func _commands(t, cat: BuildCatalog) -> void:
	var plan := _plan()
	var st := _state(2000)
	var price := cat.price_of("workstation")
	var r := BuildRules.place(st, cat, plan, "workstation", "ground", 10, -20, 0)
	t.ok(bool(r.ok), "colocar estação")
	t.eq(st.money, 2000 - price, "o preço é descontado")
	t.eq(st.build_items.size(), 1, "item registrado")
	t.eq(int(r.uid), 1, "primeiro uid")
	var r2 := BuildRules.place(st, cat, plan, "workstation", "ground", 20, -20, 1)
	t.eq(int(r2.uid), 2, "uid cresce")
	t.eq(int(st.build_items[1].rot), 1, "giro guardado")
	# dinheiro insuficiente não muda nada (a posição é válida: o motivo tem de ser o dinheiro)
	var before_money := st.money
	var before_n := st.build_items.size()
	var poor := BuildRules.place(st, cat, plan, "reception", "ground", 30, -60, 0)
	t.ok(not bool(poor.ok) and String(poor.error).contains("Dinheiro"), "sem dinheiro: " + String(poor.error))
	t.eq(st.money, before_money, "falhar não cobra")
	t.eq(st.build_items.size(), before_n, "falhar não registra")
	var bad := BuildRules.place(st, cat, plan, "chair", "ground", -999, 0, 0)
	t.ok(not bool(bad.ok), "posição inválida é recusada")
	t.eq(st.money, before_money, "recusa não cobra")
	# cor: só vale a da paleta
	st.money = 100000
	var s1 := BuildRules.place(st, cat, plan, "sofa", "ground", 30, -40, 0, "5A3B3B")
	t.eq(String(st.build_items.back().color), "5A3B3B", "cor da paleta é guardada")
	var s2 := BuildRules.place(st, cat, plan, "sofa", "ground", 36, -40, 0, "123456")
	t.eq(String(st.build_items.back().color), "3B4A5A", "cor fora da paleta vira a padrão")
	var d1 := BuildRules.place(st, cat, plan, "desk", "ground", 30, -30, 0, "FFFFFF")
	t.ok(bool(d1.ok), "mesa colocada")
	t.eq(String(st.build_items.back().color), "", "item sem cores ignora a cor")
	# editar: mover, girar, recolorir (sem custo)
	var money_e := st.money
	var e := BuildRules.edit(st, cat, plan, int(s1.uid), 31, -40, 1, "6B6B6B")
	t.ok(bool(e.ok), "editar sofá")
	var p: Dictionary = BuildRules.placed(st, int(s1.uid))
	t.eq([int(p.cx), int(p.cz), int(p.rot), String(p.color)], [31, -40, 1, "6B6B6B"], "edição aplicada")
	t.eq(st.money, money_e, "editar não cobra")
	var clash := BuildRules.edit(st, cat, plan, int(s1.uid), 36, -40, 0, "")
	t.ok(not bool(clash.ok), "mover para cima de outro item é recusado")
	p = BuildRules.placed(st, int(s1.uid))
	t.eq([int(p.cx), int(p.cz), int(p.rot)], [31, -40, 1], "edição recusada não altera o item")
	t.ok(not bool(BuildRules.edit(st, cat, plan, 999, 0, 0, 0, "").ok), "editar uid inexistente")
	# vender devolve o reembolso
	var m0 := st.money
	var n0 := st.build_items.size()
	var rm := BuildRules.remove(st, cat, int(s2.uid))
	t.ok(bool(rm.ok), "vender")
	t.eq(int(rm.refund), cat.refund_of("sofa"), "reembolso do catálogo")
	t.eq(st.money, m0 + cat.refund_of("sofa"), "dinheiro devolvido")
	t.eq(st.build_items.size(), n0 - 1, "item removido")
	t.ok(not bool(BuildRules.remove(st, cat, int(s2.uid)).ok), "vender duas vezes falha")
	# o uid de um item vendido nunca é reaproveitado
	var again := BuildRules.place(st, cat, plan, "sofa", "ground", 42, -40, 0)
	t.ok(int(again.uid) > int(s2.uid), "uid nunca é reaproveitado")
	t.eq(BuildRules.invested(st, cat), cat.price_of("workstation") * 2 + cat.price_of("sofa") * 2 + cat.price_of("desk"), "investimento soma os preços dos itens colocados")
	# o toque encontra o item certo
	var c := BuildRules.center_m(cat.item("sofa"), 42, -40, 0, 0.4)
	t.eq(BuildRules.uid_at(st, cat, "ground", c), int(again.uid), "toque encontra o item")
	t.eq(BuildRules.uid_at(st, cat, "ground", Vector2(-18.0, -3.0)), 0, "toque no vazio não encontra nada")
	t.eq(BuildRules.uid_at(st, cat, "upper", c), 0, "outro andar não encontra")
	# limite de itens
	var many := _state(1000000000)
	many.build_items.resize(BuildRules.MAX_ITEMS)
	for i in BuildRules.MAX_ITEMS:
		many.build_items[i] = {"uid": i + 1, "id": "chair", "floor": "upper", "cx": 0, "cz": 0, "rot": 0, "color": ""}
	t.ok(not bool(BuildRules.place(many, cat, plan, "chair", "ground", 10, -20, 0).ok), "limite de itens")

static func _save(t, cat: BuildCatalog) -> void:
	var plan := _plan()
	var st := _state()
	st.founded = true
	st.company_name = "Teste"
	BuildRules.place(st, cat, plan, "desk", "ground", 10, -20, 0)
	BuildRules.place(st, cat, plan, "sofa", "upper", 10, -20, 3, "A8702E")
	var pack := CompanyFounding.to_save(st)
	var back := CompanyFounding.state_from_save(JSON.parse_string(JSON.stringify(pack.data)))
	t.ok(back != null, "o save com construção recarrega")
	t.eq(back.build_items.size(), 2, "itens voltam do save")
	t.eq(String(back.build_items[1].color), "A8702E", "cor volta")
	t.eq(int(back.build_items[1].rot), 3, "giro volta")
	t.eq(back.build_next_uid, 3, "próximo uid volta")
	# save antigo (sem os campos) abre com a sede vazia
	var old: Dictionary = JSON.parse_string(JSON.stringify(pack.data))
	old.erase("build_items")
	old.erase("build_next_uid")
	var back_old := CompanyFounding.state_from_save(old)
	t.ok(back_old != null and back_old.build_items.is_empty() and back_old.build_next_uid == 1, "save sem construção abre vazio")
	# conteúdo malicioso é descartado
	var evil: Dictionary = JSON.parse_string(JSON.stringify(pack.data))
	evil["build_items"] = [{"uid": 1, "id": "desk", "floor": "ground", "cx": 1, "cz": 1, "rot": 5, "color": "zzz"}, {"uid": 1, "id": "desk", "floor": "ground"},
		{"uid": -3, "id": "desk", "floor": "ground"}, {"uid": 4, "id": "", "floor": "ground"}, {"uid": 5, "id": "desk", "floor": "roof"}, "lixo", 7,
		{"uid": 6, "id": "desk", "floor": "upper", "cx": 99999999, "cz": -99999999, "rot": -1, "color": "3B4A5A"}]
	evil["build_next_uid"] = 0
	var back_evil := CompanyFounding.state_from_save(evil)
	t.eq(back_evil.build_items.size(), 2, "só os itens válidos sobrevivem")
	t.eq(int(back_evil.build_items[0].rot), 1, "giro 5 vira 1 (módulo 4)")
	t.eq(String(back_evil.build_items[0].color), "", "cor inválida é descartada")
	t.eq(int(back_evil.build_items[1].cx), BuildRules.COORD_LIMIT, "coordenada absurda é limitada")
	t.eq(int(back_evil.build_items[1].rot), 3, "giro negativo vira 3")
	t.ok(back_evil.build_next_uid > 6, "o próximo uid fica acima do maior existente")
	evil["build_items"] = "texto"
	t.ok(CompanyFounding.state_from_save(evil).build_items.is_empty(), "build_items que não é lista vira vazio")

## A pegada declarada no catálogo precisa conter o desenho real (senão a colisão divergiria do que aparece na tela).
static func _footprints(t, cat: BuildCatalog) -> void:
	for id in cat.ids():
		var it := cat.item(id)
		var half := Vector2(float((it.size as Array)[0]), float((it.size as Array)[1])) * cat.cell_m * 0.5
		var tol := float(it.get("overhang_m", 0.05))
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for part in it.parts:
			var spec := String(part.spec).replace("{c}", cat.default_color(id))
			var a := Props.get_mesh(spec).get_aabb()
			var b := Basis(Vector3.UP, float(part.get("yaw", 0.0)))
			var off := Vector3(float(part.get("x", 0.0)), 0.0, float(part.get("z", 0.0)))
			for ix in 2:
				for iz in 2:
					var corner := a.position + Vector3(a.size.x * float(ix), 0.0, a.size.z * float(iz))
					var w := b * corner + off
					lo = Vector2(minf(lo.x, w.x), minf(lo.y, w.z))
					hi = Vector2(maxf(hi.x, w.x), maxf(hi.y, w.z))
		t.ok(lo.x >= -half.x - tol and hi.x <= half.x + tol and lo.y >= -half.y - tol and hi.y <= half.y + tol,
			"%s: o desenho cabe na pegada (x %.2f..%.2f, z %.2f..%.2f, pegada ±%.2f x ±%.2f, tol %.2f)" % [id, lo.x, hi.x, lo.y, hi.y, half.x, half.y, tol])
