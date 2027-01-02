class_name Building
extends Node3D
## Sede da empresa (demonstração visual): praça, fachada de vidro, recepção, sala de reunião, showroom,
## escritório aberto e 1º andar. Tudo procedural. Zonas separadas para o corte (Upper = 1º andar + laje + forro; Roof).
## Eixos: fachada em z = 0 voltada para +Z; prédio ocupa x ∈ [-20, 20], z ∈ [0, -26]; térreo y 0..4, laje 4..4.4, 1º andar 4.4..8.

var prof: Dictionary = {}
var upper: Node3D
var roof: Node3D
var interior_lights: Array[OmniLight3D] = []
var interior_light_base: Array[float] = []
var room_lights: Dictionary = {}   # id do ambiente -> {light, base, on}
var _interior_scale := 1.0
var doors: Array[AutoDoor] = []
var anchors: Dictionary = {}
var bench_seats: Array[Dictionary] = []   # {pos, yaw, bench, row, i}
var stats: Dictionary = {}

const W := 20.0         # meia largura
const D := 26.0         # profundidade
const GF := 4.0
const SLAB := 4.4
const TOP := 8.0

func build(profile: Dictionary) -> void:
	prof = profile
	upper = Node3D.new()
	upper.name = "Upper"
	roof = Node3D.new()
	roof.name = "Roof"
	add_child(upper)
	add_child(roof)
	_ground()
	_shell()
	_brand()
	_interior_gf()
	_upper_floor()
	_roof()
	_benches()
	_lights()
	_trees()

# ------------------------------------------------------------------ utilidades

func _mi(parent: Node3D, mb: MeshBuilder, nm: String, shadow: bool = true, range_end: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mb.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if range_end > 0.0:
		mi.visibility_range_end = range_end
	parent.add_child(mi)
	return mi

func _mm(parent: Node3D, mesh: Mesh, xfs: Array, nm: String, shadow: bool = true, vis_begin: float = 0.0, vis_end: float = 0.0) -> MultiMeshInstance3D:
	var center := Vector3.ZERO
	for t in xfs:
		center += (t as Transform3D).origin
	if xfs.size() > 0:
		center /= float(xfs.size())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		var t: Transform3D = xfs[i]
		t.origin -= center
		mm.set_instance_transform(i, t)
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_begin = vis_begin
	mi.visibility_range_end = vis_end
	parent.add_child(mi)
	return mi

static func _xf(pos: Vector3, yaw: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), pos)

func _put(mb: MeshBuilder, spec: String, pos: Vector3, yaw: float = 0.0) -> void:
	mb.append_mesh(Props.get_mesh(spec), _xf(pos, yaw))

func _glass_box(mb: MeshBuilder, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	mb.box("glass", Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0), Vector3(absf(x1 - x0), absf(y1 - y0), maxf(absf(z1 - z0), 0.02)))

# ------------------------------------------------------------------ exterior

