class_name Props
extends RefCounted
## Mobiliário, plantas e adereços procedurais (obra própria). Origem local no chão, frente voltada para +Z.
## Nomes aceitam variante após ":" (ex.: "sofa:3B4A5A"). Malhas são cacheadas e podem ir para MultiMesh.

static var _cache: Dictionary = {}

static func clear() -> void:
	_cache.clear()

static func get_mesh(spec: String) -> ArrayMesh:
	if _cache.has(spec):
		return _cache[spec]
	var p := spec.split(":")
	var b := MeshBuilder.new()
	var arg: String = p[1] if p.size() > 1 else ""
	match p[0]:
		"desk": _desk(b)
		"chair": _chair(b)
		"monitor": _monitor(b, int(arg))
		"desk_detail": _desk_detail(b, int(arg))
		"laptop": _laptop(b, int(arg))
		"sofa": _sofa(b, arg if arg != "" else "3B4A5A", 2.0)
		"armchair": _sofa(b, arg if arg != "" else "4A5A3A", 0.95)
		"coffee_table": _coffee_table(b)
		"reception_desk": _reception_desk(b)
		"logo_wall": _logo_wall(b)
		"meeting_table": _meeting_table(b)
		"plant": _plant(b, arg if arg != "" else "monstera")
		"tree": _tree(b, int(arg))
		"planter": _planter(b, float(arg) if arg != "" else 4.0)
		"bollard": _bollard(b)
		"tv": _tv(b)
		"rug": _rug(b, arg if arg != "" else "3A4350")
		_:
			push_error("Props: desconhecido " + spec)
	var mesh := b.build()
	_cache[spec] = mesh
	return mesh

# ----------------------------------------------------------------- escritório

static func _desk(b: MeshBuilder) -> void:
	b.box("wood_warm", Vector3(0, 0.725, 0), Vector3(1.6, 0.035, 0.8))
	for sx in [-1, 1]:
		b.box("c:E9EAEC:0.45", Vector3(sx * 0.77, 0.36, 0.0), Vector3(0.03, 0.70, 0.72))
	b.box("c:E9EAEC:0.45", Vector3(0, 0.5, -0.34), Vector3(1.5, 0.36, 0.02))
	b.box("c:E9EAEC:0.45", Vector3(-0.50, 0.30, 0.0), Vector3(0.42, 0.56, 0.54))
	b.box("steel", Vector3(-0.50, 0.50, 0.275), Vector3(0.30, 0.012, 0.01))
	b.box("aluminum_dark", Vector3(0.0, 0.70, 0.0), Vector3(1.5, 0.02, 0.02))

static func _chair(b: MeshBuilder) -> void:
	for i in 5:
		var a := TAU * float(i) / 5.0
		var e := Vector3(cos(a) * 0.29, 0.07, sin(a) * 0.29)
		b.limb("aluminum_dark", Vector3(0, 0.11, 0), e, 0.022, 0.015, 6)
		b.cylinder("plastic_black", e + Vector3(0, -0.015, 0), 0.026, 0.026, 0.05, 8)
	b.cylinder("steel", Vector3(0, 0.28, 0), 0.026, 0.026, 0.3, 8)
	b.cylinder("plastic_black", Vector3(0, 0.44, 0), 0.07, 0.05, 0.05, 10)
	b.ellipsoid("fabric:434A57", Vector3(0, 0.49, 0.0), Vector3(0.27, 0.055, 0.26), 5, 12)
	var back := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10.0)), Vector3(0, 0.83, -0.24))
	b.ellipsoid("fabric:434A57", Vector3.ZERO, Vector3(0.24, 0.30, 0.04), 6, 12, back)
	b.box("plastic_black", Vector3(0, 0.62, -0.22), Vector3(0.05, 0.16, 0.04), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10.0)), Vector3.ZERO))
	b.ellipsoid("fabric:434A57", Vector3(0, 1.17, -0.30), Vector3(0.11, 0.07, 0.04), 4, 8)
	for sx in [-1, 1]:
		b.box("plastic_black", Vector3(sx * 0.28, 0.58, -0.02), Vector3(0.025, 0.2, 0.025))
		b.box("plastic_black", Vector3(sx * 0.28, 0.69, 0.02), Vector3(0.06, 0.025, 0.26))

