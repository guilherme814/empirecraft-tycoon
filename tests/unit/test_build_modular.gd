extends RefCounted
## Construção modular: caixas giradas (OBB), giro de 15°/45°/90°, três estados (verde/amarelo/vermelho), corredores
## como área funcional, zonas de acesso e desfazer/refazer. Sem cena nem autoload (o controlador usa a árvore do executor).

static func _plan() -> BuildPlan:
	var p := BuildPlan.new()
	p.set_floor("ground", Rect2(-20.0, -26.0, 40.0, 26.0))
	p.set_floor("upper", Rect2(-20.0, -26.0, 40.0, 26.0))
	p.add_hard("ground", Rect2(-0.2, -13.2, 0.4, 0.4))            # coluna
	p.add_walk("ground", Rect2(10.0, -20.0, 2.4, 16.0))           # corredor vertical de 2,4 m (eixo longo = z)
	return p

static func _session(money: int = 100000) -> GameSession:
	var s := GameSession.new()
	s.state = CompanyState.new()
	s.state.money = money
	s.build_catalog = BuildDataLoader.load_catalog()
	s.build_plan = _plan()
	return s

static func run(t) -> void:
	_obb(t)
	_tilt_rules(t)
	_states(t)
	_passage(t)
	_access(t)
	_undo_redo(t)
	_save_compat(t)
	_controller(t, t.tree)

# ------------------------------------------------------------------ caixa girada

static func _obb(t) -> void:
	var a := Obb.make(Vector2(0, 0), Vector2(2, 2), 0.0)
	var b := Obb.make(Vector2(2, 0), Vector2(2, 2), 0.0)
	t.ok(not a.overlaps(b), "caixas que só se encostam não se sobrepõem")
	t.ok(a.overlaps(Obb.make(Vector2(1.9, 0), Vector2(2, 2), 0.0)), "caixas que invadem 10 cm se sobrepõem")
	# 45°: a ponta do losango invade onde o quadrado alinhado não chegaria
	var diamond := Obb.make(Vector2(2.3, 0), Vector2(2, 2), 45.0)
	t.ok(not diamond.aligned and diamond.overlaps(a), "a ponta da caixa girada a 45° invade o vizinho")
	var far_diamond := Obb.make(Vector2(2.3, 2.3), Vector2(2, 2), 45.0)
	t.ok(not far_diamond.overlaps(a), "o canto vazio do quadrado não encosta no losango (SAT, não só AABB)")
	t.ok(far_diamond.aabb.intersects(a.aabb), "…embora as caixas alinhadas se toquem")
	# eixos seguem Basis(UP, a): x local -> (cos a, -sin a)
	var o90 := Obb.make(Vector2.ZERO, Vector2(4, 2), 90.0)
	t.near(o90.u.x, 0.0, "90°: eixo x local vira −z (x)")
	t.near(o90.u.y, -1.0, "90°: eixo x local vira −z (z)")
	t.near(o90.aabb.size.x, 2.0, "90°: a caixa 4×2 fica 2×4")
	t.near(o90.aabb.size.y, 4.0, "90°: a caixa 4×2 fica 2×4 (z)")
	var o45 := Obb.make(Vector2.ZERO, Vector2(2, 2), 45.0)
	t.near(o45.aabb.size.x, 2.0 * sqrt(2.0), "45°: o quadrado 2×2 ocupa 2,83 m")
	t.ok(o45.has_point(Vector2(1.3, 0)) and not o45.has_point(Vector2(1.3, 1.3)), "ponto dentro/fora da caixa girada")
	t.ok(a.inside(Rect2(-1, -1, 2, 2).grow(0.001)) and not o45.inside(Rect2(-1, -1, 2, 2)), "contida ou não na área")
	# varredura: reta que atravessa o centro de uma caixa 2×2
	var sp := a.line_span(Vector2(0, -5), Vector2(0, 1))
	t.near(sp.x, 4.0, "a reta entra na caixa em t=4")
	t.near(sp.y, 6.0, "a reta sai da caixa em t=6")
	t.ok(a.line_span(Vector2(5, -5), Vector2(0, 1)).x > a.line_span(Vector2(5, -5), Vector2(0, 1)).y, "reta que passa ao lado não toca")