func _ground() -> void:
	var g := MeshBuilder.new()
	g.box("grass", Vector3(0, -0.06, -30), Vector3(240, 0.1, 200))
	g.box("paving", Vector3(0, -0.04, 12.5), Vector3(76, 0.08, 25))
	g.box("c:2E3033:0.85", Vector3(0, -0.02, 31), Vector3(240, 0.02, 9))
	g.box("granite", Vector3(0, 0.03, 26.6), Vector3(240, 0.12, 0.35))
	g.box("granite", Vector3(0, 0.03, 35.6), Vector3(240, 0.12, 0.35))
	for i in 12:
		g.box("c:E8E4D8:0.8", Vector3(-55.0 + i * 10.0, 0.0, 31.0), Vector3(3.0, 0.006, 0.16))
	# faixas de granito embutidas na praça
	g.box("granite", Vector3(0, 0.003, 9.0), Vector3(76, 0.006, 0.4))
	g.box("granite", Vector3(0, 0.003, 17.0), Vector3(76, 0.006, 0.4))
	g.box("granite", Vector3(-11, 0.003, 12.5), Vector3(0.45, 0.006, 25))
	# espelho d'água (esquerda)
	var wx0 := -33.0
	var wx1 := -21.0
	var wz0 := 6.0
	var wz1 := 15.0
	g.box("granite", Vector3((wx0 + wx1) / 2.0, 0.2, wz0), Vector3(wx1 - wx0 + 0.6, 0.4, 0.6))
	g.box("granite", Vector3((wx0 + wx1) / 2.0, 0.2, wz1), Vector3(wx1 - wx0 + 0.6, 0.4, 0.6))
	g.box("granite", Vector3(wx0, 0.2, (wz0 + wz1) / 2.0), Vector3(0.6, 0.4, wz1 - wz0))
	g.box("granite", Vector3(wx1, 0.2, (wz0 + wz1) / 2.0), Vector3(0.6, 0.4, wz1 - wz0))
	g.box("granite", Vector3((wx0 + wx1) / 2.0, 0.03, (wz0 + wz1) / 2.0), Vector3(wx1 - wx0, 0.06, wz1 - wz0))
	_mi(self, g, "Ground", false)
	var wm := MeshBuilder.new()
	wm.box("water", Vector3((wx0 + wx1) / 2.0, 0.27, (wz0 + wz1) / 2.0), Vector3(wx1 - wx0 - 0.5, 0.02, wz1 - wz0 - 0.5))
	for j in 5:
		var jx := wx0 + 2.0 + float(j) * 2.0
		wm.cylinder("water_jet", Vector3(jx, 0.7 + 0.15 * float(j % 2), 10.5), 0.018, 0.03, 0.9 + 0.3 * float(j % 2), 6, Transform3D.IDENTITY, false)
		wm.ellipsoid("water_jet", Vector3(jx, 0.28, 10.5), Vector3(0.22, 0.03, 0.22), 3, 8)
	_mi(self, wm, "Water", false)
	# bolardos e canteiros
	var bx: Array = []
	for i in 9:
		bx.append(_xf(Vector3(-16.0 + float(i) * 4.0, 0, 20.0)))
	_mm(self, Props.get_mesh("bollard"), bx, "Bollards", false, 0.0, 70.0)
	var pl := MeshBuilder.new()
	_put(pl, "planter:6.0", Vector3(8.0, 0, 2.6))
	_put(pl, "planter:6.0", Vector3(15.0, 0, 2.6))
	_put(pl, "planter:3.0", Vector3(-17.5, 0, 2.6))
	_put(pl, "planter:5.0", Vector3(0.0, 0, 21.5), 0.0)
	_put(pl, "planter:5.0", Vector3(-6.0, 0, 21.5), 0.0)
	_put(pl, "planter:5.0", Vector3(14.0, 0, 21.5), 0.0)
	_mi(self, pl, "Planters", true, 90.0)

func _trees() -> void:
	var n: int = prof.get("trees", 9)
	var spots: Array = [
		Vector3(-36, 0, 3), Vector3(-30, 0, 20), Vector3(-26, 0, -4), Vector3(26, 0, 12), Vector3(33, 0, 4),
		Vector3(24, 0, 20), Vector3(-5, 0, 23.5), Vector3(40, 0, -6), Vector3(-42, 0, 14), Vector3(6, 0, 23.5),
		Vector3(30, 0, 23), Vector3(-24, 0, 23.5),
	]
	var a: Array = []
	var b: Array = []
	for i in mini(n, spots.size()):
		var t := Transform3D(Basis(Vector3.UP, float(i) * 1.7).scaled(Vector3.ONE * (0.9 + 0.1 * float(i % 3))), spots[i])
		if i % 2 == 0:
			a.append(t)
		else:
			b.append(t)
	if a.size() > 0:
		_mm(self, Props.get_mesh("tree:0"), a, "TreesA", true, 0.0, 140.0)
	if b.size() > 0:
		_mm(self, Props.get_mesh("tree:1"), b, "TreesB", true, 0.0, 140.0)

