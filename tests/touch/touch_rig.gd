class_name TouchRig
extends RefCounted
## Ferramentas de teste de toque: injeta ScreenTouch/ScreenDrag pelo Input (com a emulação de mouse ligada, como no Android)
## e audita a árvore atrás de controles que engolem o arraste.

var tree: SceneTree
var checks: int = 0
var fails: int = 0

func _init(t: SceneTree) -> void:
	tree = t
	Input.use_accumulated_input = false

func ok(c: bool, msg: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FALHOU: ", msg)

func win(c: Control) -> Vector2:
	return tree.root.get_final_transform() * c.get_global_rect().get_center()

func win_pt(p: Vector2) -> Vector2:
	return tree.root.get_final_transform() * p

func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)
	await tree.process_frame

func drag(a: Vector2, b: Vector2, steps: int = 10) -> void:
	await touch(a, true)
	var prev := a
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / float(steps))
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = p
		e.relative = p - prev
		e.velocity = (p - prev) * 60.0
		Input.parse_input_event(e)
		await tree.process_frame
		prev = p
	await touch(b, false)

func tap(c: Control) -> void:
	var p := win(c)
	await touch(p, true)
	await touch(p, false)
	await settle(3)

## Espera a câmera terminar um movimento animado (tempo real, não quadros). Sem isso, o teste mede a posição de um
## item na tela e a câmera ainda está andando: em máquinas rápidas (CI) o dedo erra o item e gira a câmera.
func settle_camera(cam: Node, max_ms: int = 4000) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < max_ms:
		var tw: Tween = cam.get("_tw")
		if tw == null or not tw.is_valid() or not tw.is_running():
			break
		await tree.process_frame
	await settle(2)

func settle(n: int = 12) -> void:
	for i in n:
		await tree.process_frame

func find(n: Node, nm: String) -> Node:
	if String(n.name) == nm:
		return n
	for c in n.get_children():
		var r := find(c, nm)
		if r != null:
			return r
	return null

func nodes(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children():
		nodes(c, out)

func scrolls(n: Node) -> Array:
	var all: Array = []
	nodes(n, all)
	var out: Array = []
	for x in all:
		if x is ScrollContainer and (x as Control).is_visible_in_tree():
			out.append(x)
	return out

## Primeiro (ou último) botão que está de fato à vista dentro da lista rolável: o dedo só toca no que aparece.
func visible_button(list: ScrollContainer, prefer_last: bool = false) -> Control:
	var area := list.get_global_rect()
	var found: Control = null
	var all: Array = []
	nodes(list, all)
	for n in all:
		if n is HudButton and (n as Control).is_visible_in_tree():
			if area.encloses((n as Control).get_global_rect()):
				found = n
				if not prefer_last:
					return found
	return found

const _OK_STOP := ["LineEdit", "TextEdit", "Button", "OptionButton", "CheckBox", "CheckButton", "HSlider", "VSlider", "ScrollBar", "VScrollBar", "HScrollBar", "SpinBox"]

## Controles com filtro STOP dentro de uma rolagem visível: cada um engole o toque e trava o arraste ali.
func scroll_blockers(root: Node) -> Array:
	var bad: Array = []
	for sc in scrolls(root):
		var all: Array = []
		nodes(sc, all)
		for n in all:
			if n == sc or not (n is Control):
				continue
			var c := n as Control
			if not c.is_visible_in_tree() or c.mouse_filter != Control.MOUSE_FILTER_STOP:
				continue
			if _OK_STOP.has(c.get_class()):
				continue
			bad.append("%s (%s)" % [str(c.get_path()).get_slice("/", 3) + "/…/" + String(c.name), c.get_class()])
	return bad

## Botões ativos e visíveis com algum lado menor que `min_side` (unidades lógicas): alvos pequenos demais para o dedo.
func small_targets(root: Node, min_side: float) -> Array:
	var bad: Array = []
	var all: Array = []
	nodes(root, all)
	for n in all:
		if n is HudButton and (n as Control).is_visible_in_tree() and not (n as HudButton).disabled:
			var sz := (n as Control).get_global_rect().size
			if minf(sz.x, sz.y) < min_side:
				bad.append("%s %dx%d" % [String(n.name), int(sz.x), int(sz.y)])
	return bad

## Menor lado entre os botões ativos e visíveis (unidades lógicas) e o nome dele.
func smallest_target(root: Node) -> String:
	var best := 99999.0
	var who := ""
	var all: Array = []
	nodes(root, all)
	for n in all:
		if n is HudButton and (n as Control).is_visible_in_tree() and not (n as HudButton).disabled:
			var sz := (n as Control).get_global_rect().size
			var m := minf(sz.x, sz.y)
			if m < best:
				best = m
				who = "%s %dx%d" % [String(n.name), int(sz.x), int(sz.y)]
	return who

func snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(path)