static func _monitor(b: MeshBuilder, v: int) -> void:
	b.box("plastic_black", Vector3(0, 1.03, 0), Vector3(0.64, 0.38, 0.025))
	var sz := Vector3(0.6, 0.34, 0.0)
	var z := 0.0135
	b.quad("screen:%d" % v, Vector3(-sz.x / 2, 1.03 - sz.y / 2, z), Vector3(sz.x / 2, 1.03 - sz.y / 2, z), Vector3(sz.x / 2, 1.03 + sz.y / 2, z), Vector3(-sz.x / 2, 1.03 + sz.y / 2, z), Vector3.BACK, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))
	b.box("aluminum_light", Vector3(0, 0.89, -0.035), Vector3(0.05, 0.22, 0.02))
	b.cylinder("aluminum_light", Vector3(0, 0.748, 0.0), 0.13, 0.13, 0.012, 14)

static func _desk_detail(b: MeshBuilder, v: int) -> void:
	b.box("plastic_white", Vector3(0, 0.748, 0.24), Vector3(0.42, 0.014, 0.14))
	b.box("c:C9CBD0:0.5", Vector3(0, 0.756, 0.24), Vector3(0.38, 0.004, 0.10))
	b.ellipsoid("plastic_white", Vector3(0.34, 0.752, 0.24), Vector3(0.035, 0.016, 0.055), 4, 8)
	b.cylinder("ceramic_white", Vector3(-0.58, 0.785, 0.2), 0.04, 0.035, 0.08, 12)
	b.cylinder("c:3A2318:0.3", Vector3(-0.58, 0.822, 0.2), 0.034, 0.034, 0.002, 12)
	b.box("c:F2F2EF:0.7", Vector3(0.55, 0.745, 0.12), Vector3(0.2, 0.004, 0.28), Transform3D(Basis(Vector3.UP, deg_to_rad(12.0 + v * 9.0)), Vector3.ZERO))
	if v % 2 == 0:
		b.cylinder("ceramic_white", Vector3(0.7, 0.775, -0.25), 0.045, 0.04, 0.06, 10)
		for i in 5:
			_leaf(b, "foliage", Vector3(0.7, 0.8, -0.25), TAU * float(i) / 5.0, 0.9, 0.11, 0.035, 0.3)

static func _laptop(b: MeshBuilder, v: int) -> void:
	b.box("aluminum_light", Vector3(0, 0.008, 0), Vector3(0.33, 0.016, 0.23))
	b.box("c:15171A:0.5", Vector3(0, 0.017, -0.02), Vector3(0.29, 0.002, 0.12))
	var xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12.0)), Vector3(0, 0.0, -0.115))
	b.box("aluminum_light", Vector3(0, 0.11, 0), Vector3(0.33, 0.22, 0.008), xf)
	var q := Vector3(0.30, 0.19, 0)
	var z := 0.0048
	b.quad("screen:%d" % v, xf * Vector3(-q.x / 2, 0.11 - q.y / 2, z), xf * Vector3(q.x / 2, 0.11 - q.y / 2, z), xf * Vector3(q.x / 2, 0.11 + q.y / 2, z), xf * Vector3(-q.x / 2, 0.11 + q.y / 2, z), xf.basis * Vector3.BACK, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))

static func _tv(b: MeshBuilder) -> void:
	b.box("plastic_black", Vector3(0, 1.4, 0), Vector3(1.8, 1.04, 0.05))
	var z := 0.026
	b.quad("screen:1", Vector3(-0.86, 0.91, z), Vector3(0.86, 0.91, z), Vector3(0.86, 1.89, z), Vector3(-0.86, 1.89, z), Vector3.BACK, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))