func _shell() -> void:
	var s := MeshBuilder.new()     # sempre visível
	var gl := MeshBuilder.new()    # vidro do térreo
	# base e paredes
	s.box("concrete", Vector3(0, -0.25, -D / 2.0), Vector3(2 * W + 0.8, 0.5, D + 0.4))
	s.box("concrete", Vector3(0, TOP / 2.0 + 0.2, -D - 0.2), Vector3(2 * W + 0.8, TOP + 0.4, 0.4))
	# colunas de fachada e longarinas
	for k in 17:
		var x := -W + 2.5 * float(k)
		if absf(x + 11.0) < 1.6:
			continue
		s.box("aluminum_dark", Vector3(x, GF / 2.0, 0.03), Vector3(0.11, GF, 0.2))
	for sx in [-12.6, -9.4]:
		s.box("aluminum_dark", Vector3(sx, 1.3, 0.03), Vector3(0.12, 2.6, 0.2))
	s.box("aluminum_dark", Vector3(0, 2.6, 0.03), Vector3(2 * W, 0.09, 0.2))
	for k in 11:
		var zz := -2.6 * float(k) - 0.0
		for sx in [-W, W]:
			s.box("aluminum_dark", Vector3(sx, GF / 2.0, zz), Vector3(0.2, GF, 0.11))
	# vidro térreo
	_glass_box(gl, -W, -12.6, 0.0, GF, 0.0, 0.0)
	_glass_box(gl, -9.4, W, 0.0, GF, 0.0, 0.0)
	_glass_box(gl, -12.6, -9.4, 2.6, GF, 0.0, 0.0)
	for sx in [-W, W]:
		gl.box("glass", Vector3(sx, GF / 2.0, -D / 2.0), Vector3(0.02, GF, D))
	_mi(self, s, "Shell", true)
	_mi(self, gl, "GlassGF", false)
	# praça: marquise (laje projetada), colunas e luminárias
	var m := MeshBuilder.new()
	m.box("c:3B3E43:0.5", Vector3(-9.0, SLAB - 0.2, 2.6), Vector3(24.4, 0.4, 5.4))
	m.box("wood_slat", Vector3(-9.0, GF - 0.015, 2.7), Vector3(24.0, 0.03, 5.2))
	m.box("aluminum_dark", Vector3(-9.0, SLAB - 0.25, 5.3), Vector3(24.6, 0.55, 0.16))
	for cx in [-19.5, -5.5, 1.8]:
		m.cylinder("aluminum_dark", Vector3(cx, GF / 2.0, 4.8), 0.16, 0.16, GF, 12)
	for ix in 8:
		for iz in 2:
			m.cylinder("emit_warm", Vector3(-19.0 + float(ix) * 3.0, GF - 0.04, 1.4 + float(iz) * 2.6), 0.09, 0.09, 0.02, 8)
	_mi(upper, m, "Marquise", true)

func _upper_wall_glass(gl: MeshBuilder, mb: MeshBuilder) -> void:
	_glass_box(gl, -W, W, SLAB, TOP, 0.0, 0.0)
	for sx in [-W, W]:
		gl.box("glass", Vector3(sx, (SLAB + TOP) / 2.0, -D / 2.0), Vector3(0.02, TOP - SLAB, D))
	for k in 17:
		var x := -W + 2.5 * float(k)
		mb.box("aluminum_dark", Vector3(x, (SLAB + TOP) / 2.0, 0.03), Vector3(0.11, TOP - SLAB, 0.2))
	mb.box("aluminum_dark", Vector3(0, 6.2, 0.03), Vector3(2 * W, 0.09, 0.2))
	for k in 17:
		var fx := -W + 2.5 * float(k)
		mb.box("c:D9D7D0:0.55", Vector3(fx, (SLAB + TOP) / 2.0, 0.34), Vector3(0.14, TOP - SLAB - 0.6, 0.56))
	for k in 11:
		var zz := -2.6 * float(k)
		for sx in [-W, W]:
			mb.box("aluminum_dark", Vector3(sx, (SLAB + TOP) / 2.0, zz), Vector3(0.2, TOP - SLAB, 0.11))
	mb.box("aluminum_dark", Vector3(0, SLAB + 0.3, 0.05), Vector3(2 * W + 0.4, 0.6, 0.3))
	for sx in [-W, W]:
		mb.box("aluminum_dark", Vector3(sx, SLAB + 0.3, -D / 2.0), Vector3(0.3, 0.6, D + 0.4))

# ------------------------------------------------------------------ térreo

