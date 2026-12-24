class_name Human
extends Node3D
## Funcionário/visitante semi-realista gerado por código (obra própria): malha com esqueleto (Skeleton3D),
## duas camadas de detalhe (LOD por distância) e animações procedurais (parado, andando, conversando, digitando sentado).
## O modelo olha para +Z. Rotação de quadril/ombro para frente = rotação X negativa; joelho dobra com X positivo.

const BONES := [
	["Hips", -1, Vector3(0, 0.95, 0)], ["Spine", 0, Vector3(0, 0.10, 0)], ["Chest", 1, Vector3(0, 0.22, 0)],
	["Neck", 2, Vector3(0, 0.20, 0)], ["Head", 3, Vector3(0, 0.08, 0)],
	["UpperArmL", 2, Vector3(0.20, 0.14, 0)], ["LowerArmL", 5, Vector3(0, -0.29, 0)], ["HandL", 6, Vector3(0, -0.26, 0)],
	["UpperArmR", 2, Vector3(-0.20, 0.14, 0)], ["LowerArmR", 8, Vector3(0, -0.29, 0)], ["HandR", 9, Vector3(0, -0.26, 0)],
	["UpperLegL", 0, Vector3(0.09, -0.04, 0)], ["LowerLegL", 11, Vector3(0, -0.43, 0)], ["FootL", 12, Vector3(0, -0.43, 0)],
	["UpperLegR", 0, Vector3(-0.09, -0.04, 0)], ["LowerLegR", 14, Vector3(0, -0.43, 0)], ["FootR", 15, Vector3(0, -0.43, 0)],
]
const SEAT_HIPS_Y := 0.64

var spec: Dictionary = {}
var skeleton: Skeleton3D
var anim: AnimationPlayer
var bi: Dictionary = {}
var _hi: MeshInstance3D
var _lo: MeshInstance3D
var route: Array = []
var _ri: int = 0
var _wait: float = 0.0
var _loop: bool = true
var speed: float = 1.3
var current: String = ""
var busy: bool = false     # parado em um ponto da rota
var seated: bool = false

func _ready() -> void:
	if anim != null and current != "":
		anim.play(current)

func setup(s: Dictionary, hi_range: float = 18.0) -> void:
	spec = s
	name = String(s.get("name", "Funcionario"))
	var sc: float = s.get("height", 1.0)
	scale = Vector3.ONE * sc
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton"
	add_child(skeleton)
	for b in BONES:
		var i := skeleton.get_bone_count()
		skeleton.add_bone(b[0])
		bi[b[0]] = i
		if b[1] >= 0:
			skeleton.set_bone_parent(i, b[1])
		skeleton.set_bone_rest(i, Transform3D(Basis(), b[2]))
	skeleton.reset_bone_poses()
	var skin_res := skeleton.create_skin_from_rest_transforms()
	_hi = _mesh(true, skin_res)
	_lo = _mesh(false, skin_res)
	_hi.visibility_range_end = hi_range
	_lo.visibility_range_begin = hi_range
	_hi.name = "Detalhe_Alto"
	_lo.name = "Detalhe_Baixo"
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	add_child(anim)
	anim.root_node = NodePath("..")
	anim.add_animation_library("", _library())
	play("idle")

func _mesh(hi: bool, skin_res: Skin) -> MeshInstance3D:
	var b := MeshBuilder.new()
	b.skinned = true
	_body(b, hi)
	var mi := MeshInstance3D.new()
	mi.mesh = b.build()
	mi.skin = skin_res
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.layers = 3   # camada 1 (mundo) + camada 2 (luz de preenchimento só dos personagens)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if hi else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Liga/desliga a animação (LOD de comportamento): fora da câmera ou longe, o esqueleto não é atualizado.
## A posição (rota) continua avançando, então a rotina do funcionário não "congela".
var animating: bool = true
func set_animating(on: bool) -> void:
	if on == animating or anim == null:
		return
	animating = on
	anim.speed_scale = 1.0 if on else 0.0

func triangle_counts() -> Vector2i:
	var n := Vector2i.ZERO
	for pair in [[_hi, 0], [_lo, 1]]:
		var m: ArrayMesh = (pair[0] as MeshInstance3D).mesh
		var t := 0
		for i in m.get_surface_count():
			t += int(m.surface_get_array_len(i) / 3)
		if pair[1] == 0:
			n.x = t
		else:
			n.y = t
	return n

