extends RefCounted
## Construção no mundo e na interface: planta da sede, malhas, camada 3D, controlador (estado e comandos) e telas.

static func _session() -> GameSession:
	var s := ScenarioLoader.load_session()
	s.build_catalog = BuildDataLoader.load_catalog()
	s.build_plan = OfficePlan.make()
	s.state.money = 200000
	return s

static func _in_any(rects: Array, p: Vector2) -> bool:
	for r in rects:
		if (r as Rect2).has_point(p):
			return true
	return false

static func run(t) -> void:
	var s := _session()
	t.ok(s.build_ready(), "sessão com catálogo e planta está pronta")
	_plan(t, s)
	_meshes(t, s)
	_controller(t, t.tree)
	_hud(t)

# ------------------------------------------------------------------ planta x prédio real

static func _plan(t, s: GameSession) -> void:
	var plan := s.build_plan
	for f in ["ground", "upper"]:
		t.ok(plan.has_floor(f), "planta tem o andar " + f)
		var b := plan.bounds(f)
		t.ok(b.size.x > 30.0 and b.size.y > 20.0, "limites do andar " + f)
		for r in plan.hard(f) + plan.soft(f):
			t.ok((r as Rect2).size.x > 0.0 and (r as Rect2).size.y > 0.0, "obstáculo com tamanho (" + f + ")")
	# o prédio de verdade: cada posto de trabalho e cada ponto de circulação cai dentro de um obstáculo declarado
	var b3 := Building.new()
	b3.build(QualityProfile.settings(QualityProfile.Level.BALANCED))
	var ground: Array = plan.hard("ground") + plan.soft("ground") + plan.walk("ground")   # os corredores são área funcional (walk)
	for seat in b3.bench_seats:
		t.ok(_in_any(ground, Vector2(seat.pos.x, seat.pos.z)), "posto %d (térreo) está coberto pela planta" % int(seat.bench))
	for k in b3.anchors:
		if k == "door":
			continue   # a porta fica na fachada, fora da área construível
		var a: Vector3 = b3.anchors[k]
		t.ok(_in_any(ground, Vector2(a.x, a.z)), "ponto de circulação '%s' está coberto pela planta" % k)
	# um lugar livre de verdade aceita uma mesa; a coluna e os postos não
	var cat := s.build_catalog
	t.ok(bool(BuildRules.check(s.state, cat, plan, "desk", "ground", -47, -50, 0).ok), "canto livre aceita uma mesa")
	t.ok(not bool(BuildRules.check(s.state, cat, plan, "desk", "ground", -1, -33, 0).ok), "a coluna do saguão bloqueia")
	var seat0: Dictionary = b3.bench_seats[0]
	var sx := int(floor(seat0.pos.x / cat.cell_m))
	var sz := int(floor(seat0.pos.z / cat.cell_m))
	t.ok(not bool(BuildRules.check(s.state, cat, plan, "chair", "ground", sx, sz, 0).ok), "não dá para colocar sobre um posto existente")
	b3.free()

# ------------------------------------------------------------------ malhas e camada

static func _meshes(t, s: GameSession) -> void:
	var cat := s.build_catalog
	for id in cat.ids():
		var m := ItemMeshes.mesh_for(cat.item(id), cat.default_color(id))
		t.ok(m != null and m.get_surface_count() > 0, "malha do item " + id)
	var sofa := cat.item("sofa")
	var a := ItemMeshes.mesh_for(sofa, "3B4A5A")
	t.ok(a == ItemMeshes.mesh_for(sofa, "3B4A5A"), "malha é cacheada por item e cor")
	t.ok(a != ItemMeshes.mesh_for(sofa, "5A3B3B"), "cor diferente, malha diferente")
	t.near(ItemMeshes.yaw_of(1), PI * 0.5, "giro de 90 graus")
	t.near(ItemMeshes.yaw_of(5), PI * 0.5, "giro dá a volta")
	# camada: itens viram instâncias; o item em edição some da camada; andar de cima fica sob `upper`
	var b := Building.new()
	b.build(QualityProfile.settings(QualityProfile.Level.ECO))
	var layer := BuildLayer.new()
	layer.setup(b, cat)
	BuildRules.place(s.state, cat, s.build_plan, "desk", "ground", -47, -50, 0)
	BuildRules.place(s.state, cat, s.build_plan, "sofa", "ground", -47, -40, 1, "A8702E")
	BuildRules.place(s.state, cat, s.build_plan, "plant_areca", "upper", -40, -30, 0)
	layer.sync(s.state.build_items)
	t.eq(layer.count, 3, "a camada mostra os 3 itens")
	var up: Node = b.get("upper")
	t.ok(layer.get_node("Terreo").get_child_count() == 2, "dois itens do térreo")
	t.ok(up.get_node("PrimeiroAndar").get_child_count() == 1, "o item do 1º andar fica sob o andar de cima")
	layer.sync(s.state.build_items, int(s.state.build_items[0].uid))
	t.eq(layer.count, 2, "o item em edição não aparece na camada")
	b.free()
	s.state.build_items.clear()