func _interior_gf() -> void:
	var f := MeshBuilder.new()
	# pisos
	f.box("floor_lobby", Vector3(-10, 0.01, -D / 2.0), Vector3(20, 0.02, D))
	f.box("floor_office", Vector3(10, 0.01, -D / 2.0), Vector3(20, 0.02, D))
	f.box("fabric:3A4350", Vector3(-3.85, 0.025, -7.0), Vector3(6.6, 0.01, 8.4))
	# recepção
	_put(f, "logo_wall", Vector3(-14, 0, -11.0))
	_put(f, "reception_desk", Vector3(-14, 0, -7.2))
	_put(f, "laptop:1", Vector3(-12.6, 1.09, -7.35), 0.0)
	_put(f, "monitor:2", Vector3(-15.6, 0.012, -7.55), PI)
	# lounge
	_put(f, "rug:3A4350", Vector3(-17.7, 0, -3.8), PI / 2.0)
	_put(f, "sofa:3B4A5A", Vector3(-19.3, 0, -3.8), PI / 2.0)
	_put(f, "armchair:A8702E", Vector3(-16.2, 0, -2.5), -PI / 2.0 - 0.3)
	_put(f, "armchair:A8702E", Vector3(-16.2, 0, -5.1), -PI / 2.0 + 0.3)
	_put(f, "coffee_table", Vector3(-17.7, 0, -3.8), PI / 2.0)
	_put(f, "plant:areca", Vector3(-19.0, 0, -1.2))
	_put(f, "plant:monstera", Vector3(-19.2, 0, -6.4))
	_put(f, "plant:snake", Vector3(-9.3, 0, -1.2))
	_put(f, "planter:5.0", Vector3(-8.5, 0, -7.0), PI / 2.0)
	# sala de reunião (vidro)
	var gl := MeshBuilder.new()
	var rx0 := -7.5
	var rx1 := -0.2
	var rz0 := -2.5
	var rz1 := -11.5
	_glass_box(gl, rx0, rx1, 0.0, 3.7, rz0, rz0)
	_glass_box(gl, rx0, rx1, 0.0, 3.7, rz1, rz1)
	_glass_box(gl, rx1, rx1, 0.0, 3.7, rz0, rz1)
	gl.box("glass", Vector3(rx0, 1.85, (rz0 + -6.2) / 2.0), Vector3(0.02, 3.7, absf(-6.2 - rz0)))
	gl.box("glass", Vector3(rx0, 1.85, (-7.4 + rz1) / 2.0), Vector3(0.02, 3.7, absf(rz1 + 7.4)))
	for px in [rx0, -5.0, -2.5, rx1]:
		f.box("aluminum_dark", Vector3(px, 1.85, rz0), Vector3(0.06, 3.7, 0.06))
		f.box("aluminum_dark", Vector3(px, 1.85, rz1), Vector3(0.06, 3.7, 0.06))
	for pz in [rz0, -6.2, -7.4, rz1]:
		f.box("aluminum_dark", Vector3(rx0, 1.85, pz), Vector3(0.06, 3.7, 0.06))
	for pz in [rz0, -5.0, -8.0, rz1]:
		f.box("aluminum_dark", Vector3(rx1, 1.85, pz), Vector3(0.06, 3.7, 0.06))
	f.box("aluminum_dark", Vector3((rx0 + rx1) / 2.0, 3.7, rz0), Vector3(rx1 - rx0, 0.06, 0.06))
	f.box("aluminum_dark", Vector3((rx0 + rx1) / 2.0, 2.2, rz0), Vector3(rx1 - rx0, 0.04, 0.05))
	f.box("aluminum_dark", Vector3((rx0 + rx1) / 2.0, 3.7, rz1), Vector3(rx1 - rx0, 0.06, 0.06))
	f.box("wood_slat", Vector3(-3.85, 2.0, rz1 + 0.12), Vector3(3.4, 3.6, 0.1))
	_put(f, "tv", Vector3(-3.85, 0.45, rz1 + 0.19))
	_put(f, "meeting_table", Vector3(-3.85, 0, -7.0))
	var cxs := [-5.25, -4.2, -3.5, -2.45]
	for i in 4:
		_put(f, "chair", Vector3(cxs[i] - 0.1, 0, -5.85), PI + 0.1 * float(i - 2))
		_put(f, "chair", Vector3(cxs[i] + 0.1, 0, -8.15), 0.1 * float(i - 2))
	_put(f, "laptop:0", Vector3(-4.9, 0.765, -6.35), 0.0)
	_put(f, "laptop:3", Vector3(-2.9, 0.765, -7.65), PI)
	_put(f, "plant:areca", Vector3(-0.8, 0, -10.8))
	_mi(self, gl, "GlassMeeting", false)
	# showroom de produtos (fundos do saguão)
	for i in 3:
		var px := -16.0 + float(i) * 4.0
		f.box("marble", Vector3(px, 0.5, -18.0), Vector3(0.9, 1.0, 0.9))
		f.box("granite", Vector3(px, 1.01, -18.0), Vector3(0.96, 0.03, 0.96))
		var ph := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-18.0)) * Basis(Vector3.UP, deg_to_rad(10.0 * float(i - 1))), Vector3(px, 1.17, -18.0))
		f.box("navy", Vector3.ZERO, Vector3(0.075, 0.16, 0.009), ph)
		f.box("gold", Vector3(0.017, 0.055, -0.0055), Vector3(0.028, 0.03, 0.002), ph)
		f.box("emit_cool", Vector3(0, 0.0, 0.0047), Vector3(0.067, 0.15, 0.001), ph)
	f.box("granite", Vector3(-10.0, 1.4, -25.7), Vector3(13.0, 2.8, 0.2))
	f.quad("screen:1", Vector3(-15.6, 0.5, -25.58), Vector3(-4.4, 0.5, -25.58), Vector3(-4.4, 2.5, -25.58), Vector3(-15.6, 2.5, -25.58), Vector3.BACK, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))
	_put(f, "plant:areca", Vector3(-18.8, 0, -24.5))
	_put(f, "plant:monstera", Vector3(-2.2, 0, -24.8))
	_put(f, "sofa:3B4A5A", Vector3(-10.0, 0, -22.5), PI)
	_put(f, "coffee_table", Vector3(-10.0, 0, -20.6), 0.0)
	_put(f, "rug:3A4350", Vector3(-10.0, 0, -21.5), 0.0)
	# colunas brancas no eixo lobby/escritório
	for cz in [-13.0, -24.0]:
		f.box("c:EDEDEF:0.6", Vector3(0, GF / 2.0, cz), Vector3(0.45, GF, 0.45))
	# colaboração (fundos à direita)
	_put(f, "rug:2F3946", Vector3(14.5, 0, -23.0), 0.0)
	_put(f, "sofa:3B4A5A", Vector3(14.5, 0, -24.8), PI)
	_put(f, "armchair:A8702E", Vector3(12.6, 0, -22.5), -PI / 2.0 + 0.4)
	_put(f, "armchair:A8702E", Vector3(16.4, 0, -22.5), PI / 2.0 - 0.4)
	_put(f, "coffee_table", Vector3(14.5, 0, -22.7), 0.0)
	_put(f, "plant:areca", Vector3(18.8, 0, -24.8))
	_put(f, "plant:snake", Vector3(10.2, 0, -25.0))
	_put(f, "plant:monstera", Vector3(19.0, 0, -1.2))
	_mi(self, f, "InteriorGF", true, 0.0)
	anchors["door"] = Vector3(-11.0, 0, 0.0)
	anchors["reception_front"] = Vector3(-13.0, 0, -5.4)
	anchors["reception_staff"] = Vector3(-14.6, 0, -8.5)
	anchors["meeting_door"] = Vector3(-7.0, 0, -6.8)
	anchors["lounge"] = Vector3(-14.0, 0, -3.2)
	anchors["office_aisle_a"] = Vector3(7.0, 0, -3.0)
	anchors["office_aisle_b"] = Vector3(7.0, 0, -22.0)
	# porta automática
	var door := AutoDoor.new()
	door.name = "PortaPrincipal"
	door.position = Vector3(-11.0, 0, 0.02)
	add_child(door)
	doors.append(door)

