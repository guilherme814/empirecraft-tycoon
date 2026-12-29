extends SceneTree
## Sequências de toque de ponta a ponta: monta a demonstração com a HUD e injeta toques de verdade
## (InputEventScreenTouch / ScreenDrag, passando por Input, com a emulação de mouse ligada como no Android).
## Rodar sob xvfb (o modo headless não deixa a janela do tamanho do aparelho):
##   xvfb-run -a -s "-screen 0 2400x1080x24" godot --rendering-driver opengl3 --path . --resolution 2400x1080 --script res://tests/touch/touch_flow.gd
## Falha (exit 1) se qualquer verificação falhar.

var r: TouchRig
var d: Node
var h: HudRoot

func ok(c: bool, msg: String) -> void:
	r.ok(c, msg)

func _init() -> void:
	r = TouchRig.new(self)
	root.disable_3d = true   # o teste confere a HUD e o estado da câmera; sem desenhar o 3D roda rápido
	var scene: PackedScene = load("res://scenes/demo/visual_demo.tscn")
	d = scene.instantiate()
	root.add_child(d)
	await r.settle(8)
	h = d.hud
	h.force_scale = 1.7          # a escala do Xiaomi 12 (2400x1080)
	h._apply_device_scale()
	h._dirty = true
	await r.settle(4)
	ok(h.compact and absf(root.get_visible_rect().size.y - 635.3) < 1.0, "o teste roda no layout do celular (1411x635 lógicos)")
	await _seq_top_bar()
	await _seq_rail_and_back()
	await _seq_studio_scroll()
	await _seq_studio_taps()
	await _seq_dialogs()
	await _seq_departments_scroll()
	await _seq_camera_not_stolen()
	print("%d verificações de toque, %d falhas" % [r.checks, r.fails])
	print("TOUCH FLOW PASSED" if r.fails == 0 else "TOUCH FLOW FAILED")
	quit(0 if r.fails == 0 else 1)

# ------------------------------------------------------------------ sequências

func _seq_rail_and_back() -> void:
	print("-- sequência: trilho, seções e voltar")
	var b := r.find(h.rail, "Rail_produtos") as Control
	ok(b != null, "botão Produtos do trilho existe")
	await r.tap(b)
	await r.settle()
	ok(h.navstate.is_open and h.navstate.dept == "produtos", "tocar em Produtos abre o departamento")
	var eq := r.find(h.rail, "Rail_equipe") as Control
	await r.tap(eq)
	await r.settle()
	ok(h.navstate.dept == "equipe", "tocar em Equipe troca de departamento")
	await r.tap(r.find(h.rail, "Rail_produtos") as Control)
	await r.settle()
	var x := r.find(h.dept_screen, "Fechar") as Control
	await r.tap(x)
	await r.settle()
	ok(not h.navstate.is_open, "tocar no X fecha o departamento")

func _open_studio() -> void:
	h.open_studio()
	await r.settle()

func _seq_studio_scroll() -> void:
	print("-- sequência: rolar as colunas do Studio com o dedo")
	await _open_studio()
	var st: StudioScreen = h.studio
	var list: ScrollContainer = null
	var all: Array = r.scrolls(st)
	for sc in all:
		if (sc as Node).find_child("Grupo_design", true, false) != null:
			list = sc
	ok(list != null, "achou a lista de grupos")
	if list == null:
		return
	var maxv := int(list.get_v_scroll_bar().max_value - list.get_v_scroll_bar().page)
	ok(maxv > 60, "a lista de grupos é maior que a janela (%d px a rolar)" % maxv)
	var g_before := st.group_index
	var btn := r.visible_button(list)
	ok(btn != null, "há um botão à vista na lista para o dedo tocar")
	var start := r.win(btn)
	await r.drag(start, start + Vector2(0, -260) * 1.7, 10)
	await r.settle(20)
	ok(list.scroll_vertical > 40, "arrastar com o dedo SOBRE um botão rola a lista (rolou %d)" % list.scroll_vertical)
	ok(st.group_index == g_before, "o arraste não escolhe o grupo onde o dedo começou")
	var pos_after := list.scroll_vertical
	print("menor alvo de toque no Studio: ", r.smallest_target(st))
	if OS.get_environment("TOUCH_SHOT") != "":
		await r.settle(4)
		await r.snap(OS.get_environment("TOUCH_SHOT") + "_depois_do_arraste.png")
	# arrastar para baixo volta ao topo
	var b2 := r.visible_button(list, true)
	var s2 := r.win(b2)
	await r.drag(s2, s2 + Vector2(0, 420) * 1.7, 10)
	await r.settle(30)
	ok(list.scroll_vertical < pos_after, "arrastar para baixo rola de volta (%d -> %d)" % [pos_after, list.scroll_vertical])
	# a coluna de opções também rola

func _seq_studio_taps() -> void:
	print("-- sequência: tocar em grupos, peças e cores do Studio")
	var st: StudioScreen = h.studio
	st.select_group(0)
	await r.settle()
	var g2 := r.find(st, "Grupo_soc") as Control
	await r.tap(g2)
	await r.settle()
	ok(st.group_index == 2, "tocar num grupo abre o grupo")
	var s: StudioSession = st.s
	var before := String(s.draft.selections.get("soc", ""))
	var target := ""
	var all: Array = []
	r.nodes(st, all)
	for n in all:
		if n is StudioOptionCard and not (n as StudioOptionCard).disabled and not (n as StudioOptionCard).checked and String(n.name).begins_with("Opcao_soc"):
			target = String(n.name).substr(6)
			break
	ok(target != "", "há outro processador disponível para tocar")
	if target != "":
		await r.tap(r.find(st, "Opcao_" + target) as Control)
		await r.settle()
		ok(String(s.draft.selections.get("soc", "")) == target and target != before, "tocar na peça escolhe a peça (%s)" % target)


