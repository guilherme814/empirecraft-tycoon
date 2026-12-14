class_name DeviceExploded
extends Node3D
## Visão técnica (explodida) do smartphone: traseira, quadro metálico, bateria, placa-mãe (processador,
## memória, câmeras), tela. As camadas se afastam ao longo de Z e ganham etiquetas. Os números vêm do
## mesmo design/especificações do aparelho (bateria mais grossa, mais lentes, peças escolhidas) — nada aqui
## mexe em preço ou desempenho; é só a representação do que o jogador montou.

const GAP := 0.36
const ACCENT := Color("ff9a2e")

var _layers: Array = []     # {node, z0, k}
var _labels: Array = []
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
	_layers.append({"node": n, "z0": z0, "k": k})
	var lb := Label3D.new()
	lb.text = "◄ " + (title if detail == "" else "%s\n%s" % [title, detail])
	lb.font_size = 32
	lb.pixel_size = 0.0024
	lb.outline_size = 10
	lb.outline_modulate = Color(0.04, 0.05, 0.09, 0.95)
	lb.modulate = Color(1, 1, 1, 0)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	n.add_child(lb)
	_labels.append(lb)
	return n

func build(specs: Dictionary, design: Dictionary) -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_layers.clear()
	_labels.clear()
	var w := 0.74 * dim(design, "w")
	var h := 1.5 * dim(design, "h")
	var f := func(axis: String) -> float: return clampf(float(specs.get(axis, 40)) / 100.0, 0.0, 1.0)
	var rad := 0.11
	var tshell := 0.1
	# 0 traseira
	var back := _layer("Traseira", "vidro fosco", -0.5, 0.0)
	_mesh(back, RoundedSlab.build(w * 0.97, h * 0.97, 0.024, rad, 0.006), _mat(Color(0.2, 0.21, 0.25), 0.1, 0.3))
	_mesh(back, _box(Vector3(w * 0.5, 0.02, 0.006)), _mat(ACCENT.darkened(0.2), 0.0, 0.4, ACCENT, 0.5), Vector3(0, -h * 0.28, -0.014))
	# 1 quadro metálico (aro + travessas)
	var fr := _layer("Quadro metálico", "estrutura e antenas", -0.2, 1.0)
	var bd := 0.045
	var mm := _mat(Color(0.7, 0.72, 0.76), 1.0, 0.3)
	for sx in [-1.0, 1.0]:
		_mesh(fr, _box(Vector3(bd, h * 0.96, tshell)), mm, Vector3(sx * (w * 0.5 - bd * 0.5), 0, 0))
	for sy in [-1.0, 1.0]:
		_mesh(fr, _box(Vector3(w * 0.96, bd, tshell)), mm, Vector3(0, sy * (h * 0.5 - bd * 0.5), 0))
	_mesh(fr, _box(Vector3(w * 0.9, 0.025, tshell * 0.6)), _mat(Color(0.5, 0.52, 0.56), 1.0, 0.4), Vector3(0, h * 0.1, 0))
	# 2 bateria
	var bat_part := Components.chosen(design, "battery")
	var bt := lerpf(0.035, 0.075, f.call("battery"))
	var bat := _layer("Bateria", str(bat_part.get("name", "Li-íon")), 0.0, 2.0)
	_mesh(bat, RoundedSlab.build(w * 0.66, h * 0.4, bt, 0.03, 0.006), _mat(Color(0.12, 0.2, 0.34), 0.3, 0.4), Vector3(0, -h * 0.17, 0))
	_mesh(bat, _box(Vector3(w * 0.3, 0.02, bt * 1.02)), _mat(Color(0.9, 0.7, 0.3), 0.8, 0.3), Vector3(0, -h * 0.17 + h * 0.2 + 0.01, 0))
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
	var lenses := 1 + int(float(f.call("camera")) * 3.99)
	var cam_part := Components.chosen(design, "camera")
	for i in lenses:
		var p := Vector3(-w * 0.24 + float(i % 2) * 0.16, h * 0.34 - float(i / 2) * 0.16, 0.04)
		_mesh(board, _cyl(0.062, 0.06), _mat(Color(0.1, 0.1, 0.12), 0.8, 0.3), p, Vector3(90, 0, 0))
		_mesh(board, _cyl(0.04, 0.064), _mat(Color(0.03, 0.05, 0.12), 0.2, 0.05), p + Vector3(0, 0, 0.002), Vector3(90, 0, 0))
	# 4 tela
	var disp := Components.chosen(design, "display")
	var scr := _layer("Tela", str(disp.get("name", "")), 0.5, 4.0)
	_mesh(scr, RoundedSlab.build(w * 0.97, h * 0.97, 0.022, rad, 0.006), _mat(Color(0.03, 0.035, 0.05), 0.2, 0.08, Color(0.2, 0.3, 0.55), 0.18))
	# textos (as legendas da placa descrevem o que foi escolhido)
	(_labels[3] as Label3D).text = "◄ Placa-mãe\nSoC, memória e %d câmera%s\n%s" % [lenses, "s" if lenses > 1 else "", str(cam_part.get("name", ""))]
	for i in _labels.size():
		var lb: Label3D = _labels[i]
		lb.position = Vector3(w * 0.66, h * (0.4 - 0.2 * float(i)), 0.0)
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
	for lb in _labels:
		(lb as Label3D).modulate.a = clampf((_e - 0.55) * 2.2, 0.0, 1.0)
	if _guides != null:
		_guides.visible = _e > 0.05
		for g in _guides.get_children():
			(g as Node3D).scale.z = maxf(z_span * 2.0, 0.01)