# ------------------------------------------------------------------ malha

func _body(b: MeshBuilder, hi: bool) -> void:
	var sp := spec
	var skin := "skin:" + String(sp.get("skin", "E8B796"))
	var hair := "hair:" + String(sp.get("hair", "3B2314"))
	var top := "cloth:" + String(sp.get("top", "DCE3EC"))
	var jacket := "cloth:" + String(sp.get("jacket", sp.get("top", "DCE3EC")))
	var pants := "cloth:" + String(sp.get("pants", "2B2F36"))
	var shoes := "c:151515:0.4"
	var female: bool = sp.get("female", false)
	var rolled: bool = sp.get("rolled", false)
	var sleeve := jacket if sp.has("jacket") else top
	var r1 := 7 if hi else 4
	var s1 := 12 if hi else 7
	var cl := 10 if hi else 6
	var sw := 0.155 if female else 0.178
	# tronco
	b.bone = bi["Hips"]
	b.ellipsoid(pants, Vector3(0, 0.945, 0), Vector3(0.165 if not female else 0.175, 0.115, 0.115), r1, s1)
	b.bone = bi["Spine"]
	b.ellipsoid(sleeve, Vector3(0, 1.08, 0), Vector3(0.145 if female else 0.155, 0.13, 0.10), r1, s1)
	b.bone = bi["Chest"]
	b.ellipsoid(sleeve, Vector3(0, 1.29, 0), Vector3(sw, 0.17, 0.115), r1, s1)
	for sx in [-1, 1]:
		b.ellipsoid(sleeve, Vector3(sx * (sw + 0.015), 1.395, 0), Vector3(0.062, 0.058, 0.068), 4, 8)
	if sp.has("jacket") and hi:
		b.box(top, Vector3(0, 1.30, 0.108), Vector3(0.085, 0.24, 0.018))
		if sp.get("tie", "") != "":
			b.box("c:" + String(sp.tie) + ":0.4", Vector3(0, 1.255, 0.119), Vector3(0.032, 0.2, 0.01))
			b.box("c:" + String(sp.tie) + ":0.4", Vector3(0, 1.36, 0.118), Vector3(0.04, 0.03, 0.014))
	elif sp.get("tie", "") != "" and hi:
		b.box("c:" + String(sp.tie) + ":0.4", Vector3(0, 1.25, 0.12), Vector3(0.032, 0.2, 0.01))
	if sp.get("lanyard", false) and hi:
		b.box("c:2C6CF5:0.5", Vector3(0, 1.36, 0.1), Vector3(0.022, 0.2, 0.006))
		b.box("c:F2F2F2:0.5", Vector3(0, 1.22, 0.118), Vector3(0.055, 0.078, 0.005))
	# pescoço e cabeça
	b.bone = bi["Neck"]
	b.cylinder(skin, Vector3(0, 1.505, 0), 0.045, 0.05, 0.11, cl)
	b.bone = bi["Head"]
	var hw := 0.088 if female else 0.095
	b.ellipsoid(skin, Vector3(0, 1.645, 0.0), Vector3(hw, 0.115, 0.102), r1 + 1, s1)
	b.ellipsoid(skin, Vector3(0, 1.585, 0.022), Vector3(hw * 0.82, 0.062, 0.082), 4, 9 if hi else 6)
	if hi:
		b.ellipsoid(skin, Vector3(0, 1.625, 0.101), Vector3(0.014, 0.026, 0.02), 3, 6)
		for sx in [-1, 1]:
			b.ellipsoid("c:F4F2EF:0.3", Vector3(sx * 0.036, 1.652, 0.09), Vector3(0.014, 0.0095, 0.008), 3, 7)
			b.ellipsoid("c:2A1B12:0.3", Vector3(sx * 0.036, 1.652, 0.096), Vector3(0.0075, 0.0075, 0.004), 3, 6)
			b.box(hair, Vector3(sx * 0.037, 1.676, 0.094), Vector3(0.034, 0.006, 0.008))
			b.ellipsoid(skin, Vector3(sx * (hw + 0.004), 1.64, -0.002), Vector3(0.011, 0.03, 0.02), 3, 6)
		b.box("c:8C4A4A:0.5", Vector3(0, 1.585, 0.098), Vector3(0.038, 0.007, 0.006))
	_hair(b, hair, skin, hi)
	if sp.get("glasses", false) and hi:
		for sx in [-1, 1]:
			var gxf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(sx * 0.037, 1.652, 0.103))
			b.cylinder("plastic_black", Vector3.ZERO, 0.03, 0.03, 0.004, 12, gxf, false)
			b.cylinder("glass", Vector3.ZERO, 0.025, 0.025, 0.006, 12, Transform3D(gxf.basis, gxf.origin + Vector3(0, 0, 0.001)), true)
		b.box("plastic_black", Vector3(0, 1.656, 0.106), Vector3(0.02, 0.004, 0.004))
		for sx in [-1, 1]:
			b.box("plastic_black", Vector3(sx * 0.09, 1.652, 0.05), Vector3(0.004, 0.004, 0.11))
	# braços
	for side in ["L", "R"]:
		var sx := 1.0 if side == "L" else -1.0
		b.bone = bi["UpperArm" + side]
		b.limb(sleeve, Vector3(sx * 0.20, 1.41, 0), Vector3(sx * 0.20, 1.12, 0), 0.047, 0.04, cl)
		b.bone = bi["LowerArm" + side]
		var fa := skin if rolled else sleeve
		b.limb(fa, Vector3(sx * 0.20, 1.12, 0), Vector3(sx * 0.20, 0.88, 0), 0.04, 0.03, cl)
		b.ellipsoid(sleeve, Vector3(sx * 0.20, 1.12, 0), Vector3(0.044, 0.044, 0.044), 3, 8)
		if rolled:
			b.limb(sleeve, Vector3(sx * 0.20, 1.12, 0), Vector3(sx * 0.20, 1.02, 0), 0.047, 0.044, cl)
		b.bone = bi["Hand" + side]
		b.ellipsoid(skin, Vector3(sx * 0.20, 0.82, 0.008), Vector3(0.03, 0.055, 0.022), 4, 8)
		if hi:
			b.ellipsoid(skin, Vector3(sx * 0.178 if side == "L" else sx * 0.178, 0.80, 0.03), Vector3(0.012, 0.03, 0.012), 3, 6)
	if sp.get("briefcase", false) and hi:
		b.bone = bi["HandR"]
		b.box("leather:3A2A20", Vector3(-0.20, 0.64, 0.02), Vector3(0.055, 0.30, 0.40))
		b.box("gold_dark", Vector3(-0.20, 0.79, 0.02), Vector3(0.03, 0.02, 0.1))
	if sp.get("tablet", false) and hi:
		b.bone = bi["HandL"]
		b.box("plastic_black", Vector3(0.21, 0.80, 0.12), Vector3(0.014, 0.02, 0.0), Transform3D.IDENTITY)
		b.box("plastic_black", Vector3(0.20, 0.83, 0.13), Vector3(0.19, 0.012, 0.26))
		b.box("emit_cool", Vector3(0.20, 0.837, 0.13), Vector3(0.17, 0.002, 0.24))
	# pernas
	for side in ["L", "R"]:
		var sx := 1.0 if side == "L" else -1.0
		b.bone = bi["UpperLeg" + side]
		b.limb(pants, Vector3(sx * 0.09, 0.91, 0), Vector3(sx * 0.09, 0.485, 0), 0.078, 0.057, cl)
		b.bone = bi["LowerLeg" + side]
		b.limb(pants, Vector3(sx * 0.09, 0.48, 0), Vector3(sx * 0.09, 0.09, 0), 0.056, 0.04, cl)
		b.ellipsoid(pants, Vector3(sx * 0.09, 0.48, 0.005), Vector3(0.06, 0.06, 0.06), 3, 8)
		b.bone = bi["Foot" + side]
		b.ellipsoid(shoes, Vector3(sx * 0.09, 0.05, 0.055), Vector3(0.048, 0.045, 0.125), 4 if hi else 3, 9 if hi else 6)
		if hi:
			b.box("c:E9E9E6:0.6", Vector3(sx * 0.09, 0.012, 0.045), Vector3(0.1, 0.018, 0.25))