func _audit_studio_groups() -> void:
	var st: StudioScreen = h.studio
	var names := {}
	for i in StudioText.GROUPS.size():
		st.select_group(i)
		await r.settle(2)
		for b in r.scroll_blockers(st):
			names[b] = true
	ok(names.is_empty(), "Studio: nenhum controle engole o arraste " + str(names.keys()))
	var small: Array = r.small_targets(st, 44.0)
	ok(small.is_empty(), "Studio: alvos de toque >= 44 " + str(small))

func _seq_dialogs() -> void:
	await _audit_studio_groups()
	print("-- sequência: janelas do Studio")
	var st: StudioScreen = h.studio
	await r.tap(r.find(st, "Modelos") as Control)
	await r.settle()
	ok(st.dialog_visible(), "tocar em Modelos abre a janela")
	var m := r.find(st, "Modelo_gaming") as Control
	if m != null:
		await r.tap(m)
		await r.settle()
		ok(String(st.s.draft.selections.get("cooling", "")) != "", "tocar num modelo monta o projeto")
	await r.tap(r.find(st, "Voltar") as Control)
	await r.settle()
	ok(not h.studio.visible, "tocar em voltar fecha o Studio")

func _seq_camera_not_stolen() -> void:
	print("-- sequência: arrastar sobre a HUD não mexe na câmera")
	h.open_studio()
	await r.settle()
	var cam: OrbitCamera = d.cam
	var before := [cam.yaw, cam.pitch, cam.target, cam.distance]
	var c := r.win(h.studio)
	await r.drag(c, c + Vector2(-200, 0), 8)
	await r.settle()
	ok([cam.yaw, cam.pitch, cam.target, cam.distance] == before, "arrastar sobre o Studio não mexe na câmera 3D")
	h.close_studio()
	await r.settle()
	# fora da HUD, arrastar gira a câmera (o bloqueio não pode vazar para o resto da tela)
	h.navstate.close()
	await r.settle()
	var yaw0 := cam.yaw
	var a := r.win_pt(Vector2(1500, 700))
	await r.drag(a, a + Vector2(-260, 0), 8)
	await r.settle()
	ok(not is_equal_approx(cam.yaw, yaw0), "arrastar no cenário livre ainda gira a câmera")

func _seq_top_bar() -> void:
	print("-- sequência: barra superior (pausa, avisos, configurações)")
	var st := h.session.state
	var was := st.paused
	await r.tap(h.top.b_pause)
	ok(st.paused != was, "tocar em Pausar alterna a pausa")
	await r.tap(h.top.b_pause)
	ok(st.paused == was, "tocar de novo volta")
	await r.tap(h.top.b_gear)
	await r.settle()
	ok(h.settings.visible, "tocar na engrenagem abre as configurações")
	ok(r.scroll_blockers(h.settings).is_empty(), "configurações: nada engole o arraste " + str(r.scroll_blockers(h.settings)))
	await r.tap(h.top.b_gear)
	await r.settle()
	ok(not h.settings.visible, "tocar de novo fecha")
	await r.tap(h.top.b_bell)
	await r.settle()
	ok(h.notif.visible, "tocar no sino abre os avisos")
	ok(r.scroll_blockers(h.notif).is_empty(), "avisos: nada engole o arraste " + str(r.scroll_blockers(h.notif)))
	await r.tap(h.top.b_bell)
	await r.settle()
	var small: Array = r.small_targets(h.top, 48.0)
	ok(small.is_empty(), "barra superior: alvos de toque >= 48 " + str(small))
	var rs: Array = r.small_targets(h.rail, 48.0)
	ok(rs.is_empty(), "trilho: alvos de toque >= 48 " + str(rs))

func _seq_departments_scroll() -> void:
	print("-- sequência: todos os departamentos, seção por seção")
	for dept in ["sede", "equipe", "produtos", "tecnologia", "producao", "lojas", "mercado", "financas"]:
		var b := r.find(h.rail, "Rail_" + dept) as Control
		if b == null:
			continue
		await r.tap(b)
		await r.settle(6)
		ok(h.navstate.dept == dept, "toque abre %s" % dept)
		var blockers: Array = r.scroll_blockers(h.dept_screen)
		ok(blockers.is_empty(), "%s: nada engole o arraste %s" % [dept, str(blockers)])
		var targets: Array = r.small_targets(h.dept_screen, 44.0)
		ok(targets.is_empty(), "%s: alvos de toque >= 44 %s" % [dept, str(targets)])
		# a lista de seções rola com o dedo quando passa da janela
		for sc in r.scrolls(h.dept_screen):
			var s2 := sc as ScrollContainer
			var maxv := int(s2.get_v_scroll_bar().max_value - s2.get_v_scroll_bar().page)
			if maxv > 20:
				var bt := r.visible_button(s2)
				if bt != null:
					var a := r.win(bt)
					var before := s2.scroll_vertical
					await r.drag(a, a + Vector2(0, -200) * 1.7, 8)
					await r.settle(15)
					ok(s2.scroll_vertical > before, "%s: a lista rola com o dedo (%d -> %d)" % [dept, before, s2.scroll_vertical])
		var x := r.find(h.dept_screen, "Fechar") as Control
		await r.tap(x)
		await r.settle(4)