# ------------------------------------------------------------------ regras do giro

static func _tilt_rules(t) -> void:
	t.eq(BuildRules.snap_tilt(0), 0, "tilt 0")
	t.eq(BuildRules.snap_tilt(7), 0, "tilt 7 arredonda para 0")
	t.eq(BuildRules.snap_tilt(8), 15, "tilt 8 arredonda para 15")
	t.eq(BuildRules.snap_tilt(90), 45, "tilt limitado a 45")
	t.eq(BuildRules.snap_tilt(-100), -45, "tilt limitado a −45")
	t.near(BuildRules.yaw_deg(1, 15), 105.0, "giro total = rot·90 + tilt")
	t.near(BuildRules.yaw_deg(5, 0), 90.0, "rot dá a volta")
	t.near(ItemMeshes.yaw_of(1, 30), deg_to_rad(120.0), "o giro do desenho inclui o ajuste fino")
	# item girado a 45° ocupa mais espaço: cabe ao lado de uma parede a 0,9 m? só se não estiver girado
	var s := _session()
	var cat := s.build_catalog
	var ws := cat.item("workstation")        # 1,6 × 1,6 m
	var c := Vector2(5.0, -6.0)
	var o := BuildRules.origin_for_center(ws, c, 0, cat.cell_m)
	t.ok(bool(BuildRules.check(s.state, cat, s.build_plan, "workstation", "ground", o.x, o.y, 0, 0, 0).ok), "estação alinhada cabe em campo livre")
	# coluna em (0, -13): encostar a estação à direita da coluna, folga de 5 cm; girada a 45° a ponta invade
	var col := Rect2(-0.2, -13.2, 0.4, 0.4)
	var cx_m := col.end.x + 0.05 + 0.8   # centro a 5 cm da coluna
	var o2 := BuildRules.origin_for_center(ws, Vector2(cx_m, -13.0), 0, cat.cell_m)
	var c2 := BuildRules.center_m(ws, o2.x, o2.y, 0, cat.cell_m)
	t.ok(c2.x - 0.8 >= col.end.x - 1e-6, "(conferência do cenário) a estação alinhada não invade a coluna")
	t.ok(bool(BuildRules.check(s.state, cat, s.build_plan, "workstation", "ground", o2.x, o2.y, 0, 0, 0).ok), "alinhada, ao lado da coluna, cabe")
	var r45 := BuildRules.check(s.state, cat, s.build_plan, "workstation", "ground", o2.x, o2.y, 0, 0, 45)
	t.ok(not bool(r45.ok) and String(r45.reason).contains("parede ou coluna"), "girada a 45° a ponta invade a coluna: " + String(r45.reason))
	# bordas da área construível: o quadrado girado também precisa caber
	var edge := BuildRules.check(s.state, cat, s.build_plan, "workstation", "ground", -50, -30, 0, 0, 0)
	t.ok(bool(edge.ok), "colada à borda esquerda (−20 m) cabe alinhada")
	var edge45 := BuildRules.check(s.state, cat, s.build_plan, "workstation", "ground", -50, -30, 0, 0, 45)
	t.ok(not bool(edge45.ok) and String(edge45.reason).contains("Fora"), "girada a 45° na borda sai da área: " + String(edge45.reason))
	# colocar e editar guardam o ajuste fino; o ajuste inválido é arredondado
	var r := BuildRules.place(s.state, cat, s.build_plan, "desk", "ground", -20, -30, 0, "", 30)
	t.ok(bool(r.ok) and int(s.state.build_items[0].tilt) == 30, "colocar guarda o ajuste fino")
	var e := BuildRules.edit(s.state, cat, s.build_plan, int(r.uid), -20, -30, 0, "", 100)
	t.ok(bool(e.ok) and int(s.state.build_items[0].tilt) == 45, "editar limita o ajuste a 45°")
	# escolher o item tocando no ponto respeita a caixa girada
	var fp := BuildRules.footprint_of(cat, s.state.build_items[0])
	var inside := fp.c + fp.u * (fp.h.x - 0.05)
	t.eq(BuildRules.uid_at(s.state, cat, "ground", inside), int(r.uid), "tocar dentro da caixa girada seleciona o item")
	var outside := fp.c + Vector2(fp.h.x, fp.h.x) * 0.99   # canto do AABB, fora do losango
	t.eq(BuildRules.uid_at(s.state, cat, "ground", outside), 0, "tocar no canto vazio do retângulo alinhado não seleciona")

