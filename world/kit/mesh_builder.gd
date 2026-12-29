class_name MeshBuilder
extends RefCounted
## Monta um ArrayMesh a partir de primitivas (caixa, cilindro, elipsoide, membro), com uma superfície por
## material (chave = nome em Mats). Gera normais, UVs em metros e tangentes (para normal maps).
## Com `skinned = true`, cada vértice é preso ao osso `bone` (peso 1.0): usado nos personagens.

var skinned: bool = false
var bone: int = 0
var _d: Dictionary = {}

func _slot(key: String) -> Dictionary:
	if not _d.has(key):
		_d[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "b": PackedInt32Array()}
	return _d[key]

static func _comp(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(a.x * b.x, a.y * b.y, a.z * b.z)

## Triângulo com enrolamento corrigido: a Godot usa sentido horário para a face da frente.
func tri(key: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var s := _slot(key)
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		var tp := b
		b = c
		c = tp
		tp = nb
		nb = nc
		nc = tp
		var tu := ub
		ub = uc
		uc = tu
	s.v.append(a)
	s.v.append(b)
	s.v.append(c)
	s.n.append(na)
	s.n.append(nb)
	s.n.append(nc)
	s.uv.append(ua)
	s.uv.append(ub)
	s.uv.append(uc)
	s.b.append(bone)
	s.b.append(bone)
	s.b.append(bone)

func quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	tri(key, a, b, c, n, n, n, ua, ub, uc)
	tri(key, a, c, d, n, n, n, ua, uc, ud)

func box(key: String, center: Vector3, size: Vector3, xf: Transform3D = Transform3D.IDENTITY, uvs: float = 1.0) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var ua: Vector3 = f[1]
		var va: Vector3 = f[2]
		var fc := center + _comp(n, h)
		var u := _comp(ua, h).abs()
		var v := _comp(va, h).abs()
		var ps := [fc - u - v, fc + u - v, fc + u + v, fc - u + v]
		var uv: Array[Vector2] = []
		for p in ps:
			uv.append(Vector2(p.dot(ua), p.dot(va)) * uvs)
		quad(key, xf * ps[0], xf * ps[1], xf * ps[2], xf * ps[3], (xf.basis * n).normalized(), uv[0], uv[1], uv[2], uv[3])

func cylinder(key: String, center: Vector3, r_top: float, r_bot: float, height: float, seg: int = 12, xf: Transform3D = Transform3D.IDENTITY, caps: bool = true, uvs: float = 1.0) -> void:
	var hh := height * 0.5
	var slope := (r_bot - r_top) / maxf(height, 0.0001)
	var ravg := (r_top + r_bot) * 0.5
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		var pb0 := xf * (center + Vector3(c0 * r_bot, -hh, s0 * r_bot))
		var pb1 := xf * (center + Vector3(c1 * r_bot, -hh, s1 * r_bot))
		var pt0 := xf * (center + Vector3(c0 * r_top, hh, s0 * r_top))
		var pt1 := xf * (center + Vector3(c1 * r_top, hh, s1 * r_top))
		var n0 := (xf.basis * Vector3(c0, slope, s0)).normalized()
		var n1 := (xf.basis * Vector3(c1, slope, s1)).normalized()
		var u0 := a0 * ravg * uvs
		var u1 := a1 * ravg * uvs
		tri(key, pb0, pb1, pt1, n0, n1, n1, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, height * uvs))
		tri(key, pb0, pt1, pt0, n0, n1, n0, Vector2(u0, 0.0), Vector2(u1, height * uvs), Vector2(u0, height * uvs))
		if caps:
			var nt := (xf.basis * Vector3.UP).normalized()
			var nb := -nt
			if r_top > 0.0001:
				tri(key, xf * (center + Vector3(0, hh, 0)), pt1, pt0, nt, nt, nt, Vector2.ZERO, Vector2(c1, s1) * r_top * uvs, Vector2(c0, s0) * r_top * uvs)
			if r_bot > 0.0001:
				tri(key, xf * (center + Vector3(0, -hh, 0)), pb0, pb1, nb, nb, nb, Vector2.ZERO, Vector2(c0, s0) * r_bot * uvs, Vector2(c1, s1) * r_bot * uvs)

func ellipsoid(key: String, center: Vector3, radii: Vector3, rings: int = 8, seg: int = 12, xf: Transform3D = Transform3D.IDENTITY, uvs: float = 1.0) -> void:
	var r2 := Vector3(radii.x * radii.x, radii.y * radii.y, radii.z * radii.z)
	var ravg := (radii.x + radii.z) * 0.5
	for j in rings:
		var t0 := PI * float(j) / float(rings)
		var t1 := PI * float(j + 1) / float(rings)
		for i in seg:
			var f0 := TAU * float(i) / float(seg)
			var f1 := TAU * float(i + 1) / float(seg)
			var p00 := _ep(radii, t0, f0)
			var p01 := _ep(radii, t0, f1)
			var p10 := _ep(radii, t1, f0)
			var p11 := _ep(radii, t1, f1)
			var n00 := (xf.basis * Vector3(p00.x / r2.x, p00.y / r2.y, p00.z / r2.z)).normalized()
			var n01 := (xf.basis * Vector3(p01.x / r2.x, p01.y / r2.y, p01.z / r2.z)).normalized()
			var n10 := (xf.basis * Vector3(p10.x / r2.x, p10.y / r2.y, p10.z / r2.z)).normalized()
			var n11 := (xf.basis * Vector3(p11.x / r2.x, p11.y / r2.y, p11.z / r2.z)).normalized()
			var w00 := xf * (center + p00)
			var w01 := xf * (center + p01)
			var w10 := xf * (center + p10)
			var w11 := xf * (center + p11)
			var u0 := f0 * ravg * uvs
			var u1 := f1 * ravg * uvs
			var v0 := t0 * radii.y * uvs
			var v1 := t1 * radii.y * uvs
			if j > 0:
				tri(key, w00, w01, w10, n00, n01, n10, Vector2(u0, v0), Vector2(u1, v0), Vector2(u0, v1))
			if j < rings - 1:
				tri(key, w01, w11, w10, n01, n11, n10, Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))

