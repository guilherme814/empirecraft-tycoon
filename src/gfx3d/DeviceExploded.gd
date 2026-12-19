class_name DeviceExploded
extends Node3D
## Visão técnica (explodida) do smartphone: traseira, quadro metálico, bateria, placa-mãe (processador,
## memória, câmeras), tela. As camadas se afastam ao longo de Z e ganham etiquetas. Os números vêm do
## mesmo design/especificações do aparelho (bateria mais grossa, mais lentes, peças escolhidas) — nada aqui
## mexe em preço ou desempenho; é só a representação do que o jogador montou.

const GAP := 0.36
const ACCENT := Color("ff9a2e")

var _layers: Array = []     # {node, z0, k}
var _callouts: Array = []
var _guides: Node3D
var _e: float = 0.0

static func dim(design: Dictionary, key: String) -> float:
	return 0.8 + 0.05 * (float(design.get(key, 5)) - 1.0)

func _mat(col: Color, metal: float = 0.0, rough: float = 0.5, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = energy
	return m

func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _cyl(r: float, h: float, seg: int = 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = seg
	return c

func _layer(title: String, detail: String, z0: float, k: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	_layers.append({"node": n, "z0": z0, "k": k, "title": title, "detail": detail})
	return n

## Ponto de ancoragem de uma legenda: acompanha a peça (filho da camada) e vira posição 2D na tela.
func _callout(parent: Node3D, pos: Vector3, text: String, sub: String = "") -> void:
	var a := Node3D.new()
	a.position = pos
	parent.add_child(a)
	_callouts.append({"text": text, "sub": sub, "anchor": a})

func callout_alpha() -> float:
	return clampf((_e - 0.55) * 2.2, 0.0, 1.0)

## Legendas visíveis: [{text, sub, p}] com p em pixels do viewport da câmera dada.
func callout_points(cam: Camera3D) -> Array:
	var out: Array = []
	for c in _callouts:
		var wp: Vector3 = (c.anchor as Node3D).global_position
		if cam.is_position_behind(wp):
			continue
		out.append({"text": c.text, "sub": c.sub, "p": cam.unproject_position(wp)})
	return out

func _screw(parent: Node3D, pos: Vector3) -> void:
	_mesh(parent, _cyl(0.011, 0.012, 8), _mat(Color(0.16, 0.17, 0.2), 1.0, 0.35), pos, Vector3(90, 0, 0))

func build(specs: Dictionary, design: Dictionary) -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_layers.clear()
	_callouts.clear()
	var w := 0.74 * dim(design, "w")
	var h := 1.5 * dim(design, "h")
	var f := func(axis: String) -> float: return clampf(float(specs.get(axis, 40)) / 100.0, 0.0, 1.0)
	var rad := 0.11
	var tshell := 0.1
	# 0 traseira
	var back := _layer("Traseira", "vidro fosco", -0.5, 0.0)
	_mesh(back, RoundedSlab.build(w * 0.97, h * 0.97, 0.024, rad, 0.006), _mat(Color(0.2, 0.21, 0.25), 0.1, 0.3))
	_mesh(back, _box(Vector3(w * 0.5, 0.02, 0.006)), _mat(ACCENT.darkened(0.2), 0.0, 0.4, ACCENT, 0.5), Vector3(0, -h * 0.28, -0.014))
	_callout(back, Vector3(-w * 0.36, h * 0.4, -0.012), "Traseira", "vidro fosco")
	# 1 quadro metálico (aro + travessas)
	var fr := _layer("Quadro metálico", "estrutura e antenas", -0.2, 1.0)
	var bd := 0.045
	var mm := _mat(Color(0.7, 0.72, 0.76), 1.0, 0.3)
	for sx in [-1.0, 1.0]:
		_mesh(fr, _box(Vector3(bd, h * 0.96, tshell)), mm, Vector3(sx * (w * 0.5 - bd * 0.5), 0, 0))
	for sy in [-1.0, 1.0]:
		_mesh(fr, _box(Vector3(w * 0.96, bd, tshell)), mm, Vector3(0, sy * (h * 0.5 - bd * 0.5), 0))
	_mesh(fr, _box(Vector3(w * 0.9, 0.025, tshell * 0.6)), _mat(Color(0.5, 0.52, 0.56), 1.0, 0.4), Vector3(0, h * 0.1, 0))
	# antenas: frestas de plástico no aro (duas em cada lado) e botões laterais
	var plastic := _mat(Color(0.06, 0.06, 0.08), 0.0, 0.7)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			_mesh(fr, _box(Vector3(bd * 1.08, 0.028, tshell * 1.02)), plastic, Vector3(sx * (w * 0.5 - bd * 0.5), sy * h * 0.36, 0))
	for k in 2:
		_mesh(fr, _box(Vector3(0.02, 0.11, 0.05)), mm, Vector3(w * 0.5 + 0.008, h * (0.2 - 0.17 * float(k)), 0))
	# 8 parafusos
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 0.0, 1.0]:
			_screw(fr, Vector3(sx * (w * 0.5 - bd * 0.5), sy * h * 0.42 * (1.0 if sy != 0.0 else 0.0), tshell * 0.5 + 0.004))
	_screw(fr, Vector3(-0.07, h * 0.5 - bd * 0.5, tshell * 0.5 + 0.004))
	_screw(fr, Vector3(0.07, -h * 0.5 + bd * 0.5, tshell * 0.5 + 0.004))
	_callout(fr, Vector3(w * 0.5, -h * 0.1, 0), "Quadro metálico", "estrutura · 8 parafusos")
	_callout(fr, Vector3(-w * 0.5, h * 0.36, 0), "Antenas", "5G · Wi-Fi · GPS")
	# 2 bateria
	var bat_part := Components.chosen(design, "battery")
	var bt := lerpf(0.035, 0.075, f.call("battery"))
	var bat := _layer("Bateria", str(bat_part.get("name", "Li-íon")), 0.0, 2.0)
	_mesh(bat, RoundedSlab.build(w * 0.66, h * 0.4, bt, 0.03, 0.006), _mat(Color(0.12, 0.2, 0.34), 0.3, 0.4), Vector3(0, -h * 0.17, 0))
	_mesh(bat, _box(Vector3(w * 0.3, 0.02, bt * 1.02)), _mat(Color(0.9, 0.7, 0.3), 0.8, 0.3), Vector3(0, -h * 0.17 + h * 0.2 + 0.01, 0))
	_callout(bat, Vector3(-w * 0.3, -h * 0.3, bt * 0.5), "Bateria", str(bat_part.get("name", "Li-íon")))
	# bobina de carga sem fio (anéis de cobre sobre a bateria)
	var copper := _mat(Color(0.72, 0.42, 0.22), 1.0, 0.3)
	for r in 3:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.07 + 0.026 * float(r)
		tm.outer_radius = tm.inner_radius + 0.008
		tm.rings = 24
		tm.ring_segments = 6
		_mesh(bat, tm, copper, Vector3(0, -h * 0.17, bt * 0.5 + 0.004), Vector3(90, 0, 0))
	_callout(bat, Vector3(w * 0.12, -h * 0.17, bt * 0.5 + 0.01), "Carga sem fio", "bobina de cobre")
	# 3 placa-mãe
	var board := _layer("Placa-mãe", "", 0.15, 3.0)
	var pcb := _mat(Color(0.06, 0.2, 0.17), 0.3, 0.5)
	_mesh(board, RoundedSlab.build(w * 0.86, h * 0.9, 0.014, 0.05, 0.003), pcb)
	_mesh(board, _box(Vector3(w * 0.28, w * 0.28, 0.026)), _mat(Color(0.75, 0.77, 0.82), 1.0, 0.25), Vector3(w * 0.12, h * 0.18, 0.02))
	_mesh(board, _box(Vector3(w * 0.14, w * 0.14, 0.03)), _mat(Color(0.2, 0.23, 0.3), 0.4, 0.3, ACCENT, 0.9), Vector3(w * 0.12, h * 0.18, 0.025))
	for i in 2:
		_mesh(board, _box(Vector3(w * 0.22, 0.09, 0.02)), _mat(Color(0.12, 0.13, 0.17), 0.5, 0.4), Vector3(w * 0.12, h * (0.0 - 0.07 * float(i)), 0.017))
	_mesh(board, _box(Vector3(w * 0.14, 0.06, 0.016)), _mat(Color(0.85, 0.75, 0.4), 1.0, 0.3), Vector3(-w * 0.28, -h * 0.05, 0.016))   # bandeja de SIM
	for i in 5:   # trilhas
		_mesh(board, _box(Vector3(w * 0.5, 0.006, 0.004)), _mat(Color(0.85, 0.7, 0.3), 1.0, 0.3), Vector3(-w * 0.1, -h * 0.28 - 0.03 * float(i), 0.009))
	# conectores flex (dourados), parafusos, USB-C, alto-falante e motor tátil
	var gold := _mat(Color(0.85, 0.7, 0.3), 1.0, 0.3)
	for i in 3:
		_mesh(board, _box(Vector3(0.07, 0.03, 0.014)), gold, Vector3(-w * 0.2 + w * 0.2 * float(i), h * 0.14, 0.017))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			_screw(board, Vector3(sx * w * 0.4, sy * h * 0.42, 0.012))
	_mesh(board, _box(Vector3(w * 0.15, 0.05, 0.032)), _mat(Color(0.78, 0.8, 0.85), 1.0, 0.25), Vector3(0, -h * 0.44, 0.022))
	_mesh(board, _box(Vector3(w * 0.1, 0.016, 0.034)), _mat(Color(0.03, 0.03, 0.04), 0.0, 0.8), Vector3(0, -h * 0.44, 0.024))
	_callout(board, Vector3(0, -h * 0.44, 0.04), "Conector USB-C", "carga e dados")
	_mesh(board, _box(Vector3(w * 0.22, 0.07, 0.028)), _mat(Color(0.14, 0.15, 0.19), 0.5, 0.4), Vector3(w * 0.26, -h * 0.4, 0.02))
	for i in 4:
		_mesh(board, _box(Vector3(0.006, 0.045, 0.03)), _mat(Color(0.02, 0.02, 0.03), 0.0, 0.9), Vector3(w * 0.2 + 0.03 * float(i), -h * 0.4, 0.022))
	_callout(board, Vector3(w * 0.3, -h * 0.4, 0.04), "Alto-falante", "áudio estéreo")
	_mesh(board, _cyl(0.034, 0.1, 14), _mat(Color(0.35, 0.37, 0.42), 1.0, 0.3), Vector3(-w * 0.27, -h * 0.34, 0.024), Vector3(0, 0, 90))
	_callout(board, Vector3(-w * 0.27, -h * 0.34, 0.045), "Motor tátil", "vibração")
	_callout(board, Vector3(w * 0.12, h * 0.18, 0.04), "Processador", "SoC · memória")
	var lenses := 1 + int(float(f.call("camera")) * 3.99)
	var cam_part := Components.chosen(design, "camera")
	for i in lenses:
		var p := Vector3(-w * 0.24 + float(i % 2) * 0.16, h * 0.34 - float(i / 2) * 0.16, 0.04)
		_mesh(board, _cyl(0.062, 0.06), _mat(Color(0.1, 0.1, 0.12), 0.8, 0.3), p, Vector3(90, 0, 0))
		_mesh(board, _cyl(0.04, 0.064), _mat(Color(0.03, 0.05, 0.12), 0.2, 0.05), p + Vector3(0, 0, 0.002), Vector3(90, 0, 0))
		if i == 0:
			_callout(board, p + Vector3(0, 0, 0.05), "%d câmera%s" % [lenses, "s" if lenses > 1 else ""], str(cam_part.get("name", "")))
	# 4 tela
	var disp := Components.chosen(design, "display")
	var scr := _layer("Tela", str(disp.get("name", "")), 0.5, 4.0)
	_mesh(scr, RoundedSlab.build(w * 0.97, h * 0.97, 0.022, rad, 0.006), _mat(Color(0.03, 0.035, 0.05), 0.2, 0.08, Color(0.2, 0.3, 0.55), 0.18))
	_mesh(scr, _cyl(0.014, 0.01, 10), _mat(Color(0.0, 0.0, 0.0), 0.0, 0.1), Vector3(0, h * 0.455, 0.013), Vector3(90, 0, 0))
	_mesh(scr, _box(Vector3(w * 0.22, 0.1, 0.004)), _mat(Color(0.85, 0.7, 0.3), 1.0, 0.3), Vector3(0, -h * 0.5, -0.004))
	_callout(scr, Vector3(w * 0.36, h * 0.42, 0.012), "Tela", str(disp.get("name", "")))
	# guias: linhas finas nos cantos que ligam as camadas quando abertas
	_guides = Node3D.new()
	add_child(_guides)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var g := _mesh(_guides, _box(Vector3(0.006, 0.006, 1.0)), _mat(Color(0.7, 0.8, 1.0, 0.5), 0.0, 0.5, Color(0.5, 0.65, 1.0), 0.8), Vector3(sx * w * 0.46, sy * h * 0.46, 0))
			g.name = "guide"
	set_explode(_e)

func set_explode(t: float) -> void:
	_e = clampf(t, 0.0, 1.0)
	var z_span := 0.0
	for L in _layers:
		var n: Node3D = L.node
		n.position.z = float(L.z0) * 0.06 + (float(L.k) - 2.0) * GAP * _e
		z_span = maxf(z_span, absf(n.position.z))
	if _guides != null:
		_guides.visible = _e > 0.05
		for g in _guides.get_children():
			(g as Node3D).scale.z = maxf(z_span * 2.0, 0.01)