func _hair(b: MeshBuilder, hair: String, skin: String, hi: bool) -> void:
	var style := String(spec.get("hair_style", "short"))
	b.bone = bi["Head"]
	var rr := 6 if hi else 4
	var ss := 12 if hi else 7
	match style:
		"short":
			b.ellipsoid(hair, Vector3(0, 1.675, -0.012), Vector3(0.1, 0.098, 0.112), rr, ss)
			b.ellipsoid(hair, Vector3(0, 1.69, 0.045), Vector3(0.085, 0.045, 0.06), 3, 8)
		"long":
			b.ellipsoid(hair, Vector3(0, 1.675, -0.01), Vector3(0.1, 0.098, 0.112), rr, ss)
			b.ellipsoid(hair, Vector3(0, 1.57, -0.075), Vector3(0.105, 0.19, 0.06), rr, ss)
			for sx in [-1, 1]:
				b.ellipsoid(hair, Vector3(sx * 0.088, 1.62, 0.0), Vector3(0.022, 0.085, 0.075), 3, 7)
		"bun":
			b.ellipsoid(hair, Vector3(0, 1.67, -0.015), Vector3(0.098, 0.095, 0.108), rr, ss)
			b.ellipsoid(hair, Vector3(0, 1.775, -0.07), Vector3(0.052, 0.05, 0.052), 4, 8)
		"bald":
			pass
	if spec.get("beard", false) and hi:
		b.ellipsoid(hair, Vector3(0, 1.575, 0.045), Vector3(0.07, 0.045, 0.06), 4, 8)
		b.box(hair, Vector3(0, 1.598, 0.098), Vector3(0.05, 0.008, 0.01))