# ------------------------------------------------------------------ 1º andar, forro, laje

func _upper_floor() -> void:
	var u := MeshBuilder.new()
	var gl := MeshBuilder.new()
	# laje (piso do 1º andar) e forros
	u.box("concrete", Vector3(0, 4.2, -D / 2.0), Vector3(2 * W + 0.4, 0.4, D + 0.2))
	u.box("floor_office", Vector3(0, SLAB + 0.01, -D / 2.0), Vector3(2 * W, 0.02, D))
	u.box("ceiling", Vector3(0, 3.76, -D / 2.0), Vector3(2 * W, 0.05, D))
	u.box("wood_slat", Vector3(-10.0, 3.725, -6.0), Vector3(19.6, 0.03, 10.6))
	for k in 7:
		u.box("emit_warm", Vector3(-18.0 + float(k) * 2.6, 3.7, -6.0), Vector3(0.05, 0.02, 10.4))
	# LEDs do forro do térreo, cada trecho na cor e no liga/desliga do ambiente (antes eram todos azul-claro)
	for zz in [-3.0, -9.5]:
		u.box("emit_room:escritorio_a", Vector3(5.5, 3.73, zz), Vector3(8.0, 0.02, 0.18))
		u.box("emit_room:escritorio_b", Vector3(14.0, 3.73, zz), Vector3(9.0, 0.02, 0.18))
	for zz in [-16.0, -22.5]:
		u.box("emit_room:escritorio_c", Vector3(5.5, 3.73, zz), Vector3(8.0, 0.02, 0.18))
		u.box("emit_room:escritorio_d", Vector3(14.0, 3.73, zz), Vector3(9.0, 0.02, 0.18))
		u.box("emit_room:showroom", Vector3(-10.0, 3.73, zz), Vector3(17.0, 0.02, 0.18))
	u.box("ceiling", Vector3(0, TOP - 0.05, -D / 2.0), Vector3(2 * W, 0.05, D))
	for zz in [-4.0, -11.0, -18.0, -24.0]:
		u.box("emit_room:andar_a", Vector3(-7.5, TOP - 0.09, zz), Vector3(15.0, 0.02, 0.2))
		u.box("emit_room:andar_b", Vector3(7.5, TOP - 0.09, zz), Vector3(15.0, 0.02, 0.2))
	_upper_wall_glass(gl, u)
	# mobiliário do 1º andar
	_put(u, "plant:areca", Vector3(-18.5, SLAB, -2.0))
	_put(u, "plant:monstera", Vector3(18.5, SLAB, -2.0))
	_put(u, "sofa:3B4A5A", Vector3(-12.0, SLAB, -23.5), PI)
	_put(u, "coffee_table", Vector3(-12.0, SLAB, -21.5))
	_put(u, "meeting_table", Vector3(-10.0, SLAB, -10.0))
	for i in 4:
		_put(u, "chair", Vector3(-11.5 + float(i) * 0.95, SLAB, -8.85), PI)
		_put(u, "chair", Vector3(-11.5 + float(i) * 0.95, SLAB, -11.15), 0.0)
	_mi(upper, u, "Upper_Static", true)
	_mi(upper, gl, "GlassUpper", false)
	# bancadas do 1º andar
	var full3 := _bench_mesh(3, 0, true)
	var xs: Array = []
	for z in [-8.0, -16.5]:
		for x in [3.6, 11.0]:
			xs.append(_xf(Vector3(x, SLAB + 0.02, z)))
	_mm(upper, full3, xs, "Bench_FF", true, 0.0, 70.0)