static func _sofa(b: MeshBuilder, col: String, w: float) -> void:
	var f := "fabric:" + col
	b.box(f, Vector3(0, 0.27, -0.02), Vector3(w, 0.30, 0.88))
	var n := 2 if w > 1.4 else 1
	var cw := (w - 0.36) / float(n)
	for i in n:
		var cx := -((w - 0.36) / 2.0) + cw * (float(i) + 0.5)
		b.ellipsoid(f, Vector3(cx, 0.47, 0.06), Vector3(cw * 0.5, 0.085, 0.38), 5, 12)
		var xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12.0)), Vector3(cx, 0.66, -0.33))
		b.ellipsoid(f, Vector3.ZERO, Vector3(cw * 0.5, 0.25, 0.10), 6, 12, xf)
	for sx in [-1, 1]:
		b.box(f, Vector3(sx * (w / 2 - 0.09), 0.46, -0.02), Vector3(0.18, 0.36, 0.88))
		b.ellipsoid(f, Vector3(sx * (w / 2 - 0.09), 0.64, -0.02), Vector3(0.1, 0.07, 0.42), 4, 8)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.cylinder("gold", Vector3(sx * (w / 2 - 0.1), 0.055, sz * 0.36), 0.022, 0.016, 0.11, 8)
	if w > 1.4:
		b.ellipsoid("fabric:C9A24B", Vector3(-0.7, 0.62, 0.0), Vector3(0.19, 0.19, 0.06), 5, 10, Transform3D(Basis(Vector3.UP, deg_to_rad(25.0)), Vector3.ZERO))

static func _coffee_table(b: MeshBuilder) -> void:
	b.box("glass_dark", Vector3(0, 0.40, 0), Vector3(1.1, 0.022, 0.6))
	b.box("aluminum_dark", Vector3(0, 0.38, 0), Vector3(1.12, 0.02, 0.62))
	for sx in [-1, 1]:
		b.box("aluminum_dark", Vector3(sx * 0.5, 0.19, 0), Vector3(0.03, 0.38, 0.5))
	b.box("c:A33B2E:0.6", Vector3(-0.2, 0.425, 0.05), Vector3(0.26, 0.03, 0.19), Transform3D(Basis(Vector3.UP, deg_to_rad(8.0)), Vector3.ZERO))
	b.box("c:E7E2D6:0.6", Vector3(-0.19, 0.452, 0.05), Vector3(0.24, 0.022, 0.17), Transform3D(Basis(Vector3.UP, deg_to_rad(-6.0)), Vector3.ZERO))
	b.cylinder("ceramic_white", Vector3(0.25, 0.47, -0.02), 0.07, 0.05, 0.1, 12)
	for i in 5:
		_leaf(b, "foliage", Vector3(0.25, 0.52, -0.02), TAU * float(i) / 5.0 + 0.3, 1.0, 0.18, 0.05, 0.4)

static func _rug(b: MeshBuilder, col: String) -> void:
	b.box("fabric:" + col, Vector3(0, 0.006, 0), Vector3(3.0, 0.012, 2.2))
	b.box("c:2A313B:0.9", Vector3(0, 0.0125, 0), Vector3(2.7, 0.002, 1.9))

static func _reception_desk(b: MeshBuilder) -> void:
	b.box("marble", Vector3(0, 0.55, 0.25), Vector3(5.0, 1.0, 0.5))
	b.box("granite", Vector3(0, 0.05, 0.28), Vector3(5.04, 0.1, 0.56))
	b.box("emit_warm", Vector3(0, 0.115, 0.545), Vector3(4.9, 0.02, 0.02))
	b.box("marble", Vector3(0, 1.065, 0.18), Vector3(5.04, 0.05, 0.74))
	b.box("wood_slat", Vector3(0, 0.55, 0.505), Vector3(2.2, 0.72, 0.02))
	b.box("wood_warm", Vector3(0, 0.74, -0.35), Vector3(4.6, 0.04, 0.6))
	for sx in [-1, 1]:
		b.box("c:2B2D31:0.6", Vector3(sx * 2.25, 0.37, -0.35), Vector3(0.04, 0.74, 0.6))
	b.box("marble", Vector3(-2.5, 0.55, -0.1), Vector3(0.1, 1.0, 1.0))
	b.box("marble", Vector3(2.5, 0.55, -0.1), Vector3(0.1, 1.0, 1.0))