# ------------------------------------------------------------------ verde / amarelo / vermelho

static func _states(t) -> void:
	var s := _session()
	var cat := s.build_catalog
	var g := BuildRules.check(s.state, cat, s.build_plan, "plant_areca", "ground", -40, -40, 0)
	t.ok(bool(g.ok) and not bool(g.warn) and String(g.warning) == "", "campo livre: verde")
	var red := BuildRules.check(s.state, cat, s.build_plan, "plant_areca", "ground", -1, -34, 0)   # em cima da coluna
	t.ok(not bool(red.ok) and not bool(red.warn), "coluna: vermelho")
	# chave de estados do controlador
	var ctl := BuildController.new()
	ctl.valid = true
	ctl.warn = false
	t.ok(ctl.tint_color().g > 0.9 and ctl.tint_color().r < 0.5, "verde")
	ctl.warn = true
	t.ok(ctl.tint_color().r > 0.9 and ctl.tint_color().g > 0.7 and ctl.tint_color().b < 0.4, "amarelo")
	ctl.valid = false
	t.ok(ctl.tint_color().r > 0.9 and ctl.tint_color().g < 0.4, "vermelho")
	ctl.free()

# ------------------------------------------------------------------ corredor = área funcional

static func _passage(t) -> void:
	var s := _session()
	var cat := s.build_catalog
	var plan := s.build_plan
	# corredor em x 10,0..12,4. Uma cadeira (0,8 m) encostada na lateral deixa 1,6 m: amarelo
	var chair_side := BuildRules.check(s.state, cat, plan, "chair", "ground", 25, -30, 0)   # x 10,0..10,8
	t.ok(bool(chair_side.ok) and bool(chair_side.warn), "cadeira no corredor, 1,6 m livres: amarelo")
	t.ok(String(chair_side.warning).contains("Estreita a passagem") and String(chair_side.warning).contains("1,6"), "texto do aviso: " + String(chair_side.warning))
	# planta de 1,6 m no meio: sobram 0,4 de cada lado: vermelho, e o motivo diz por quê
	var plant_mid := BuildRules.check(s.state, cat, plan, "plant_areca", "ground", 26, -30, 0)   # x 10,4..12,0
	t.ok(not bool(plant_mid.ok) and String(plant_mid.reason).contains("passagem"), "planta no meio do corredor: vermelho: " + String(plant_mid.reason))
	# fora do corredor: verde
	var away := BuildRules.check(s.state, cat, plan, "plant_areca", "ground", 40, -30, 0)
	t.ok(bool(away.ok) and not bool(away.warn), "longe do corredor: verde")
	# tapete é caminhável: não estreita nada
	var rug := BuildRules.check(s.state, cat, plan, "rug", "ground", 27, -30, 0)
	t.ok(bool(rug.ok) and not bool(rug.warn), "tapete no corredor: verde")
	# colocar com aviso é permitido e devolve o aviso
	var placed := BuildRules.place(s.state, cat, plan, "chair", "ground", 25, -30, 0)
	t.ok(bool(placed.ok) and bool(placed.warn), "colocar em amarelo funciona e avisa")
	# com a cadeira já ali, uma segunda do outro lado reduz o vão para 0,8 m: vermelho
	var other_side := BuildRules.check(s.state, cat, plan, "chair", "ground", 29, -30, 0)   # x 11,6..12,4 -> sobra 0,8 no meio... (0,8 < 0,9)
	t.ok(not bool(other_side.ok), "duas cadeiras nas laterais deixam 0,8 m: vermelho: " + String(other_side.reason))
	# o corredor já estreito não bloqueia quem fica longe do ponto estreito
	var far_along := BuildRules.check(s.state, cat, plan, "chair", "ground", 25, -45, 0)
	t.ok(bool(far_along.ok), "outro trecho do corredor, ainda largo, só avisa")
	# o item de um corredor deitado (eixo longo em x) também funciona
	var plan2 := BuildPlan.new()
	plan2.set_floor("ground", Rect2(-20.0, -26.0, 40.0, 26.0))
	plan2.add_walk("ground", Rect2(0.0, -10.0, 16.0, 2.4))
	var horiz := BuildRules.check(s.state, cat, plan2, "plant_areca", "ground", 20, -24, 0)
	t.ok(not bool(horiz.ok), "corredor horizontal: planta no meio é vermelho: " + String(horiz.reason))
	# a varredura tem custo baixo mesmo com muitos itens
	var t0 := Time.get_ticks_msec()
	for i in 200:
		BuildRules.check(s.state, cat, plan, "chair", "ground", 25, -45 + (i % 10), 0)
	t.ok(Time.get_ticks_msec() - t0 < 2000, "200 verificações de corredor em menos de 2 s")