# ------------------------------------------------------------------ controlador

static func _controller(t, tree: SceneTree) -> void:
	var s := _session()
	var cat := s.build_catalog
	if tree == null:
		t.ok(false, "o executor não passou a árvore de cena")
		return
	var root: Window = tree.root
	var cam := OrbitCamera.new()
	root.add_child(cam)
	cam.target = Vector3(0, 0, -13)
	cam.distance = 46.0
	cam.pitch = deg_to_rad(63.0)
	cam.yaw = 0.0
	cam._apply()
	var b := Building.new()
	b.build(QualityProfile.settings(QualityProfile.Level.ECO))
	var layer := BuildLayer.new()
	layer.setup(b, cat)
	var ctl := BuildController.new()
	root.add_child(ctl)
	ctl.setup(s, cam, layer)
	var commits := [0]
	ctl.committed.connect(func() -> void: commits[0] += 1)
	t.ok(not ctl.active, "controlador começa desligado")
	ctl.enter("ground")
	t.ok(ctl.active and ctl.mode == "idle" and ctl.floor_id == "ground", "entrar no modo construção")
	# colocar uma estação: o fantasma nasce num lugar que cabe
	var m0 := s.state.money
	ctl.pick_item("workstation")
	t.eq(ctl.mode, "place", "escolher um item entra no modo de colocação")
	t.ok(ctl.valid, "o fantasma nasce num lugar livre: " + ctl.reason)
	var o0 := Vector2i(ctl.cx, ctl.cz)
	ctl.rotate_item()
	t.eq(ctl.rot, 1, "girar")
	ctl.rotate_item()
	ctl.rotate_item()
	ctl.rotate_item()
	t.eq(ctl.rot, 0, "quatro giros voltam ao início")
	t.eq(Vector2i(ctl.cx, ctl.cz), o0, "girar quatro vezes volta à mesma posição")
	ctl.confirm()
	t.eq(s.state.build_items.size(), 1, "confirmar coloca o item")
	t.eq(s.state.money, m0 - cat.price_of("workstation"), "o preço é descontado")
	t.eq(commits[0], 1, "colocar avisa que há o que gravar")
	t.eq(ctl.mode, "place", "continua colocando (várias peças em sequência)")
	t.ok(ctl.valid, "a próxima peça já vai para um lugar livre")
	var placed := s.state.build_items[0]
	t.ok(Vector2i(ctl.cx, ctl.cz) != Vector2i(int(placed.cx), int(placed.cz)), "o fantasma não fica em cima do item recém-colocado")
	# em cima do item colocado: vermelho, e confirmar não muda nada
	ctl._move_center(BuildRules.center_m(cat.item("workstation"), int(placed.cx), int(placed.cz), int(placed.rot), cat.cell_m), false)
	ctl._after_change()
	t.ok(not ctl.valid and ctl.reason.contains("Já existe"), "sobre outro item fica vermelho: " + ctl.reason)
	var n0 := s.state.build_items.size()
	ctl.confirm()
	t.eq(s.state.build_items.size(), n0, "confirmar numa posição inválida não coloca")
	# cor: só nos itens que têm paleta
	ctl.pick_item("sofa")
	t.ok(ctl.color != "", "o sofá nasce com a cor padrão")
	ctl.set_color("5A3B3B")
	t.eq(ctl.color, "5A3B3B", "trocar a cor")
	ctl.cancel()
	t.eq(ctl.mode, "idle", "cancelar volta ao modo livre")
	# tocar num item colocado: editar e vender
	var c := BuildRules.center_m(cat.item("workstation"), int(placed.cx), int(placed.cz), int(placed.rot), cat.cell_m)
	t.ok(ctl.select_at(c), "tocar no item o seleciona")
	t.eq(ctl.mode, "edit", "modo de edição")
	t.ok(ctl.valid, "o item no lugar de origem é válido")
	var money_before := s.state.money
	ctl.sell()
	t.eq(s.state.build_items.size(), 0, "vender remove")
	t.eq(s.state.money, money_before + cat.refund_of("workstation"), "vender devolve parte do valor")
	t.ok(not ctl.select_at(Vector2(-18.0, -3.0)), "tocar no vazio não seleciona nada")
	# trocar de andar mantém o item escolhido se ele vale lá
	ctl.pick_item("plant_areca")
	ctl.set_floor("upper")
	t.eq(ctl.floor_id, "upper", "andar de cima")
	t.eq(ctl.item_id, "plant_areca", "o item escolhido continua escolhido no outro andar")
	ctl.leave()
	t.ok(not ctl.active and ctl.mode == "idle", "sair do modo construção")
	ctl.free()
	b.free()
	cam.free()