# ------------------------------------------------------------------ animações

func _library() -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _make("idle", 4.0, 16))
	lib.add_animation("walk", _make("walk", 1.1, 16))
	lib.add_animation("talk", _make("talk", 4.0, 24))
	lib.add_animation("sit_type", _make("sit_type", 2.4, 24))
	lib.add_animation("sit_talk", _make("sit_talk", 4.0, 24))
	return lib

static func _q(x: float, y: float = 0.0, z: float = 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))

func _pose(kind: String, ph: float) -> Dictionary:
	var s := sin(ph)
	var c := cos(ph)
	var p := {}
	var hips_y := 0.95
	match kind:
		"idle":
			p["Chest"] = _q(1.2 * s)
			p["Head"] = _q(1.0 * s, 4.0 * sin(ph * 0.5))
			p["UpperArmL"] = _q(2.0 * s, 0, 6)
			p["UpperArmR"] = _q(2.0 * s, 0, -6)
			p["LowerArmL"] = _q(-8)
			p["LowerArmR"] = _q(-8)
			hips_y = 0.95 + 0.002 * s
		"walk":
			var kn := func(a: float) -> float:
				return 6.0 + 34.0 * pow(maxf(cos(a), 0.0), 1.5)
			p["UpperLegL"] = _q(-28.0 * s)
			p["UpperLegR"] = _q(28.0 * s)
			p["LowerLegL"] = _q(kn.call(ph))
			p["LowerLegR"] = _q(kn.call(ph + PI))
			p["FootL"] = _q(-0.35 * (-28.0 * s + kn.call(ph)))
			p["FootR"] = _q(-0.35 * (28.0 * s + kn.call(ph + PI)))
			p["UpperArmL"] = _q(22.0 * s, 0, 5)
			p["UpperArmR"] = _q(-22.0 * s, 0, -5)
			p["LowerArmL"] = _q(-(24.0 - 10.0 * s))
			p["LowerArmR"] = _q(-(24.0 + 10.0 * s))
			p["Hips"] = _q(0, 4.0 * s)
			p["Spine"] = _q(1.5, -3.0 * s)
			p["Chest"] = _q(0, -4.0 * s)
			p["Head"] = _q(0, 3.0 * s)
			hips_y = 0.95 + 0.017 * cos(2.0 * ph)
		"talk":
			p["Chest"] = _q(1.0 * s, 2.0 * sin(ph * 0.5))
			p["Head"] = _q(3.0 * sin(ph * 3.0), 6.0 * sin(ph))
			p["UpperArmR"] = _q(-(34.0 + 14.0 * sin(ph * 2.0)), 0, -10)
			p["LowerArmR"] = _q(-(62.0 + 22.0 * sin(ph * 2.0 + 1.0)))
			p["HandR"] = _q(0, 0, 10.0 * sin(ph * 4.0))
			p["UpperArmL"] = _q(-8, 0, 7)
			p["LowerArmL"] = _q(-30)
			hips_y = 0.95
		"sit_type", "sit_talk":
			hips_y = SEAT_HIPS_Y
			p["UpperLegL"] = _q(-88, 0, -3)
			p["UpperLegR"] = _q(-88, 0, 3)
			p["LowerLegL"] = _q(86)
			p["LowerLegR"] = _q(86)
			p["FootL"] = _q(-4)
			p["FootR"] = _q(-4)
			p["Spine"] = _q(7)
			p["Chest"] = _q(5.0 + 1.0 * s)
			p["UpperArmL"] = _q(-30, 0, 5)
			p["UpperArmR"] = _q(-30, 0, -5)
			if kind == "sit_type":
				p["LowerArmL"] = _q(-74 + 4.0 * sin(ph * 6.0))
				p["LowerArmR"] = _q(-74 + 4.0 * sin(ph * 6.0 + 2.0))
				p["Head"] = _q(8.0 + 2.0 * sin(ph * 0.5), 3.0 * sin(ph * 0.5))
			else:
				p["LowerArmL"] = _q(-70)
				p["UpperArmR"] = _q(-(36.0 + 12.0 * sin(ph * 2.0)), 0, -8)
				p["LowerArmR"] = _q(-(80.0 + 18.0 * sin(ph * 2.0 + 1.0)))
				p["Head"] = _q(2.0 * sin(ph * 3.0), 12.0 * sin(ph))
	p["_hips_y"] = hips_y
	return p