func _roof() -> void:
	var r := MeshBuilder.new()
	r.box("concrete", Vector3(0, TOP + 0.2, -D / 2.0), Vector3(2 * W + 0.8, 0.4, D + 0.4))
	r.box("aluminum_dark", Vector3(0, TOP + 0.75, 0.05), Vector3(2 * W + 0.8, 0.7, 0.25))
	r.box("aluminum_dark", Vector3(0, TOP + 0.75, -D - 0.1), Vector3(2 * W + 0.8, 0.7, 0.25))
	for sx in [-W, W]:
		r.box("aluminum_dark", Vector3(sx, TOP + 0.75, -D / 2.0), Vector3(0.25, 0.7, D + 0.1))
	for i in 3:
		var bx := -12.0 + float(i) * 6.0
		r.box("aluminum_light", Vector3(bx, TOP + 1.1, -6.0), Vector3(3.0, 1.2, 2.2))
		r.cylinder("c:2B2D31:0.6", Vector3(bx - 0.6, TOP + 1.75, -6.0), 0.55, 0.55, 0.12, 14)
		r.cylinder("c:2B2D31:0.6", Vector3(bx + 0.6, TOP + 1.75, -6.0), 0.55, 0.55, 0.12, 14)
	for row in 3:
		for col in 6:
			var pxf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-18.0)), Vector3(4.0 + float(col) * 2.4, TOP + 0.75, -12.0 - float(row) * 3.0))
			r.box("navy", Vector3.ZERO, Vector3(2.2, 0.05, 1.4), pxf)
			r.box("aluminum_light", Vector3(0, 0.03, 0), Vector3(2.24, 0.012, 0.03), pxf)
	_mi(roof, r, "Roof_Static", true)