# ------------------------------------------------------------------ acesso (onde a cadeira recua)

static func _access(t) -> void:
	var s := _session()
	var cat := s.build_catalog
	var plan := s.build_plan
	t.eq(cat.access_of("desk").size(), 1, "a mesa tem uma zona de acesso")
	t.ok(cat.ignores_access("chair") and cat.ignores_access("coffee_table") and not cat.ignores_access("plant_areca"), "cadeira e mesa de centro não obstruem o acesso")
	var free := BuildRules.check(s.state, cat, plan, "desk", "ground", -40, -40, 0)
	t.ok(bool(free.ok) and not bool(free.warn), "mesa em campo livre: verde")
	# zona de acesso no mundo: rot 0 = frente para +z; rot 1 = frente para +x
	var z0 := BuildRules.access_zones(cat, "desk", -40, -40, 0, 0)
	var c0 := BuildRules.center_m(cat.item("desk"), -40, -40, 0, cat.cell_m)
	t.near((z0[0].obb as Obb).c.x, c0.x, "acesso rot 0: mesmo x")
	t.near((z0[0].obb as Obb).c.y, c0.y + 0.8, "acesso rot 0: 0,8 m à frente (+z)")
	var z1 := BuildRules.access_zones(cat, "desk", -40, -40, 1, 0)
	var c1 := BuildRules.center_m(cat.item("desk"), -40, -40, 1, cat.cell_m)
	t.near((z1[0].obb as Obb).c.x, c1.x + 0.8, "acesso rot 1: 0,8 m à frente (+x)")
	t.near((z1[0].obb as Obb).c.y, c1.y, "acesso rot 1: mesmo z")
	# encostar a mesa de frente numa coluna: a cadeira não tem onde recuar
	var near_col := BuildRules.check(s.state, cat, plan, "desk", "ground", -2, -37, 0)   # frente (+z) vira para a coluna em z=-13,2..-12,8
	# (coluna em z −13,2..−12,8; mesa cz −37 → z −14,8..−14,0; zona de acesso −14,0..−13,2)
	t.ok(bool(near_col.ok) and not bool(near_col.warn), "acesso livre (termina antes da coluna): verde")
	var tight := BuildRules.check(s.state, cat, plan, "desk", "ground", -2, -36, 0)        # zona chega a −12,8: toca a coluna
	t.ok(bool(tight.ok) and bool(tight.warn) and String(tight.warning).contains("cadeira"), "a coluna invade o acesso: amarelo: " + String(tight.warning))
	# cadeira diante da mesa NÃO bloqueia o acesso (é o normal); planta bloqueia (amarelo)
	var desk := BuildRules.place(s.state, cat, plan, "desk", "ground", -40, -40, 0)
	t.ok(bool(desk.ok), "mesa colocada")
	var chair := BuildRules.check(s.state, cat, plan, "chair", "ground", -39, -36, 0)     # à frente da mesa, dentro do acesso
	t.ok(bool(chair.ok) and not bool(chair.warn), "cadeira no acesso da mesa: verde: " + String(chair.warning))
	var plant := BuildRules.check(s.state, cat, plan, "plant_areca", "ground", -40, -36, 0)
	t.ok(bool(plant.ok) and bool(plant.warn) and String(plant.warning).contains("Estação") == false and String(plant.warning).contains("Mesa de trabalho"), "planta no acesso da mesa: amarelo: " + String(plant.warning))
	# dois itens bloqueados: o texto conta
	var desk2 := BuildRules.place(s.state, cat, plan, "desk", "ground", -30, -40, 0)
	t.ok(bool(desk2.ok), "segunda mesa")
	var both := BuildRules.check(s.state, cat, plan, "planter_l", "ground", -38, -36, 0)   # 4,4 m de largura cobre os dois acessos
	t.ok(bool(both.ok) and bool(both.warn) and String(both.warning).contains("2 itens"), "bloqueia o acesso de dois itens: " + String(both.warning))
	# mover a própria mesa não conta o acesso dela como obstáculo de si mesma
	var mv := BuildRules.check(s.state, cat, plan, "desk", "ground", -40, -40, 0, int(desk.uid))
	t.ok(bool(mv.ok) and not bool(mv.warn), "mover a mesa no mesmo lugar: verde")

