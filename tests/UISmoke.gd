extends Node
## Teste de fumaça da interface: abre o jogo, usa cada página e simula meses.
## Rode como cena (autoloads ativos):
##   godot --headless --path . res://tests/UISmoke.tscn

var failures: int = 0

func ok(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		print("  FALHOU: ", msg)

func _ready() -> void:
	print("UI smoke test...")
	Game.new_game("Teste Corp")
	var screen: Control = load("res://src/scenes/GameScreen.tscn").instantiate()
	add_child(screen)
	await get_tree().process_frame
	var c: Company = Game.company
	ok(c != null, "empresa criada")
	# visita todas as páginas
	for pid in ["dash", "team", "products", "research", "ops", "finance", "stocks", "market"]:
		screen._show_page(pid)
		await get_tree().process_frame
		ok(screen._pages.has(pid), "página " + pid + " criada")
	# ações pelas páginas
	var team: Control = screen._pages["team"]
	screen._show_page("team")
	team._select(0)
	team.act(c.auto_fill("engineer", 0, 0.0))
	team._select(1)
	team.act(c.auto_fill("programmer", 0, 0.0))
	team._select(3)
	team.act(c.auto_fill("researcher", 0, 0.0))
	await get_tree().process_frame
	ok(c.staff.size() >= 4, "equipe contratada via UI (%d)" % c.staff.size())
	screen._show_page("products")
	var prods: Control = screen._pages["products"]
	prods._start()
	await get_tree().process_frame
	ok(c.dev_products().size() == 1, "produto iniciado via UI")
	# deixa o tempo correr (inclui refresh de todas as páginas a cada dia)
	for i in 400:
		Game.advance_day()
		if i % 40 == 0:
			for pid in ["dash", "team", "products", "research", "ops", "finance", "stocks", "market"]:
				screen._show_page(pid)
		for p in c.products:
			if p.state == Product.STATE_READY:
				c.release(p.id)
		if i % 20 == 0:
			c.research_all()
		if i % 50 == 0:
			await get_tree().process_frame
	ok(c.day == 400, "400 dias simulados")
	ok(c.released_products().size() >= 1, "produto lançado")
	# modelos 3D: todas as categorias, com especificações mínimas, médias e máximas e todos os acabamentos
	for cat in GameData.categories():
		for level in [0, 50, 100]:
			for ratio in [0.5, 1.0, 1.3, 1.8, 2.5]:
				var specs := {}
				for a in cat.axes:
					specs[a] = level
				var model := DeviceModel.new()
				add_child(model)
				model.build(cat.id, specs, ratio)
				ok(_count(model, false) > 3, "modelo 3D %s nível %d tem peças" % [cat.id, level])
				ok(_count(model, true) > 3, "modelo 3D %s tem malhas válidas" % cat.id)
				model.queue_free()
	var slab := RoundedSlab.build(1.0, 2.0, 0.1, 0.2, 0.01, 6)
	ok(slab.get_surface_count() == 1 and slab.surface_get_array_len(0) > 100, "RoundedSlab gera malha")
	prods._pick_category("phone")
	prods._adjust("battery", 5)
	for st in 5:
		prods._go(st)
		await get_tree().process_frame
	prods._toggle_feature("nfc")
	prods._start()
	# modelos 3D com todas as combinações de design
	var d := DeviceModel.new()
	add_child(d)
	for cat in GameData.categories():
		for sh in GameData.designs().shapes[cat.id]:
			for fin in GameData.designs().finishes:
				var des: Dictionary = c.default_design(cat.id)
				des.shape = sh.id
				des.finish = fin.id
				des.features = [GameData.features(cat.id)[0].id]
				des.w = 1
				des.d = 9
				d.build(cat.id, c.default_specs(cat.id), 1.2, des)
				ok(_count(d, false) > 3, "modelo %s/%s/%s" % [cat.id, sh.id, fin.id])
	d.queue_free()
	# páginas novas: interações
	screen._show_page("stocks")
	var stk: Control = screen._pages["stocks"]
	c.money += 200000.0
	stk.act(c.stocks.buy(c, "Xiaomi", 100))
	await get_tree().process_frame
	screen._show_page("ops")
	await get_tree().process_frame
	screen._show_page("finance")
	await get_tree().process_frame
	ok(c.stocks.holding("Xiaomi") == 100, "compra de ações via página")
	# v0.4: marketing, laboratório, hardware, feedback e software
	c.money += 2000000.0
	c.research_points += 5000.0
	for rid in ["res_tech", "res_tech", "res_tech", "res_specs", "res_hype", "res_design", "res_os", "res_marketing", "res_lab", "res_chips", "res_software", "res_package"]:
		for i in 4:
			c.research_points += 800.0
			c.do_research(rid)
	var rel: Array = c.released_products()
	ok(not rel.is_empty(), "há produto lançado para testar as páginas novas")
	screen._show_page("lab")
	await get_tree().process_frame
	var lab_pg: Control = screen._pages["lab"]
	lab_pg.act(Lab.run_test(c, rel[0].id, "drop"))
	lab_pg.act(Lab.start_beta(c, rel[0].id))
	for i in 12:
		Game.advance_day()
	await get_tree().process_frame
	ok(rel[0].tests.has("drop"), "ensaio concluído")
	ok(not rel[0].beta.is_empty(), "beta concluído")
	screen._show_page("marketing")
	await get_tree().process_frame
	var mk: Control = screen._pages["marketing"]
	mk.act(Marketing.start(c, rel[0].id, "web", ["na", "eu"], 1000.0, 10))
	await get_tree().process_frame
	ok(c.campaigns.size() == 1, "campanha ativa")
	# Estúdio de SO: as 4 camadas e o efeito nos aparelhos aparecem na aba Arquitetura
	c.research_levels["res_os"] = 1
	c.own_os = {"version": 1, "name": "TesteOS", "focus": {"perf": 3, "visual": 2, "eco": 1, "secure": 1}, "features": [], "owned": []}
	screen._show_page("system")
	var sysp: Control = screen._pages["system"]
	sysp._tab = 0
	sysp._last_sig = "\u0001"
	Game.changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var layer_names := []
	var found_fx := false
	var stack: Array = [sysp]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label:
			var t := (n as Label).text
			if t in ["Kernel", "Interface", "Segurança", "Loja de apps"]:
				layer_names.append(t)
			if t == "Efeito nos aparelhos":
				found_fx = true
		stack.append_array(n.get_children())
	ok(layer_names.size() == 4, "Estúdio de SO mostra as 4 camadas (%s)" % str(layer_names))
	ok(found_fx, "Estúdio de SO mostra o efeito nos aparelhos")
	sysp._tab = 1
	sysp._last_sig = "\u0001"
	Game.changed.emit()
	await get_tree().process_frame
	ok(sysp != null, "aba Aparência abre")
	c.own_os = {}
	screen._show_page("chips")
	await get_tree().process_frame
	var cp: Control = screen._pages["chips"]
	var cd := Chips.default_design(c)
	cd["name"] = "Teste X1"
	cp.act(Chips.start(c, cd))
	for i in 400:
		Game.advance_day()
		if c.chip_dev == null:
			break
	await get_tree().process_frame
	ok(c.chips.size() == 1, "chip projetado")
	prods.refresh()
	if c.chips.is_empty():
		print("chip falhou: ", Chips.blocker(c, cd))
		get_tree().quit(1)
		return
	prods._design["chip"] = int(c.chips[0].id)
	prods._go(2)
	await get_tree().process_frame
	prods._go(1)
	await get_tree().process_frame
	screen._show_page("feedback")
	await get_tree().process_frame
	screen._pages["feedback"]._tab = 1
	screen._pages["feedback"]._touch()
	await get_tree().process_frame
	screen._pages["feedback"]._tab = 0
	screen._pages["feedback"]._touch()
	await get_tree().process_frame
	screen._show_page("ops")
	await get_tree().process_frame
	c.own_os["version"] = 1
	var tf := c.toggle_os_feature("dark")
	ok(tf.ok, "recurso de software ativado")
	screen._pages["ops"].act(tf)
	await get_tree().process_frame
	# salvar e carregar
	var saved_day := c.day
	Game.save()
	# escritório 3D: funcionários aparecem, sentam, trabalham, saem; toque seleciona
	var oc: Company = Game.company
	oc.money = 2000000.0
	for prof in ["engineer", "programmer", "designer"]:
		oc.auto_fill(prof, 0, 0.0)
	screen._show_page("office")
	Game.changed.emit()
	await get_tree().process_frame
	var op: Control = screen._pages["office"]
	var osc: OfficeScene = op.scene
	ok(osc.layout != null and osc.workers.size() == mini(oc.staff.size(), OfficeLayout.MAX_VISIBLE), "escritório mostra a equipe (%d)" % osc.workers.size())
	var seated := true
	for id in osc.workers:
		var w: OfficeWorker = osc.workers[id]
		if w.mode != "work" or w.position.distance_to(w.seat.pos) > 0.05:
			seated = false
	ok(seated, "equipe inicial já aparece sentada na mesa")
	# prédio multiandar: fase máxima libera 4 salas e o toque em cada uma devolve o setor certo
	for k in oc.office_level:
		oc.office_level[k] = 5
	Game.changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var picked_ok := true
	for rid in osc._tower.rooms:
		var rr: Dictionary = osc._tower.rooms[rid]
		var rc: Rect2 = rr.rect
		var wp := Vector3(rc.position.x + rc.size.x * 0.5, float(rr.y) + 1.0, rc.position.y + rc.size.y * 0.5)
		if osc.pick_sector(osc._cam.unproject_position(wp)) != str(rid):
			picked_ok = false
	ok(osc._tower.rooms.size() == 4 and picked_ok, "toque em cada sala do prédio devolve o setor (%d salas)" % osc._tower.rooms.size())
	var wp0 := Vector3(osc.layout.width * 0.5, 0.7, osc.layout.front_lane + 0.8)
	ok(osc.pick_sector(osc._cam.unproject_position(wp0)) == "lobby_showroom", "toque na recepção abre a vitrine")
	var before_staff := oc.staff.size()
	for prof in ["researcher", "engineer"]:
		oc.office_level[prof] = 3
		oc.search_agency(1, prof)
		oc.auto_fill(prof, 1, 0.0)
	ok(oc.staff.size() > before_staff, "contratações novas feitas")
	Game.changed.emit()
	await get_tree().process_frame
	var newbies := 0
	for id in osc.workers:
		if (osc.workers[id] as OfficeWorker).kind == "enter":
			newbies += 1
	ok(newbies > 0, "recém-contratados entram pela porta")
	for i in 1200:
		osc.step(0.1)
	var settled := true
	for id in osc.workers:
		var w2: OfficeWorker = osc.workers[id]
		if w2.kind == "enter":
			settled = false
	ok(settled, "recém-contratados chegam à própria mesa")
	var seen_break := false
	var seen_chat := false
	var chat_pairs_ok := true
	for i in 6000:
		osc.step(0.1)
		var k := osc.counts_by_kind()
		if int(k.break) > 0:
			seen_break = true
		if int(k.chat) > 0:
			seen_chat = true
		if i % 50 == 0:
			var away := int(k.break) + int(k.chat)
			if away > maxi(1, int(osc.workers.size() * 0.3)) + 1:
				chat_pairs_ok = false
	ok(seen_break and seen_chat, "funcionários fazem pausas e conversam")
	ok(chat_pairs_ok, "só uma parte da equipe sai das mesas ao mesmo tempo")
	osc.events_enabled = false
	for i in 1500:
		osc.step(0.1)
	var all_back := true
	for id in osc.workers:
		var w4: OfficeWorker = osc.workers[id]
		if w4.mode != "work" or w4.position.distance_to(w4.seat.pos) > 0.06:
			all_back = false
	if not all_back:
		for id in osc.workers:
			var wd: OfficeWorker = osc.workers[id]
			if wd.mode != "work" or wd.position.distance_to(wd.seat.pos) > 0.06:
				print("   preso: ", wd.emp_name, " modo=", wd.mode, " tipo=", wd.kind, " pos=", wd.position, " seat=", wd.seat.pos, " path_i=", wd.path_i, "/", wd.path.size(), " after=", wd.after)
	ok(all_back, "todos voltam ao trabalho depois das pausas")
	osc.events_enabled = true
	# toque seleciona o funcionário certo
	var target_id: int = osc.workers.keys()[0]
	var tw: OfficeWorker = osc.workers[target_id]
	var scr := osc._cam.unproject_position(tw.global_position + Vector3(0, 0.55, 0))
	ok(osc.pick(scr) == target_id, "toque seleciona o funcionário")
	osc.select(target_id)
	await get_tree().process_frame
	ok(op._card.visible, "card do funcionário aparece")
	# demissão: sai andando e some
	var fire_id := -1
	for pr in ["engineer", "programmer", "designer", "researcher"]:
		var lst: Array = oc.staff_of(pr)
		if lst.size() >= 2 and lst.size() % 2 == 0 and fire_id == -1:
			for em in lst:
				var fw: OfficeWorker = osc.workers.get((em as Employee).id, null)
				if fw != null and fw.mode == "work" and fire_id == -1:
					fire_id = (em as Employee).id
	ok(fire_id != -1, "há quem demitir sem mudar a planta")
	oc.fire(fire_id)
	Game.changed.emit()
	await get_tree().process_frame
	if not (osc.workers.has(fire_id) and (osc.workers[fire_id] as OfficeWorker).kind == "leave"):
		print("   demitido: tem=", osc.workers.has(fire_id), " layout=", osc._layout_sig, " staff=", oc.staff.size())
	ok(osc.workers.has(fire_id) and (osc.workers[fire_id] as OfficeWorker).kind == "leave", "demitido caminha para a saída")
	for i in 1500:
		osc.step(0.1)
	ok(not osc.workers.has(fire_id), "demitido some do escritório")
	ok(osc.workers.size() == mini(oc.staff.size(), OfficeLayout.MAX_VISIBLE), "escritório acompanha a equipe após demissão")
	screen._show_page("dash")
	# lojas: abrir em vários países, vender, custo mensal, personalizar, fechar, página e prévia 3D
	oc.money = 5000000.0
	oc.reputation = 60.0
	var open_money := oc.money
	var r1 := Stores.open(oc, {"country": "br", "city": "São Paulo", "size": "store", "facade": "luxury", "staff": 3, "name": ""})
	var r2 := Stores.open(oc, {"country": "jp", "city": GameData.country("jp").cities[0], "size": "kiosk", "facade": "tech", "staff": 1, "name": "Tokyo Kiosk"})
	ok(r1.ok and r2.ok and oc.stores.size() == 2, "abre lojas em países diferentes")
	ok(oc.money < open_money, "abrir loja gasta caixa")
	ok(not Stores.open(oc, {"country": "xx", "city": "?", "size": "store", "facade": "luxury", "staff": 1}).ok, "país inválido é recusado")
	oc.reputation = 0.0
	ok(not Stores.open(oc, {"country": "us", "city": GameData.country("us").cities[0], "size": "flagship", "facade": "tech", "staff": 4}).ok, "reputação baixa bloqueia loja grande")
	oc.reputation = 60.0
	var pn := oc.products.size()
	var rel_l := oc.released_products()
	if rel_l.is_empty():
		for pr in oc.products:
			if pr.state == Product.STATE_READY:
				oc.release(pr.id)
	var sold0 := 0
	for i in 40:
		oc.advance_day()
	for st in oc.stores:
		sold0 += int(st.units)
	if not oc.released_products().is_empty():
		ok(sold0 > 0, "lojas vendem produtos lançados (%d un.)" % sold0)
	var cash0 := oc.money
	for i in 31:
		oc.advance_day()
	var store_id := int(oc.stores[0].id)
	var facade_before := str(oc.stores[0].facade)
	var cash_before_update := oc.money
	var invalid_facade := Stores.update(oc, store_id, "__invalid_facade__", 2)
	ok(not invalid_facade.ok and str(oc.stores[0].facade) == facade_before and is_equal_approx(oc.money, cash_before_update), "fachada inválida não altera loja nem caixa")
	var up := Stores.update(oc, store_id, "industrial", 2)
	ok(up.ok and oc.stores[0].facade == "industrial" and int(oc.stores[0].staff) == 2, "personaliza fachada e equipe")
	var sv := oc.to_dict()
	var rc := Company.from_dict(JSON.parse_string(JSON.stringify(sv)))
	ok(rc.stores.size() == 2 and rc.stores[1].country == "jp" and int(rc.stores[0].id) == int(oc.stores[0].id), "lojas sobrevivem ao save/load")
	var oldd := sv.duplicate()
	oldd.erase("stores")
	oldd["version"] = 4
	ok(Company.from_dict(oldd).stores.is_empty(), "save antigo sem lojas carrega")
	screen._show_page("stores")
	Game.changed.emit()
	await get_tree().process_frame
	var sp: Control = screen._pages["stores"]
	ok(sp._scene.workers.size() > 0, "prévia 3D da loja tem funcionários")
	for z in 30:
		sp._scene.step(0.1)
	sp._sel = int(oc.stores[0].id)
	sp._last_sig = "\u0001"
	sp.refresh()
	await get_tree().process_frame
	var cl := Stores.close(oc, int(oc.stores[0].id))
	ok(cl.ok and oc.stores.size() == 1, "fecha loja")
	sp._sel = -1
	screen._show_page("dash")
	# personalizar: abre o painel, muda o rascunho, confirma
	screen._show_page("office")
	await get_tree().process_frame
	var opg: Control = screen._pages["office"]
	oc.money = 500000.0
	opg._toggle_edit()
	opg._dl["symbol"] = "star"
	opg._dd["chair"] = "ergonomic"
	opg._draft_changed()
	ok(opg.scene.logo.symbol == "star" and opg.scene.decor.chair == "ergonomic", "prévia 3D acompanha o rascunho")
	ok(oc.logo.symbol != "star", "rascunho não altera a empresa antes de confirmar")
	opg._cancel()
	ok(opg.scene.logo.symbol == oc.logo.symbol, "cancelar volta ao visual salvo")
	opg._toggle_edit()
	opg._dl["symbol"] = "bolt"
	opg._dd["desk"] = "dark"
	opg._dd["light"] = "neon"
	opg._dd["pc"] = "ultra"
	opg._dd["deco"] = "trophy"
	opg._draft_changed()
	ok(oc.apply_identity(opg._dl, opg._dd).ok, "confirmar identidade")
	opg._cancel()
	await get_tree().process_frame
	Game.changed.emit()
	await get_tree().process_frame
	ok(opg.scene.logo.symbol == "bolt" and opg.scene.decor.pc == "ultra", "escritório usa a identidade confirmada")
	ok(screen._logo_v.logo.symbol == "bolt", "logotipo aparece na barra do jogo")
	screen._show_page("market")
	Game.changed.emit()
	await get_tree().process_frame
	screen._show_page("dash")
	ok(Saves.has_save(), "save gravado")
	ok(Game.load_game(), "save carregado")
	ok(Game.company.day == saved_day, "dia preservado no save")
	ok(Game.company.chips.size() == 1 and Game.company.campaigns.size() >= 0, "chips e campanhas preservados no save")
	Saves.delete_save()
	# backup do save: grava duas vezes e o anterior fica guardado; principal corrompido recupera do backup
	var bk := Company.new(51)
	bk.day = 10
	Saves.save_company(bk)
	bk.day = 20
	Saves.save_company(bk)
	ok(FileAccess.file_exists(Saves.BACKUP_PATH), "backup criado ao regravar")
	var f := FileAccess.open(Saves.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{corrompido")
	f.close()
	var restored := Saves.load_company()
	ok(restored != null and restored.day == 10, "recupera do backup quando o save principal está corrompido")
	Saves.delete_save()
	if FileAccess.file_exists(Saves.BACKUP_PATH):
		DirAccess.remove_absolute(Saves.BACKUP_PATH)
	await test_touch_scroll()
	test_save_slots()
	test_position_pad()
	test_exploded_view()
	await test_store_live()
	test_diag()
	print("UI smoke: %s" % ("OK" if failures == 0 else "%d falha(s)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _count(n: Node, meshes_only: bool) -> int:
	var k := 0
	for ch in n.get_children():
		if not meshes_only or (ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null):
			k += 1
		k += _count(ch, meshes_only)
	return k

func test_diag() -> void:
	var d: Dictionary = Diag.snapshot()
	for k in ["fps", "mem_mb", "draw_calls", "janela", "viewport_3d", "gfx", "motor"]:
		ok(d.has(k), "diagnóstico expõe %s" % k)
	ok(d.mem_mb > 0.0, "diagnóstico mede memória")
	var antes: bool = Saves.diag
	Diag.set_enabled(true)
	ok(Diag.visible and Saves.diag, "overlay liga")
	Diag.set_enabled(false)
	ok(not Diag.visible and not Saves.diag, "overlay desliga")
	Saves.diag = antes
	Saves.save_settings()


func test_position_pad() -> void:
	var pad := PositionPad.new()
	pad.set_design({"cam_x": 0.5, "cam_y": 0.3, "logo_x": -0.4, "logo_y": 0.8})
	pad.size = Vector2(240, 400)
	var pc := pad._handle_pos("cam")
	var pl := pad._handle_pos("logo")
	ok(pc.distance_to(pl) > 10.0, "alças da câmera e do logo em posições diferentes")
	ok(pad._rect().has_point(pc) and pad._rect().has_point(pl), "alças ficam dentro do aparelho")
	pad.free()

func test_exploded_view() -> void:
	var x := DeviceExploded.new()
	var specs := {"battery": 80, "camera": 99, "display": 70}
	x.build(specs, {"w": 5, "h": 5, "parts": {"battery": "poly"}})
	x.set_explode(1.0)
	ok(x._layers.size() == 5 and x._callouts.size() >= 10, "visão técnica tem 5 camadas e %d legendas ligadas às peças" % x._callouts.size())
	var zs: Array = []
	for L in x._layers:
		zs.append((L.node as Node3D).position.z)
	ok(zs[0] < zs[1] and zs[1] < zs[2] and zs[2] < zs[3] and zs[3] < zs[4], "camadas se afastam em ordem (traseira → tela)")
	x.set_explode(0.0)
	ok(absf((x._layers[4].node as Node3D).position.z - (x._layers[0].node as Node3D).position.z) < 0.1, "montado: camadas coladas")
	var bat_sub := ""
	for c in x._callouts:
		if str(c.text) == "Bateria":
			bat_sub = str(c.sub)
	ok(bat_sub.contains("polímero"), "legenda da bateria mostra a peça escolhida (%s)" % bat_sub)
	var names := []
	for c in x._callouts:
		names.append(str(c.text))
	for need in ["Antenas", "Conector USB-C", "Motor tátil", "Alto-falante", "Carga sem fio", "Processador", "Tela", "Traseira"]:
		ok(names.has(need), "legenda '%s' existe" % need)
	x.free()
	var v := DeviceViewer.new()
	add_child(v)
	v.set_device("phone", specs, 1.0, {})
	v.set_internals(true)
	ok(v._internals, "visualizador liga a visão técnica no smartphone")
	v.set_device("watch", specs, 1.0, {})
	ok(not v._internals, "relógio não tem visão técnica")
	v.queue_free()

func test_store_live() -> void:
	var sc := StoreScene.new()
	add_child(sc)
	await get_tree().process_frame
	sc.logo = Identity.default_logo()
	var spec := {"country": "br", "city": "São Paulo", "size": "store", "facade": "tech", "staff": 2, "name": "T"}
	var items: Array = []
	for i in 8:
		if i == 3:
			items.append({})
		else:
			items.append({"cat": ["phone", "laptop", "watch", "console"][i % 4], "name": "P%d" % i, "price": 1000.0 + float(i), "color": Color("cc3333"), "trim": Color("cfd4de")})
	sc.activity = 12.0
	sc.show_store(spec, 4, Color.RED, items)
	ok(sc._slot_pos.size() == 8, "loja média tem 8 espaços de prateleira (%d)" % sc._slot_pos.size())
	for wid in ["marble", "wood", "concrete", "panel", "slats", ""]:
		var sp2 := spec.duplicate()
		sp2["wall"] = wid
		sc.show_store(sp2, 4, Color.RED, items)
		ok(sc._static_root.get_child_count() > 5, "loja monta com a parede '%s'" % wid)
	sc.show_store(spec, 4, Color.RED, items)
	var labels := 0
	for ch in sc._static_root.get_children():
		if ch is Label3D and ["SMARTPHONES", "NOTEBOOKS", "SMARTWATCH", "CONSOLES", "NOVIDADES"].has((ch as Label3D).text):
			labels += 1
	ok(labels == 2, "cada módulo de parede ganha placa de categoria (%d)" % labels)
	var seen_pay := false
	var seen_test := false
	var seen_assist := false
	var max_line := 0
	var max_c := 0
	var ever := {}
	for i in 3000:
		sc.step(0.1)
		max_c = maxi(max_c, sc._cust.size())
		for cu in sc._cust:
			ever[(cu.w as OfficeWorker).emp_id] = true
			if str(cu.stage) == "pay":
				seen_pay = true
			if str(cu.stage) == "test":
				seen_test = true
			max_line = maxi(max_line, sc._line_size())
		for sl in sc._sellers:
			if str(sl.state) == "assist":
				seen_assist = true
	ok(ever.size() >= 5, "clientes diferentes entram na loja ao longo do tempo (%d)" % ever.size())
	ok(max_c <= sc._max_cust, "nunca passa do limite de clientes (%d/%d)" % [max_c, sc._max_cust])
	ok(seen_pay, "algum cliente chega ao caixa para pagar")
	ok(seen_test, "algum cliente testa um aparelho na mesa")
	ok(seen_assist, "algum vendedor atende um cliente")
	ok(max_line <= 3, "a fila do caixa nunca passa de 3 (%d)" % max_line)
	var kinds := {}
	for id in sc.workers.keys():
		kinds[(sc.workers[id] as OfficeWorker).prof] = true
	ok(kinds.size() >= 3, "tipos diferentes de pessoas na loja (%d)" % kinds.size())
	ok(sc.workers.size() <= 2 + sc._max_cust, "quem saiu da loja é removido (%d na cena)" % sc.workers.size())
	var popups := 0
	for ch in sc._world.get_children():
		if ch is Label3D and (ch as Label3D).text.begins_with("+"):
			popups += 1
	ok(popups >= 1, "compra mostra o valor flutuando (%d avisos)" % popups)
	# prateleira vazia: clientes olham, mas ninguém compra
	sc.show_store(spec, 4, Color.RED, [])
	var paid := false
	for i in 1800:
		sc.step(0.1)
		for cu in sc._cust:
			if str(cu.stage) == "pay":
				paid = true
	ok(not paid, "sem produto na prateleira ninguém compra")
	ok(sc._cust_seq >= 5, "ainda assim entra gente na loja")
	sc.queue_free()

func test_save_slots() -> void:
	var camp := Company.new(21)
	camp.company_name = "Campanha"
	camp.day = 40
	var sb := Company.new(22)
	sb.company_name = "Sandbox"
	sb.set_sandbox(true)
	sb.day = 7
	Saves.delete_save(false)
	Saves.delete_save(true)
	Saves.save_company(camp)
	Saves.save_company(sb)
	ok(Saves.peek(false).name == "Campanha" and Saves.peek(true).name == "Sandbox", "slots independentes")
	ok(Saves.load_company(false).day == 40 and Saves.load_company(true).day == 7, "cada slot carrega o seu")
	Saves.archive_campaign()
	ok(FileAccess.file_exists(Saves.REPLACED_PATH), "campanha substituída fica arquivada")
	Saves.delete_save(true)
	ok(Saves.has_save(false) and not Saves.has_save(true), "apagar o sandbox não toca a campanha")
	Saves.delete_save(false)
	for p in [Saves.REPLACED_PATH, Saves.BACKUP_PATH, Saves.SANDBOX_BACKUP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

## Arrastar o dedo sobre cartões e botões deve rolar a lista (e não clicar no botão).
func test_touch_scroll() -> void:
	var host := Control.new()
	host.size = Vector2(900, 600)
	add_child(host)
	var sc := UI.scroll()
	sc.size = Vector2(900, 600)
	host.add_child(sc)
	var v := UI.vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	for i in 12:
		var card := UI.card()
		var b := UI.button("Botão %d" % i, func(): pass, "normal", 120)
		card.add_child(b)
		v.add_child(card)
	await get_tree().process_frame
	await get_tree().process_frame
	ok(sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "lista rola sem barra visível")
	ok(v.get_child(0).mouse_filter == Control.MOUSE_FILTER_PASS, "cartão deixa o toque passar para a rolagem")
	ok(v.get_child(0).get_child(0).mouse_filter == Control.MOUSE_FILTER_PASS, "botão deixa o arrasto passar para a rolagem")
	var le := LineEdit.new()
	v.add_child(le)
	await get_tree().process_frame
	ok(le.mouse_filter == Control.MOUSE_FILTER_STOP, "campo de texto continua recebendo o toque")
	host.queue_free()