# ------------------------------------------------------------------ bancadas (instanciadas)

func _bench_mesh(n: int, variant: int, detail: bool) -> ArrayMesh:
	var mb := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + n * 7 + variant
	for r in 2:
		for i in n:
			var dx := (float(i) - float(n - 1) / 2.0) * 1.62
			var zc := -0.41 if r == 0 else 0.41
			var dyaw := PI if r == 0 else 0.0
			var zrot := Basis(Vector3.UP, dyaw)
			mb.append_mesh(Props.get_mesh("desk"), _xf(Vector3(dx, 0, zc), dyaw))
			var sv := (i + r * 2 + variant) % 4
			mb.append_mesh(Props.get_mesh("monitor:%d" % sv), _xf(Vector3(dx, 0, zc) + zrot * Vector3(0, 0, -0.12), dyaw))
			if detail:
				mb.append_mesh(Props.get_mesh("desk_detail:%d" % ((i + r + variant) % 2)), _xf(Vector3(dx, 0, zc), dyaw))
			var cz := -1.22 if r == 0 else 1.22
			var cyaw := (0.0 if r == 0 else PI) + rng.randf_range(-0.35, 0.35)
			mb.append_mesh(Props.get_mesh("chair"), _xf(Vector3(dx, 0, cz), cyaw))
	return mb.build()

func _benches() -> void:
	var rows := [-5.0, -12.0, -19.0]
	var groups := {"A": [], "B": [], "C": []}
	var idx := 0
	for col in [[3.6, 3], [11.0, 3], [17.0, 2]]:
		for z in rows:
			var key := "C" if col[1] == 2 else ("A" if idx % 2 == 0 else "B")
			groups[key].append(_xf(Vector3(col[0], 0.02, z)))
			var n: int = col[1]
			for r in 2:
				for i in n:
					var dx := (float(i) - float(n - 1) / 2.0) * 1.62
					bench_seats.append({
						"pos": Vector3(col[0] + dx, 0.02, z + (-1.22 if r == 0 else 1.22)),
						"yaw": 0.0 if r == 0 else PI, "bench": idx, "row": r, "i": i,
					})
			idx += 1
	var rng := float(prof.get("detail_range", 28.0))
	var defs := [["A", 3, 0], ["B", 3, 1], ["C", 2, 0]]
	for d in defs:
		var key: String = d[0]
		if groups[key].is_empty():
			continue
		var xs: Array = groups[key]
		_mm(self, _bench_mesh(d[1], d[2], true), xs, "Bench_%s_full" % key, true, 0.0, rng)
		_mm(self, _bench_mesh(d[1], d[2], false), xs, "Bench_%s_lite" % key, true, rng, 0.0)
	stats["benches"] = idx

# ------------------------------------------------------------------ luzes

func _lights() -> void:
	var rooms := LightingProfile.rooms()
	var n: int = mini(int(prof.get("interior_lights", 7)), rooms.size())
	for i in n:
		var d: Dictionary = rooms[i]
		var l := OmniLight3D.new()
		l.position = d.pos
		l.light_color = LightingProfile.kelvin_color(float(d.kelvin))   # 3500 a 4500 K: branco quente de escritório
		l.light_energy = float(d.energy)
		l.omni_range = float(d.range)
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		l.name = "Luz_%s" % d.id
		var holder: Node3D = upper if bool(d.upper) else self
		holder.add_child(l)
		interior_lights.append(l)
		interior_light_base.append(float(d.energy))
		room_lights[String(d.id)] = {"light": l, "base": float(d.energy), "on": true}
	var sp := SpotLight3D.new()
	sp.position = Vector3(-14.0, 3.5, -4.5)
	sp.light_color = LightingProfile.kelvin_color(3300.0)
	sp.light_energy = 3.0
	sp.spot_range = 8.0
	sp.spot_angle = 38.0
	sp.transform = Transform3D(Basis.looking_at(Vector3(-14.0, 2.2, -11.0) - sp.position, Vector3.UP), sp.position)
	add_child(sp)

## Escala de todas as luzes internas (sobe à noite). Cada ambiente continua com o seu liga/desliga.
func set_interior_energy(scale: float) -> void:
	_interior_scale = scale
	_refresh_room_lights()