# ------------------------------------------------------------------ desfazer / refazer

static func _undo_redo(t) -> void:
	var s := _session(50000)
	var cat := s.build_catalog
	t.ok(not s.build_can_undo() and not s.build_can_redo(), "histórico começa vazio")
	t.ok(not bool(s.cmd_build_undo().ok), "desfazer sem histórico não faz nada")
	var m0 := s.state.money
	var p := s.cmd_build_place("workstation", "ground", -40, -40, 0, "")
	t.ok(bool(p.ok) and s.build_can_undo(), "colocar entra no histórico")
	var uid := int(p.uid)
	t.eq(s.state.money, m0 - cat.price_of("workstation"), "colocar cobra o preço")
	var u := s.cmd_build_undo()
	t.ok(bool(u.ok) and String(u.label).contains("Estação"), "desfazer colocação: " + String(u.label))
	t.eq(s.state.build_items.size(), 0, "o item some")
	t.eq(s.state.money, m0, "desfazer devolve o preço por inteiro")
	t.ok(s.build_can_redo() and not s.build_can_undo(), "agora dá para refazer")
	var r := s.cmd_build_redo()
	t.ok(bool(r.ok), "refazer")
	t.eq(s.state.build_items.size(), 1, "o item volta")
	t.eq(int(s.state.build_items[0].uid), uid, "com o mesmo uid")
	t.eq(s.state.money, m0 - cat.price_of("workstation"), "refazer cobra de novo")
	# passo novo apaga o que havia para refazer
	s.cmd_build_undo()
	s.cmd_build_place("chair", "ground", -30, -40, 0, "")
	t.ok(not s.build_can_redo(), "um passo novo invalida o refazer")
	t.ok(not bool(s.cmd_build_redo().ok) and s.state.build_items.size() == 1, "nada para refazer depois de um passo novo")
	s.cmd_build_undo()
	t.eq(s.state.build_items.size(), 0, "desfazer a cadeira deixa a sede vazia")
	# editar: desfazer volta a posição, a rotação e o giro fino
	var p2 := s.cmd_build_place("desk", "ground", -40, -40, 0, "")
	var uid2 := int(p2.uid)
	s.cmd_build_edit(uid2, -30, -35, 1, "", 15)
	t.eq(int(BuildRules.placed(s.state, uid2).cx), -30, "editado")
	t.ok(bool(s.cmd_build_undo().ok), "desfazer edição")
	var back := BuildRules.placed(s.state, uid2)
	t.ok(int(back.cx) == -40 and int(back.cz) == -40 and int(back.rot) == 0 and int(back.tilt) == 0, "edição desfeita volta tudo")
	t.ok(bool(s.cmd_build_redo().ok) and int(BuildRules.placed(s.state, uid2).tilt) == 15, "refazer edição")
	# editar sem mudar nada não vira passo
	var c0 := s.build_history.undo_count()
	s.cmd_build_edit(uid2, -30, -35, 1, "", 15)
	t.eq(s.build_history.undo_count(), c0, "edição idêntica não entra no histórico")
	# vender e desfazer: cobra o reembolso de volta e o item reaparece igual
	var before_sell := s.state.money
	var item_before := BuildRules.placed(s.state, uid2).duplicate()
	var sold := s.cmd_build_remove(uid2)
	t.ok(bool(sold.ok) and s.state.money == before_sell + int(sold.refund), "vender devolve o reembolso")
	s.state.money = 0
	var fail := s.cmd_build_undo()
	t.ok(not bool(fail.ok) and String(fail.error).contains("Dinheiro"), "sem saldo não dá para desfazer a venda: " + String(fail.error))
	t.ok(s.build_can_undo() and BuildRules.index_of(s.state, uid2) < 0, "a venda continua no histórico, sem mexer no estado")
	s.state.money = 10000
	t.ok(bool(s.cmd_build_undo().ok), "com saldo, desfaz a venda")
	t.eq(BuildRules.placed(s.state, uid2), item_before, "o item volta exatamente igual")
	t.eq(s.state.money, 10000 - int(sold.refund), "e o reembolso é cobrado de volta")
	# o lugar foi ocupado por fora do histórico: o passo é descartado com mensagem
	s.cmd_build_remove(uid2)
	BuildRules.place(s.state, cat, s.build_plan, "desk", "ground", int(item_before.cx), int(item_before.cz), int(item_before.rot), "", int(item_before.tilt))   # ocupa o lugar fora do histórico
	var blocked := s.cmd_build_undo()
	t.ok(not bool(blocked.ok) and String(blocked.error).contains("Não foi possível"), "lugar ocupado: " + String(blocked.error))
	# limite e troca de campanha
	var s2 := _session(10000000)
	for i in 60:
		s2.cmd_build_place("plant_snake", "ground", -45 + (i % 10) * 5, -45 + int(i / 10) * 5, 0, "")
	t.eq(s2.build_history.undo_count(), BuildHistory.MAX, "o histórico guarda no máximo 50 passos")
	s2.state = CompanyState.new()
	t.ok(not s2.build_can_undo(), "campanha nova começa sem histórico")