static func _ep(r: Vector3, t: float, f: float) -> Vector3:
	return Vector3(sin(t) * cos(f) * r.x, cos(t) * r.y, sin(t) * sin(f) * r.z)

## Cilindro afunilado de `p0` a `p1` (raio r0 em p0, r1 em p1).
func limb(key: String, p0: Vector3, p1: Vector3, r0: float, r1: float, seg: int = 10, caps: bool = false) -> void:
	var d := p1 - p0
	var l := d.length()
	if l < 0.0001:
		return
	var up := d / l
	var ax := up.cross(Vector3.FORWARD) if absf(up.dot(Vector3.FORWARD)) < 0.99 else up.cross(Vector3.RIGHT)
	ax = ax.normalized()
	var bs := Basis(ax, up, ax.cross(up).normalized())
	cylinder(key, Vector3.ZERO, r1, r0, l, seg, Transform3D(bs, (p0 + p1) * 0.5), caps)

## Superfície por anéis elípticos (corpo, cabeça, roupas). Cada anel = [y, cx, cz, rx, rz]; a frente é +Z.
## Opções: pads (primeiro e último anel só servem para suavizar as normais), grow (engorda o raio),
## a_from/a_to (ângulos por anel, para painéis parciais; a frente é PI/2), cap_top/cap_bot, xf, uvs.
func loft(key: String, rings: Array, seg: int = 12, o: Dictionary = {}) -> void:
	var n := rings.size()
	var pads: bool = o.get("pads", false)
	var grow: float = o.get("grow", 0.0)
	var xf: Transform3D = o.get("xf", Transform3D.IDENTITY)
	var uvs: float = o.get("uvs", 1.0)
	var afrom: Array = o.get("a_from", [])
	var ato: Array = o.get("a_to", [])
	var partial := not afrom.is_empty()
	var i0 := 1 if pads else 0
	var i1 := n - 2 if pads else n - 1
	if i1 <= i0:
		return
	var pts: Array = []
	var nrm: Array = []
	var uvv: Array = []
	for i in range(i0, i1 + 1):
		var r: Array = rings[i]
		var rp: Array = rings[mini(i + 1, n - 1)]
		var rm: Array = rings[maxi(i - 1, 0)]
		var a0 := 0.0
		var a1 := TAU
		if partial:
			a0 = float(afrom[i - i0])
			a1 = float(ato[i - i0])
		var rowp: Array = []
		var rown: Array = []
		var rowu: Array = []
		for j in seg + 1:
			var a := lerpf(a0, a1, float(j) / float(seg))
			var ca := cos(a)
			var sa := sin(a)
			var rx: float = float(r[3]) + grow
			var rz: float = float(r[4]) + grow
			var p0 := Vector3(float(r[1]) + ca * rx, float(r[0]), float(r[2]) + sa * rz)
			var pp := Vector3(float(rp[1]) + ca * (float(rp[3]) + grow), float(rp[0]), float(rp[2]) + sa * (float(rp[4]) + grow))
			var pm := Vector3(float(rm[1]) + ca * (float(rm[3]) + grow), float(rm[0]), float(rm[2]) + sa * (float(rm[4]) + grow))
			var d := pp - pm
			var tg := Vector3(-sa * rx, 0.0, ca * rz)
			var nn := d.cross(tg)
			nn = nn.normalized() if nn.length() > 0.000001 else Vector3(ca, 0.0, sa)
			rowp.append(xf * p0)
			rown.append((xf.basis * nn).normalized())
			rowu.append(Vector2(a * (rx + rz) * 0.5 * uvs, float(r[0]) * uvs))
		pts.append(rowp)
		nrm.append(rown)
		uvv.append(rowu)
	for i in pts.size() - 1:
		for j in seg:
			tri(key, pts[i][j], pts[i][j + 1], pts[i + 1][j], nrm[i][j], nrm[i][j + 1], nrm[i + 1][j], uvv[i][j], uvv[i][j + 1], uvv[i + 1][j])
			tri(key, pts[i][j + 1], pts[i + 1][j + 1], pts[i + 1][j], nrm[i][j + 1], nrm[i + 1][j + 1], nrm[i + 1][j], uvv[i][j + 1], uvv[i + 1][j + 1], uvv[i + 1][j])
	if not partial:
		var up := (xf.basis * Vector3.UP).normalized()
		if o.get("cap_top", false):
			var rr: Array = rings[i1]
			var c := xf * Vector3(float(rr[1]), float(rr[0]), float(rr[2]))
			var last: Array = pts[pts.size() - 1]
			for j in seg:
				tri(key, c, last[j], last[j + 1], up, up, up, Vector2.ZERO, Vector2(0.01, 0.0), Vector2(0.0, 0.01))
		if o.get("cap_bot", false):
			var rr2: Array = rings[i0]
			var c2 := xf * Vector3(float(rr2[1]), float(rr2[0]), float(rr2[2]))
			var first: Array = pts[0]
			for j in seg:
				tri(key, c2, first[j], first[j + 1], -up, -up, -up, Vector2.ZERO, Vector2(0.01, 0.0), Vector2(0.0, 0.01))