static func _logo_wall(b: MeshBuilder) -> void:
	b.box("marble", Vector3(0, 2.0, 0), Vector3(6.0, 4.0, 0.2))
	for sx in [-1, 1]:
		b.box("wood_slat", Vector3(sx * 4.5, 2.0, 0.05), Vector3(3.0, 4.0, 0.3))
	b.box("aluminum_dark", Vector3(0, 0.06, 0.12), Vector3(12.0, 0.12, 0.35))
	b.box("emit_warm", Vector3(0, 3.96, 0.11), Vector3(6.0, 0.03, 0.03))
	b.box("emit_warm", Vector3(0, 0.15, 0.11), Vector3(6.0, 0.03, 0.03))
	var hx := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0, 2.25, 0.13))
	b.cylinder("emit_warm", Vector3.ZERO, 0.72, 0.72, 0.01, 6, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)) * Basis(Vector3.UP, deg_to_rad(30.0)), Vector3(0, 2.25, 0.105)))
	b.cylinder("gold", Vector3.ZERO, 0.6, 0.6, 0.05, 6, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)) * Basis(Vector3.UP, deg_to_rad(30.0)), Vector3(0, 2.25, 0.13)))
	b.cylinder("navy", Vector3.ZERO, 0.52, 0.52, 0.05, 6, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)) * Basis(Vector3.UP, deg_to_rad(30.0)), Vector3(0, 2.25, 0.145)))
	var R := 0.36
	var z := 0.175
	var c := Vector3(0, 2.25, z)
	var P: Array[Vector3] = []
	for k in 6:
		var a := deg_to_rad(90.0 + 60.0 * float(k))
		P.append(c + Vector3(cos(a) * R, sin(a) * R, 0.0))
	var N := Vector3.BACK
	var uv := Vector2.ZERO
	# P0 = topo(90°), P1 = esquerda-cima(150°)... em sentido anti-horário
	b.quad("gold_light", c, P[1], P[0], P[5], N, uv, uv, uv, uv)
	b.quad("gold", c, P[3], P[2], P[1], N, uv, uv, uv, uv)
	b.quad("gold_dark", c, P[5], P[4], P[3], N, uv, uv, uv, uv)

static func _meeting_table(b: MeshBuilder) -> void:
	b.box("wood_warm", Vector3(0, 0.74, 0), Vector3(3.8, 0.05, 1.3))
	for sx in [-1, 1]:
		b.box("aluminum_dark", Vector3(sx * 1.5, 0.36, 0), Vector3(0.06, 0.72, 1.0))
		b.box("aluminum_dark", Vector3(sx * 1.5, 0.02, 0), Vector3(0.1, 0.04, 1.2))

# ----------------------------------------------------------------- vegetação