# ------------------------------------------------------------------ saves antigos

static func _save_compat(t) -> void:
	var old := [{"uid": 3, "id": "desk", "floor": "ground", "cx": 1, "cz": 2, "rot": 1, "color": ""}]
	var clean := BuildRules.sanitize(old)
	t.ok(clean.size() == 1 and int(clean[0].tilt) == 0, "save sem tilt abre com tilt 0")
	var newer := BuildRules.sanitize([{"uid": 1, "id": "desk", "floor": "ground", "cx": 0, "cz": 0, "rot": 0, "tilt": 37, "color": ""},
		{"uid": 2, "id": "desk", "floor": "ground", "cx": 0, "cz": 0, "rot": 0, "tilt": 80, "color": ""}])
	t.eq(int(newer[0].tilt), 30, "tilt 37 do save é arredondado para 30")
	t.eq(int(newer[1].tilt), 45, "tilt 80 do save é limitado a 45")
	var s := _session()
	s.cmd_build_place("desk", "ground", -40, -40, 0, "", 15)
	t.eq(int(s.state.build_items[0].tilt), 15, "o item guarda o giro fino")
	s.state.founded = true
	s.state.company_name = "Teste"
	var saved := CompanyFounding.to_save(s.state)
	var loaded := CompanyFounding.state_from_save(JSON.parse_string(JSON.stringify(saved.data)))
	t.ok(loaded.build_items.size() == 1 and int(loaded.build_items[0].tilt) == 15, "o giro fino sobrevive a gravar e carregar (JSON)")