## Argola (eixo Y): raio maior `big`, raio do tubo `tube`. Use `xf` para orientar.
func torus(key: String, center: Vector3, big: float, tube: float, seg: int = 14, tseg: int = 6, xf: Transform3D = Transform3D.IDENTITY) -> void:
	for i in seg:
		var u0 := TAU * float(i) / float(seg)
		var u1 := TAU * float(i + 1) / float(seg)
		for j in tseg:
			var v0 := TAU * float(j) / float(tseg)
			var v1 := TAU * float(j + 1) / float(tseg)
			var q: Array = []
			var qn: Array = []
			for uv in [[u0, v0], [u1, v0], [u0, v1], [u1, v1]]:
				var u: float = uv[0]
				var v: float = uv[1]
				var rr := big + tube * cos(v)
				q.append(xf * (center + Vector3(rr * cos(u), tube * sin(v), rr * sin(u))))
				qn.append((xf.basis * Vector3(cos(v) * cos(u), sin(v), cos(v) * sin(u))).normalized())
			var uvs0 := Vector2(u0 * big, v0 * tube)
			var uvs1 := Vector2(u1 * big, v0 * tube)
			var uvs2 := Vector2(u0 * big, v1 * tube)
			var uvs3 := Vector2(u1 * big, v1 * tube)
			tri(key, q[0], q[1], q[2], qn[0], qn[1], qn[2], uvs0, uvs1, uvs2)
			tri(key, q[1], q[3], q[2], qn[1], qn[3], qn[2], uvs1, uvs3, uvs2)

## Anexa a geometria de outra malha (as superfícies são identificadas pelo nome = chave de material).
func append_mesh(mesh: ArrayMesh, xf: Transform3D) -> void:
	for i in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var s := _slot(mesh.surface_get_name(i))
		for j in v.size():
			s.v.append(xf * v[j])
			s.n.append((xf.basis * n[j]).normalized())
			s.uv.append(uv[j])
			s.b.append(bone)

func is_empty() -> bool:
	return _d.is_empty()

func triangle_count() -> int:
	var n := 0
	for k in _d:
		n += int(_d[k].v.size() / 3)
	return n

func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for key in _d:
		var d: Dictionary = _d[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(Mats.m(str(key)))
		for i in d.v.size():
			st.set_normal(d.n[i])
			st.set_uv(d.uv[i])
			if skinned:
				st.set_bones(PackedInt32Array([d.b[i], 0, 0, 0]))
				st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
			st.add_vertex(d.v[i])
		st.generate_tangents()
		st.commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count() - 1, str(key))
	return mesh