static func _leaf(b: MeshBuilder, key: String, base: Vector3, yaw: float, tilt: float, length: float, width: float, droop: float) -> void:
	var dir := Vector3(cos(yaw), 0, sin(yaw))
	var side := Vector3(-dir.z, 0, dir.x)
	var segs := 5
	var prev_l := base
	var prev_r := base
	for s in range(1, segs + 1):
		var t := float(s) / float(segs)
		var p := base + dir * (length * t * cos(tilt * (1.0 - 0.5 * t))) + Vector3(0, length * t * sin(tilt) - droop * length * t * t * 1.4, 0)
		var w := width * sin(PI * pow(t, 0.7)) * 0.5
		var l := p - side * w + Vector3(0, w * 0.35, 0)
		var r := p + side * w + Vector3(0, w * 0.35, 0)
		var n := (r - l).cross(p - prev_l).normalized()
		if n.y < 0.0:
			n = -n
		b.quad(key, prev_l, prev_r, r, l, n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
		prev_l = l
		prev_r = r

static func _plant(b: MeshBuilder, kind: String) -> void:
	b.cylinder("ceramic_white", Vector3(0, 0.22, 0), 0.2, 0.15, 0.44, 14)
	b.cylinder("soil", Vector3(0, 0.43, 0), 0.19, 0.19, 0.02, 14)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	match kind:
		"monstera":
			for i in 11:
				var yaw := TAU * float(i) / 11.0 + rng.randf() * 0.4
				var h := 0.44 + rng.randf() * 0.5
				var st := Vector3(cos(yaw) * 0.04, 0.44, sin(yaw) * 0.04)
				var tip := Vector3(cos(yaw) * (0.2 + rng.randf() * 0.25), h + 0.45, sin(yaw) * (0.2 + rng.randf() * 0.25))
				b.limb("c:3F5E2A:0.8", st, tip, 0.01, 0.006, 5)
				_leaf(b, "foliage" if i % 3 != 0 else "foliage_dark", tip, yaw, 0.35, 0.42, 0.34, 0.55)
		"areca":
			for i in 14:
				var yaw2 := TAU * float(i) / 14.0 + rng.randf() * 0.3
				_leaf(b, "foliage_light" if i % 2 == 0 else "foliage", Vector3(0, 0.44, 0), yaw2, 1.15 + rng.randf() * 0.25, 0.85 + rng.randf() * 0.3, 0.16, 0.5)
		_:
			for i in 12:
				var yaw3 := TAU * float(i) / 12.0
				_leaf(b, "foliage_dark", Vector3(cos(yaw3) * 0.05, 0.44, sin(yaw3) * 0.05), yaw3, 1.35, 0.75 + rng.randf() * 0.35, 0.09, 0.05)

static func _planter(b: MeshBuilder, len: float) -> void:
	b.box("granite", Vector3(0, 0.3, 0), Vector3(len, 0.6, 1.0))
	b.box("soil", Vector3(0, 0.595, 0), Vector3(len - 0.12, 0.02, 0.88))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var n := int(len / 0.55)
	for i in n:
		var cx := -len / 2.0 + 0.4 + (len - 0.8) * float(i) / float(maxi(n - 1, 1))
		var cz := rng.randf_range(-0.22, 0.22)
		for k in 9:
			var yaw := TAU * float(k) / 9.0 + rng.randf()
			_leaf(b, "foliage_dark" if k % 2 == 0 else "foliage_light", Vector3(cx, 0.6, cz), yaw, 1.2 + rng.randf() * 0.3, 0.55 + rng.randf() * 0.35, 0.05, 0.4)
		if i % 3 == 1:
			b.ellipsoid("foliage_dark", Vector3(cx + 0.2, 0.82, cz), Vector3(0.28, 0.2, 0.28), 4, 8)

static func _tree(b: MeshBuilder, v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + v
	var h := 3.0 + rng.randf() * 0.8
	b.limb("bark", Vector3(0, 0, 0), Vector3(0.12, h * 0.5, 0.05), 0.14, 0.09, 8)
	b.limb("bark", Vector3(0.12, h * 0.5, 0.05), Vector3(0.0, h, 0.0), 0.09, 0.04, 8)
	var keys := ["foliage_dark", "foliage", "foliage_light"]
	var cy := h + 0.7
	for i in 30:
		var a := rng.randf() * TAU
		var u := rng.randf()
		var r := sqrt(u) * 1.9
		var ry := rng.randf_range(-1.0, 1.25)
		var c := Vector3(cos(a) * r, cy + ry * (1.0 - r / 2.6), sin(a) * r)
		if i < 9:
			b.limb("bark", Vector3(0, h * 0.85, 0), c * 0.75 + Vector3(0, -0.15, 0), 0.04, 0.015, 5)
		var rad := rng.randf_range(0.5, 0.9)
		var k := clampi(int((ry + 1.0) / 2.25 * 3.0 + rng.randf() * 0.8), 0, 2)
		b.ellipsoid(keys[k], c, Vector3(rad, rad * 0.78, rad), 5, 9)

static func _bollard(b: MeshBuilder) -> void:
	b.cylinder("aluminum_dark", Vector3(0, 0.45, 0), 0.07, 0.07, 0.9, 10)
	b.cylinder("emit_warm", Vector3(0, 0.88, 0), 0.062, 0.062, 0.04, 10)
	b.cylinder("aluminum_dark", Vector3(0, 0.915, 0), 0.075, 0.075, 0.03, 10)