## Liga ou desliga a luz de UM ambiente, sem mexer nos outros. Devolve false se o ambiente não tem luz neste perfil gráfico.
func set_room_light(id: String, on: bool) -> bool:
	if not room_lights.has(id):
		return false
	room_lights[id].on = on
	Mats.set_room_emit(id, on)
	_refresh_room_lights()
	return true

func room_light_on(id: String) -> bool:
	return room_lights.has(id) and bool(room_lights[id].on)

func _refresh_room_lights() -> void:
	for id in room_lights:
		var r: Dictionary = room_lights[id]
		var l: OmniLight3D = r.light
		l.light_energy = float(r.base) * _interior_scale if bool(r.on) else 0.0
		l.visible = bool(r.on)


# ------------------------------------------------------------------ identidade da marca (fachada)

## Cubo isométrico do logotipo (três losangos dourados) no plano z = `z`, centrado em `c`, raio `r`, voltado para +Z.
func _cube_logo(mb: MeshBuilder, c: Vector3, r: float, z: float) -> void:
	var hexv: Array[Vector3] = []
	for k in 6:
		var a := deg_to_rad(90.0 - 60.0 * float(k))
		hexv.append(Vector3(c.x + cos(a) * r, c.y + sin(a) * r, z))
	var ctr := Vector3(c.x, c.y, z)
	# índices do hexágono: 0 topo, 1 sup. direito, 2 inf. direito, 3 base, 4 inf. esquerdo, 5 sup. esquerdo
	var rhombi: Array = [
		[ctr, hexv[5], hexv[0], hexv[1], "gold_light"],
		[ctr, hexv[3], hexv[4], hexv[5], "gold"],
		[ctr, hexv[1], hexv[2], hexv[3], "gold_dark"],
	]
	for q in rhombi:
		var cen: Vector3 = (q[0] + q[1] + q[2] + q[3]) / 4.0
		var pts: Array[Vector3] = []
		for i in 4:
			pts.append(cen + ((q[i] as Vector3) - cen) * 0.93)
		# sentido horário visto de +Z (frente das faces no Godot)
		mb.quad(String(q[4]), pts[0], pts[1], pts[2], pts[3], Vector3.BACK, Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))

func _brand() -> void:
	var b := MeshBuilder.new()
	# volume escuro da marca (à direita da entrada), com o cubo dourado e um friso luminoso
	b.box("charcoal", Vector3(14.5, (TOP + 0.6) / 2.0, 0.55), Vector3(8.0, TOP + 0.6, 1.1))
	b.box("charcoal", Vector3(14.5, TOP + 0.62, 0.62), Vector3(8.3, 0.12, 1.3))
	b.box("emit_warm", Vector3(14.5, 0.06, 1.12), Vector3(8.0, 0.05, 0.04))
	_cube_logo(b, Vector3(14.5, 5.2, 0.0), 1.9, 1.13)
	_mi(self, b, "Marca", true)
	# monólito de entrada "EmpireCraft Studios"
	var m := MeshBuilder.new()
	var mp := Vector3(5.5, 0.0, 12.5)
	m.box("granite", mp + Vector3(0, 0.12, 0), Vector3(6.4, 0.24, 1.0))
	m.box("charcoal", mp + Vector3(0, 1.1, 0), Vector3(6.0, 1.7, 0.55))
	m.box("emit_warm", mp + Vector3(0, 0.27, 0.0), Vector3(6.1, 0.04, 0.6))
	_cube_logo(m, mp + Vector3(-2.15, 1.1, 0.0), 0.55, mp.z + 0.285)
	_mi(self, m, "Monolito", true)
	var t1 := Label3D.new()
	t1.text = "EmpireCraft"
	t1.font_size = 96
	t1.pixel_size = 0.0049
	t1.modulate = Color(0.96, 0.96, 0.94)
	t1.shaded = false
	t1.outline_size = 0
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.position = mp + Vector3(0.7, 1.34, 0.29)
	t1.name = "MonolitoNome"
	add_child(t1)
	var t2 := Label3D.new()
	t2.text = "S T U D I O S"
	t2.font_size = 56
	t2.pixel_size = 0.0046
	t2.modulate = Color(0.78, 0.66, 0.38)
	t2.shaded = false
	t2.outline_size = 0
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.position = mp + Vector3(0.7, 0.82, 0.29)
	t2.name = "MonolitoSub"
	add_child(t2)