# ------------------------------------------------------------------ controlador: passo de giro

static func _controller(t, tree: SceneTree) -> void:
	if tree == null:
		t.ok(false, "o executor não passou a árvore de cena")
		return
	var s := ScenarioLoader.load_session()
	s.build_catalog = BuildDataLoader.load_catalog()
	s.build_plan = OfficePlan.make()
	s.state.money = 200000
	var root: Window = tree.root
	var cam := OrbitCamera.new()
	root.add_child(cam)
	cam.target = Vector3(0, 0, -13)
	cam.distance = 46.0
	cam.pitch = deg_to_rad(63.0)
	cam._apply()
	var b := Building.new()
	b.build(QualityProfile.settings(QualityProfile.Level.ECO))
	var layer := BuildLayer.new()
	layer.setup(b, s.build_catalog)
	var ctl := BuildController.new()
	root.add_child(ctl)
	ctl.setup(s, cam, layer)
	ctl.enter("ground")
	ctl.pick_item("desk")
	t.eq(ctl.rot_step, 90, "passo padrão é 90°")
	ctl.set_rot_step(15)
	ctl.rotate_item()
	t.ok(ctl.rot == 0 and ctl.tilt == 15, "passo de 15°: tilt 15")
	ctl.rotate_item()
	ctl.rotate_item()
	t.eq(ctl.tilt, 45, "três giros de 15° = 45°")
	ctl.rotate_item()
	t.ok(ctl.rot == 1 and ctl.tilt == -30, "o quarto passa de 45°: rot 1 e tilt −30 (total 60°)")
	t.near(BuildRules.yaw_deg(ctl.rot, ctl.tilt), 60.0, "giro total 60°")
	ctl.set_rot_step(45)
	ctl.rotate_item()
	t.ok(ctl.rot == 1 and ctl.tilt == 15, "passo de 45°: de −30 vai a 15 (total 105°)")
	ctl.set_rot_step(90)
	ctl.rotate_item()
	t.ok(ctl.rot == 2 and ctl.tilt == 15, "passo de 90° só soma 90°, mantendo o ajuste fino")
	ctl.set_rot_step(33)
	t.eq(ctl.rot_step, 90, "passo inválido é ignorado")
	# escolher outro item zera o ajuste fino
	ctl.pick_item("sofa")
	t.ok(ctl.rot == 0 and ctl.tilt == 0, "novo item começa sem giro")
	# o centro se mantém ao girar (a menos de meia célula)
	var c0 := ctl.ghost_center()
	ctl.set_rot_step(90)
	ctl.rotate_item()
	t.ok(ctl.ghost_center().distance_to(c0) <= session_cell(s) * 0.75, "girar 90° mantém o centro")
	# confirmar guarda o ajuste fino; desfazer pelo controlador tira o item
	ctl.pick_item("plant_areca")
	ctl.set_rot_step(15)
	ctl.rotate_item()
	ctl.confirm()
	t.ok(s.state.build_items.size() == 1 and int(s.state.build_items[0].tilt) == 15, "o item colocado leva o giro fino")
	ctl.undo()
	t.eq(s.state.build_items.size(), 0, "desfazer pelo controlador")
	ctl.redo()
	t.eq(s.state.build_items.size(), 1, "refazer pelo controlador")
	ctl.leave()
	ctl.queue_free()
	cam.queue_free()
	b.free()

static func session_cell(s: GameSession) -> float:
	return s.build_catalog.cell_m