# ------------------------------------------------------------------ telas

static func _hud(t) -> void:
	var s := _session()
	var cat := s.build_catalog
	t.ok(HudIcon.KINDS.has("rotate") and HudIcon.KINDS.has("check") and HudIcon.KINDS.has("trash") and HudIcon.KINDS.has("palette"), "ícones novos do modo construção")
	t.eq((DepartmentModel.dept("sede").sections as Array)[3], "Modo construção", "a Sede tem a seção Modo construção")
	var h := HudRoot.new()
	h.setup(s)
	t.ok(h.build_hud != null, "a HUD cria a tela de construção quando a sessão tem catálogo")
	h.layout_for(Vector2(1411, 635))
	t.ok(not h.build_hud.visible and h.rail.visible, "fora do modo construção só a HUD normal aparece")
	h.enter_build_mode()
	h.layout_for(Vector2(1411, 635))
	t.ok(h.build_is_open() and h.build_hud.visible, "entrar mostra a tela de construção")
	t.ok(not h.rail.visible and not h.dept_screen.visible and not h.settings.visible and not h.notif.visible, "o resto da HUD some na construção")
	var bh := h.build_hud
	t.eq(bh._cat_buttons.size(), cat.categories.size(), "todas as categorias estão visíveis (sem arrastar para achar)")
	t.ok(bh._cards.size() >= 3, "a primeira categoria mostra cartões")
	t.eq(bh._scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "lista sem rolagem horizontal")
	t.eq(bh._scroll.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_SHOW_NEVER, "lista sem barra de rolagem")
	# categorias trocam os cartões
	bh._set_category(String(cat.categories[3].id))
	t.eq(bh._cards.size(), cat.items_in(String(cat.categories[3].id)).size(), "trocar de categoria troca os cartões")
	# estados da barra de ações
	bh.refresh({})
	t.ok(bh._hint.visible and not bh._btn_row.visible, "sem item: dica e sem botões")
	bh.refresh({"mode": "place", "item_id": "sofa", "color": "3B4A5A", "valid": true, "reason": "", "floor": "ground"})
	t.ok(bh._btn_row.visible and bh._swatch_row.visible and not bh._sell.visible, "colocando: botões e cores, sem vender")
	t.ok(not bh._confirm.disabled and bh._confirm.caption == "Colocar", "posição válida habilita Colocar")
	bh.refresh({"mode": "place", "item_id": "sofa", "color": "3B4A5A", "valid": false, "reason": "Fora da área construível.", "floor": "ground"})
	t.ok(bh._confirm.disabled and bh._status.text == "Fora da área construível.", "posição inválida desabilita e explica")
	bh.refresh({"mode": "edit", "item_id": "desk", "color": "", "valid": true, "reason": "", "floor": "upper"})
	t.ok(bh._sell.visible and bh._confirm.caption == "Aplicar" and not bh._swatch_row.visible, "editando: vender e aplicar; mesa não tem cores")
	t.ok(bh._sell.caption == "Vender" and bh._status.text.contains("devolve US$"), "o reembolso aparece na linha de status, não no botão")
	s.state.money = 10
	bh.refresh({"mode": "place", "item_id": "desk", "color": "", "valid": true, "reason": "", "floor": "ground"})
	t.ok(bh._confirm.disabled and bh._status.text.contains("Dinheiro insuficiente"), "sem dinheiro não deixa colocar")
	h.leave_build_mode()
	h.layout_for(Vector2(1411, 635))
	t.ok(not h.build_is_open() and not h.build_hud.visible and h.rail.visible, "sair devolve a HUD normal")
	# sem catálogo: nada quebra e o botão da Sede fica desativado
	var plain := ScenarioLoader.load_session()
	var h2 := HudRoot.new()
	h2.setup(plain)
	t.ok(h2.build_hud == null, "sem catálogo não há tela de construção")
	h2.enter_build_mode()
	t.ok(not h2.build_is_open(), "sem catálogo não entra no modo construção")
	h2.free()
	h.free()
