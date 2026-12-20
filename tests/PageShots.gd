extends Node
## Captura todas as páginas em /tmp/pages/ (xvfb, 2400x1080): xvfb-run -s "-screen 0 2400x1080x24" godot --path . --resolution 2400x1080 res://tests/PageShots.tscn
const OUT := "/tmp/pages/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Game.new_game("Aurora Tech")
	var c: Company = Game.company
	var screen: Control = load("res://src/scenes/GameScreen.tscn").instantiate()
	add_child(screen)
	for prof in ["engineer", "programmer", "researcher", "designer"]:
		c.auto_fill(prof, 0, 0.0)
	c.research_points = 600.0
	c.do_research("res_specs")
	screen._show_page("products")
	screen._pages["products"]._start()
	for i in 160:
		Game.advance_day()
		for p in c.products:
			if p.state == Product.STATE_READY:
				c.release(p.id)
	c.money = 900000.0
	Game.notice.emit("Contratados: 2", "good")
	for d in screen.PAGE_DEFS:
		while screen._overlay != null:
			screen._close_overlay()
			await get_tree().process_frame
		screen._show_page(d.id)
		Game.changed.emit()
		await _shot(str(d.id))
	# sistema próprio com outra aparência + central de notificações
	c.research_levels["res_os"] = 1
	c.set_os_look("theme", "light")
	c.set_os_look("icons", "round")
	c.set_os_look("notif", "banner")
	c.set_os_look("wall", "sunset")
	c.set_os_look("clock", "side")
	c.set_os_look("widget", "music")
	c.add_log("Seu produto Vega P6 passou de 1.000 unidades vendidas.", "good")
	c.add_log("Defeito de fábrica detectado no lote 3.", "bad")
	while screen._overlay != null:
		screen._close_overlay()
		await get_tree().process_frame
	screen._show_page("system")
	Game.changed.emit()
	await _shot("system_b")
	c.own_os = {"version": 2, "name": "Lumen OS", "focus": {"perf": 4, "visual": 3, "eco": 1, "secure": 2}, "features": ["dark", "sandbox"], "owned": ["dark", "sandbox"]}
	screen._show_page("system")
	Game.changed.emit()
	await _shot("system_arch")
	c.own_os["version"] = 4
	c.own_os["licensees"] = [str(c.market.rivals[0].name)]
	screen._pages["system"]._tab = 2
	screen._pages["system"]._last_sig = "\u0001"
	Game.changed.emit()
	await _shot("system_lic")
	screen._open_notifs()
	await _shot("notifs")
	screen._close_overlay()
	await get_tree().process_frame
	for i in 6:
		c.market.react_to_launch("phone", 500.0, 600.0, c.day + i)
	screen._show_page("market")
	screen._pages["market"]._sel = "Apple"
	screen._pages["market"].rebuild()
	await _shot("market")
	c.research_points = 900.0
	c.do_research("res_tech")
	c.do_research("res_tech")
	screen._show_page("research")
	screen._pages["research"].rebuild()
	await _shot("research")
	c.money = 5000000.0
	c.reputation = 60.0
	Stores.open(c, Stores.default_spec("br"))
	Stores.open(c, Stores.default_spec("ar"))
	screen._show_page("stores")
	await _shot("stores_open")
	screen._pages["stores"]._tab = "mine"
	screen._pages["stores"].rebuild()
	await _shot("stores_mine")
	var dp: Product = c.products[0]
	dp.state = Product.STATE_DEV
	dp.work_done = dp.work_required * 0.5
	var rp: Product = c.products[0]
	rp.state = Product.STATE_RELEASED
	rp.stock = 120
	rp.avg_cost = 95.0
	rp.orders = [{"qty": 200, "unit": 95.0, "ready": c.day + 5}]
	screen._show_page("ops")
	screen._pages["ops"].rebuild()
	await _shot("ops_stock")
	screen._show_page("dash")
	screen._pages["dash"].rebuild()
	await _shot("dash")
	Tutorial.start(c)
	c.tutorial["step"] = 1
	screen._show_page("team")
	screen._refresh_all()
	await _shot("coach")
	screen._toggle_rail()
	screen._show_page("stores")
	await _shot("rail_small")
	screen._toggle_rail()
	c.tutorial["on"] = false
	screen._show_page("team")
	screen._refresh_all()
	await _shot("team")
	c.research_levels["res_chips"] = 3
	var _cd: Dictionary = Chips.default_design(c)
	_cd.merge({"id": 1, "name": "Aurora C1", "bug": 0.05, "cores": 6, "ecores": 4, "gpu": 4, "npu": 1, "arch": "perf"}, true)
	c.chips.append(_cd)
	c.research_levels["res_specs"] = 4
	screen._show_page("chips")
	var cp = screen._pages["chips"]
	cp._d = Chips.default_design(c)
	cp._d.name = "Aurora C1"
	cp._d.gpu = 4
	cp._d.ecores = 4
	cp._d.isp = true
	cp._d.mem = 1
	cp._d.cores = 8
	cp._touch()
	await _shot("chip_lab")
	screen._show_page("products")
	var pp = screen._pages["products"]
	pp._start()
	pp._step = 2
	pp._touch()
	await _shot("hw_step")
	c.day += 100
	Decisions.open(c, "supplier_hike")
	screen._refresh_all()
	await _shot("decision")
	screen._close_overlay()
	var rel: Array = c.released_products()
	if not rel.is_empty():
		screen._show_teardown(rel[0])
		await _shot("teardown")
		screen._close_overlay()
		screen._show_update(rel[0])
		await _shot("update")
		screen._close_overlay()
	c.reputation = 80.0
	screen._show_presentation()
	await _shot("present_plan")
	var wz: PresentationWizard = null
	for n in screen.find_children("*", "PresentationWizard", true, false):
		wz = n
	if wz != null:
		wz._country = "de"
		wz._plan()
		var subs := Presentations.subjects(c)
		if not subs.is_empty():
			wz._kind = str(subs[0].kind)
			wz._id = int(subs[0].id)
		wz._go()
		await get_tree().create_timer(3.2).timeout
		await _shot("present_stage")
	screen._close_overlay()
	UIFx.confetti(screen, Vector2(1200, 300))
	await get_tree().create_timer(0.25).timeout
	await _shot("confetti")
	screen.queue_free()
	var f: Control = load("res://src/scenes/FoundingScreen.tscn").instantiate()
	add_child(f)
	await _shot("founding")
	f.queue_free()
	var st: Control = load("res://src/scenes/SettingsScreen.tscn").instantiate()
	add_child(st)
	await _shot("settings")
	get_tree().quit()

func _shot(n: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