func _make(kind: String, length: float, n: int) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	var names := {}
	for k in n + 1:
		var pose := _pose(kind, TAU * float(k) / float(n))
		for bn in pose:
			if bn != "_hips_y":
				names[bn] = true
	var tracks := {}
	for bn in names:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath("Skeleton:" + String(bn)))
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
		tracks[bn] = t
	var tp := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(tp, NodePath("Skeleton:Hips"))
	a.track_set_interpolation_type(tp, Animation.INTERPOLATION_CUBIC)
	for k in n + 1:
		var time := length * float(k) / float(n)
		var pose := _pose(kind, TAU * float(k) / float(n))
		for bn in names:
			var q: Quaternion = pose.get(bn, Quaternion.IDENTITY)
			a.rotation_track_insert_key(tracks[bn], time, q)
		a.position_track_insert_key(tp, time, Vector3(0, pose["_hips_y"], 0))
	return a

func play(anim_name: String, spd: float = 1.0, blend: float = 0.25) -> void:
	if current == anim_name:
		anim.speed_scale = spd
		return
	current = anim_name
	if is_inside_tree():
		anim.play(anim_name, blend, spd)

# ------------------------------------------------------------------ comportamento

func sit_at(pos: Vector3, yaw: float, which: String = "sit_type", phase: float = 0.0) -> void:
	place_at(pos, yaw, which, phase)

func place_at(pos: Vector3, yaw: float, which: String, phase: float = 0.0) -> void:
	seated = true
	position = pos
	rotation.y = yaw
	play(which, 1.0, 0.0)
	if is_inside_tree():
		anim.seek(phase, true)

## Rota: lista de {p: Vector3, wait: float, anim: String, face: Vector3 (opcional)}.
func start_route(r: Array, loop: bool = true) -> void:
	route = r
	_loop = loop
	_ri = 0
	busy = false
	if route.size() > 0:
		position = route[0].p
	play("walk", 1.0, 0.0)

func _process(delta: float) -> void:
	if seated or route.is_empty():
		return
	var wp: Dictionary = route[_ri]
	if busy:
		_wait -= delta
		if wp.has("face"):
			_turn_to((wp.face as Vector3) - position, delta * 4.0)
		if _wait <= 0.0:
			busy = false
			_ri += 1
			if _ri >= route.size():
				if _loop:
					_ri = 0
					position = route[0].p
				else:
					route = []
					play("idle")
					return
			play("walk", 1.0)
		return
	var tgt: Vector3 = wp.p
	var d := tgt - position
	d.y = 0.0
	var dist := d.length()
	var step := speed * delta
	if dist <= step + 0.02:
		position = Vector3(tgt.x, position.y, tgt.z)
		var w := float(wp.get("wait", 0.0))
		if w > 0.0:
			busy = true
			_wait = w
			play(String(wp.get("anim", "idle")), 1.0)
		else:
			_ri += 1
			if _ri >= route.size():
				if _loop:
					_ri = 0
					position = Vector3(route[0].p.x, position.y, route[0].p.z)
				else:
					route = []
					play("idle")
		return
	position += d / dist * step
	_turn_to(d, delta * 8.0)

func _turn_to(dir: Vector3, k: float) -> void:
	if Vector2(dir.x, dir.z).length() < 0.001:
		return
	var target := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target, clampf(k, 0.0, 1.0))
