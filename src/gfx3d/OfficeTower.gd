class_name OfficeTower
extends RefCounted
## Torre escalonada atrás do escritório (corte isométrico multiandar).
## Cada degrau recua para o fundo e fica aberto na frente (sem teto), então a câmera de 32° enxerga
## todas as salas sem esconder as baias do térreo. Degraus: 0 lab+servidores, 1 design/reuniões, 2 cobertura.
## Degraus liberados pela fase do escritório; só o PRÓXIMO bloqueado aparece, como fantasma com cadeado.

const RD := 3.7          # profundidade de cada degrau
const SH := 2.6          # altura entre andares
const SLAB := 0.3
const FACADE := Color("b4bfd2")
const FACADE_DK := Color("8f9bb3")
const TRIM := Color("8f9bb3")

var s: Object            # OfficeScene (usa _chair/_plant)
var rooms: Dictionary = {}       # id -> {rect: Rect2(x,z,w,d), y, anchor: Vector3}
var ghost: Dictionary = {}       # {step, anchor} do degrau bloqueado visível
var lights: Array = []           # {pos,color,energy,range}
var parts: Array = []            # peças animadas {name, b: MeshBuilder, pos}
var depth: float = 0.0           # quanto a torre recua (z negativo)
var top: float = 0.0             # altura máxima ocupada
var W: float = 10.0

## Quantos degraus aparecem (liberados + 1 fantasma quando houver próximo) para a fase dada.
static func steps_for(stage: int) -> Dictionary:
	var real := clampi(stage, 0, 3)
	var ghost_i := real if (real < 3 and stage >= 1) else -1
	return {"real": real, "ghost": ghost_i}

static func extent(stage: int) -> Dictionary:
	var st := steps_for(stage)
	var n := int(st.real) + (1 if int(st.ghost) >= 0 else 0)
	return {"depth": RD * float(n), "top": SH * float(n) + 2.6 if n > 0 else 0.0}

func yk(k: int) -> float:
	return SH * float(k + 1)

func build(scene: Object, f: MeshBuilder, e: MeshBuilder, g: MeshBuilder, width: float, stage: int) -> void:
	s = scene
	W = width
	rooms.clear()
	ghost = {}
	lights.clear()
	parts.clear()
	var st := steps_for(stage)
	var real := int(st.real)
	var gi := int(st.ghost)
	var n := real + (1 if gi >= 0 else 0)
	depth = RD * float(n)
	top = (SH * float(n) + 2.6) if n > 0 else 0.0
	if n == 0:
		return
	# faixa de fachada acima do muro do térreo, como base da torre
	f.box(Vector3(W * 0.5, 2.5, -0.06), Vector3(W + 0.1, 0.8, 0.14), FACADE, 0.0, 0.05)
	for k in n:
		if k < real:
			_block(f, e, g, k)
		else:
			_ghost(f, e, g, k)
	for k in real:
		match k:
			0:
				_lab_and_servers(f, e, g)
			1:
				_design(f, e, g)
			2:
				_roof(f, e, g)

func _zb(k: int) -> float:
	return -RD * float(k + 1)

func _zf(k: int) -> float:
	return -RD * float(k)

## Bloco sólido do degrau + laje do piso da sala + janelas na face direita e guarda-corpos.
func _block(f: MeshBuilder, e: MeshBuilder, g: MeshBuilder, k: int) -> void:
	var y := yk(k)
	var zc := (_zb(k) + _zf(k)) * 0.5
	f.box(Vector3(W * 0.5, (y - SLAB) * 0.5 - 0.1, zc), Vector3(W, y - SLAB + 0.2, RD), FACADE, 0.0, 0.08)
	f.box(Vector3(W * 0.5, y - SLAB * 0.5, zc), Vector3(W + 0.3, SLAB, RD + 0.3), TRIM, 0.0, 0.05)
	# janelas na face direita (x = W), uma fileira por andar
	for band in k + 1:
		var yy := SH * float(band) + 1.35
		var n := maxi(2, int(RD / 1.5))
		for i in n:
			var z := _zf(k) - (float(i) + 0.5) * RD / float(n)
			g.box(Vector3(W + 0.02, yy, z), Vector3(0.04, 1.1, RD / float(n) - 0.3), Color(0.5, 0.72, 1.0, 0.45), 0.0, 0.0)
			e.box(Vector3(W + 0.035, yy - 0.5, z), Vector3(0.01, 0.05, RD / float(n) - 0.3), Color("5aa9ff"), 0.0, 0.0)
	# parede esquerda (x = 0) cheia e muro do fundo da sala (o riser do próximo degrau)
	f.box(Vector3(0.0, y + 1.1, zc), Vector3(0.14, 2.2, RD), Color("c6d0e2"), 0.0, 0.05)
	# guarda-corpo de vidro na frente e na direita da sala
	var h := 0.55
	g.box(Vector3(W * 0.5, y + h * 0.5, _zf(k)), Vector3(W, h, 0.03), Color(0.62, 0.8, 1.0, 0.28), 0.0, 0.0)
	f.box(Vector3(W * 0.5, y + h + 0.015, _zf(k)), Vector3(W, 0.03, 0.06), Color("aab4c8"), 0.0, 0.0)
	g.box(Vector3(W, y + h * 0.5, zc), Vector3(0.03, h, RD), Color(0.62, 0.8, 1.0, 0.28), 0.0, 0.0)
	f.box(Vector3(W, y + h + 0.015, zc), Vector3(0.06, 0.03, RD), Color("aab4c8"), 0.0, 0.0)

func _floor_tint(f: MeshBuilder, k: int, x0: float, x1: float, col: Color) -> void:
	f.box(Vector3((x0 + x1) * 0.5, yk(k) + 0.01, (_zb(k) + _zf(k)) * 0.5), Vector3(x1 - x0, 0.03, RD - 0.2), col, 0.0, 0.0)

func _reg(id: String, k: int, x0: float, x1: float) -> void:
	var y := yk(k)
	rooms[id] = {"rect": Rect2(x0, _zb(k), x1 - x0, RD), "y": y, "anchor": Vector3((x0 + x1) * 0.5, y + 2.15, (_zb(k) + _zf(k)) * 0.5)}

# ───────────── degrau 0: laboratório de hardware + sala de servidores ─────────────
func _lab_and_servers(f: MeshBuilder, e: MeshBuilder, g: MeshBuilder) -> void:
	var k := 0
	var y := yk(k)
	var zb := _zb(k)
	var xs := W * 0.58
	_floor_tint(f, k, 0.1, xs, Color("9fb0c8"))
	_floor_tint(f, k, xs, W - 0.05, Color("1c2333"))
	_reg("rd_hardware_lab", k, 0.0, xs)
	_reg("servers_room", k, xs, W)
	# divisória de vidro entre as duas salas
	g.box(Vector3(xs, y + 1.1, (zb + _zf(k)) * 0.5), Vector3(0.05, 2.2, RD - 0.2), Color(0.62, 0.8, 1.0, 0.3), 0.0, 0.0)
	f.box(Vector3(xs, y + 2.2, (zb + _zf(k)) * 0.5), Vector3(0.1, 0.06, RD - 0.2), Color("aab4c8"), 0.0, 0.0)
	# ---- laboratório
	e.box(Vector3(xs * 0.5, y + 1.55, zb + 0.06), Vector3(xs - 1.4, 1.0, 0.04), Color("1b3b7a"), 0.0, 0.0)
	for i in 5:
		e.box(Vector3(0.9 + float(i) * (xs - 1.8) / 4.0, y + 1.55 + (0.18 if i % 2 == 0 else -0.12), zb + 0.09), Vector3(0.5, 0.05, 0.01), Color("6fb1ff"), 0.0, 0.0)
	for bi in 2:
		var bx := 1.3 + float(bi) * 2.7
		if bx > xs - 1.2:
			continue
		f.box(Vector3(bx, y + 0.45, zb + 1.5), Vector3(2.2, 0.9, 0.8), Color("e6eaf2"), 0.0, 0.1)
		f.box(Vector3(bx, y + 0.92, zb + 1.5), Vector3(2.3, 0.05, 0.9), Color("aeb8cc"), 0.0, 0.0)
		f.box(Vector3(bx - 0.6, y + 1.2, zb + 1.5), Vector3(0.6, 0.4, 0.06), Color("11141c"), 0.0, 0.0)
		e.box(Vector3(bx - 0.6, y + 1.2, zb + 1.54), Vector3(0.54, 0.34, 0.01), Color("4cd18a") if bi == 0 else Color("5aa9ff"), 0.0, 0.0)
		f.prism(Vector3(bx + 0.5, y + 1.07, zb + 1.5), 0.1, 0.3, 8, Color("2b3345"))
	# impressora 3D
	var px := xs - 1.3
	f.box(Vector3(px, y + 0.5, zb + 1.1), Vector3(1.0, 1.0, 0.9), Color("2b3345"), 0.0, 0.1)
	g.box(Vector3(px, y + 0.62, zb + 1.1), Vector3(0.84, 0.7, 0.74), Color(0.6, 0.8, 1.0, 0.3), 0.0, 0.0)
	e.box(Vector3(px, y + 0.35, zb + 1.1), Vector3(0.3, 0.2, 0.3), Color("ff9a2e"), 0.0, 0.0)
	# braço robótico (animado: gira devagar)
	var arm := MeshBuilder.new()
	arm.prism(Vector3(0, 0.12, 0), 0.34, 0.24, 10, Color("39425a"))
	arm.box(Vector3(0, 0.62, 0), Vector3(0.16, 0.8, 0.16), Color("e8ecf4"), 0.0, 0.1)
	arm.box(Vector3(0.34, 1.0, 0), Vector3(0.7, 0.14, 0.14), Color("e8ecf4"), 0.0, 0.1)
	arm.box(Vector3(0.72, 0.9, 0), Vector3(0.1, 0.3, 0.1), Color("ff9a2e"), 0.0, 0.0)
	parts.append({"name": "arm", "b": arm, "pos": Vector3(xs * 0.5 + 0.2, y, zb + 2.9)})
	# bancada da frente
	f.box(Vector3(1.6, y + 0.4, _zf(k) - 0.9), Vector3(2.0, 0.8, 0.7), Color("e6eaf2"), 0.0, 0.1)
	f.prism(Vector3(1.9, y + 0.95, _zf(k) - 0.9), 0.13, 0.3, 8, Color("2b3345"))
	_figure(f, Vector3(2.6, y, zb + 2.5), Color("f4f7fb"), Color("3a4258"))
	_figure(f, Vector3(xs - 2.4, y, zb + 2.3), Color("f4f7fb"), Color("3a4258"))
	lights.append({"pos": Vector3(xs * 0.5, y + 2.0, zb + 2.2), "color": Color("bcd8ff"), "energy": 0.8, "range": 5.0})
	# ---- sala de servidores (racks de frente para +z)
	for r in 2:
		for i in maxi(2, int((W - xs - 0.6) / 0.85)):
			var rx := xs + 0.75 + float(i) * 0.85
			if rx > W - 0.5:
				break
			_rack_z(f, e, Vector3(rx, y, zb + 0.6 + float(r) * 2.3), i + r * 3)
	f.box(Vector3(W - 0.7, y + 0.4, _zf(k) - 0.7), Vector3(0.9, 0.8, 0.7), Color("39425a"), 0.0, 0.1)
	e.box(Vector3(W - 0.7, y + 0.5, _zf(k) - 0.34), Vector3(0.7, 0.05, 0.01), Color("4cd18a"), 0.0, 0.0)
	_figure(f, Vector3(xs + 1.3, y, zb + 1.7), Color("2b6cff"), Color("2b3345"))
	lights.append({"pos": Vector3((xs + W) * 0.5, y + 1.8, zb + 1.9), "color": Color("6fa8ff"), "energy": 0.6, "range": 4.0})

func _rack_z(f: MeshBuilder, e: MeshBuilder, pos: Vector3, seed_v: int) -> void:
	f.box(pos + Vector3(0, 0.95, 0), Vector3(0.7, 1.9, 0.6), Color("1f2430"), 0.0, 0.1)
	f.box(pos + Vector3(0, 0.95, 0.301), Vector3(0.58, 1.78, 0.01), Color("11141c"), 0.0, 0.0)
	for r in 12:
		var yy := 0.2 + float(r) * 0.14
		f.box(pos + Vector3(0, yy, 0.31), Vector3(0.52, 0.09, 0.012), Color("2b303d"), 0.0, 0.0)
		var on := (seed_v + r * 7) % 5
		e.box(pos + Vector3(-0.2, yy, 0.322), Vector3(0.04, 0.025, 0.008), Color("4cd18a") if on != 0 else Color("ff9a2e"), 0.0, 0.0)
		e.box(pos + Vector3(-0.12, yy, 0.322), Vector3(0.04, 0.025, 0.008), Color("5aa9ff") if (seed_v + r) % 3 != 0 else Color("20304a"), 0.0, 0.0)

# ───────────── degrau 1: design e reuniões ─────────────
func _design(f: MeshBuilder, e: MeshBuilder, g: MeshBuilder) -> void:
	var k := 1
	var y := yk(k)
	var zb := _zb(k)
	var zm := zb + 2.4
	_floor_tint(f, k, 0.1, W - 0.05, Color("7a5c40"))
	_reg("design_meeting", k, 0.0, W)
	# tela de apresentação no fundo
	var mx := W * 0.28
	f.box(Vector3(mx, y + 1.5, zb + 0.07), Vector3(2.8, 1.3, 0.08), Color("11141c"), 0.0, 0.0)
	e.box(Vector3(mx, y + 1.5, zb + 0.12), Vector3(2.6, 1.1, 0.01), Color("2b6cff"), 0.0, 0.0)
	e.box(Vector3(mx - 0.5, y + 1.7, zb + 0.13), Vector3(0.9, 0.1, 0.01), Color("e8ecf4"), 0.0, 0.0)
	e.box(Vector3(mx + 0.3, y + 1.4, zb + 0.13), Vector3(1.2, 0.07, 0.01), Color("6fb1ff"), 0.0, 0.0)
	# mesa de reunião com cadeiras
	f.box(Vector3(mx, y + 0.72, zm), Vector3(3.2, 0.08, 1.3), Color("f0f3f8"), 0.0, 0.08)
	f.box(Vector3(mx - 1.3, y + 0.36, zm), Vector3(0.12, 0.72, 1.0), Color("39425a"), 0.0, 0.0)
	f.box(Vector3(mx + 1.3, y + 0.36, zm), Vector3(0.12, 0.72, 1.0), Color("39425a"), 0.0, 0.0)
	for i in 3:
		var cx := mx - 1.0 + float(i) * 1.0
		s.call("_chair", f, Vector3(cx, y, zm - 1.05), 0.0, Color("39425a"))
		s.call("_chair", f, Vector3(cx, y, zm + 1.05), PI, Color("39425a"))
	e.box(Vector3(mx, y + 0.78, zm), Vector3(0.5, 0.01, 0.3), Color("5aa9ff"), 0.0, 0.0)
	_figure(f, Vector3(mx - 1.0, y + 0.0, zm - 1.45), Color("5aa9ff"), Color("2b3345"))
	_figure(f, Vector3(mx + 1.0, y + 0.0, zm + 1.45), Color("ff9a2e"), Color("2b3345"))
	# ateliê de design: cavalete, mesa de desenho, mural de referências
	var ex := W * 0.72
	f.box(Vector3(ex - 0.28, y + 0.85, zb + 1.2), Vector3(0.06, 1.7, 0.06), Color("a87c58"), 0.0, 0.0, 0.0)
	f.box(Vector3(ex + 0.28, y + 0.85, zb + 1.2), Vector3(0.06, 1.7, 0.06), Color("a87c58"), 0.0, 0.0, 0.0)
	f.box(Vector3(ex, y + 1.15, zb + 1.15), Vector3(0.9, 0.8, 0.05), Color("f4f7fb"), 0.0, 0.0)
	e.box(Vector3(ex - 0.15, y + 1.25, zb + 1.18), Vector3(0.3, 0.3, 0.01), Color("ff9a2e"), 0.0, 0.0)
	e.box(Vector3(ex + 0.2, y + 1.05, zb + 1.18), Vector3(0.25, 0.25, 0.01), Color("5aa9ff"), 0.0, 0.0)
	_figure(f, Vector3(ex + 0.9, y, zb + 1.7), Color("f4a8c8"), Color("2b3345"))
	f.box(Vector3(ex + 0.2, y + 0.4, zm + 0.5), Vector3(2.0, 0.8, 0.8), Color("e6eaf2"), 0.0, 0.1)
	f.box(Vector3(ex - 0.2, y + 1.1, zm + 0.5), Vector3(0.7, 0.45, 0.05), Color("11141c"), 0.0, 0.0)
	e.box(Vector3(ex - 0.2, y + 1.1, zm + 0.54), Vector3(0.64, 0.4, 0.01), Color("c77dff"), 0.0, 0.0)
	var cols := [Color("ff9a2e"), Color("5aa9ff"), Color("4cd18a"), Color("c77dff"), Color("ff5d6c")]
	for i in 5:
		e.box(Vector3(W - 1.6 + float(i) * 0.28, y + 1.9, zb + 0.07), Vector3(0.2, 0.28, 0.01), cols[i], 0.0, 0.0)
	s.call("_plant", f, Vector3(0.5, y, _zf(k) - 0.6), 1.3, false)
	s.call("_plant", f, Vector3(W - 0.6, y, zb + 0.6), 1.2, true)
	lights.append({"pos": Vector3(mx, y + 2.0, zm), "color": Color("ffd9a8"), "energy": 0.8, "range": 5.0})

# ───────────── degrau 2: cobertura com painéis solares e base de drone ─────────────
func _roof(f: MeshBuilder, e: MeshBuilder, g: MeshBuilder) -> void:
	var k := 2
	var y := yk(k)
	var zb := _zb(k)
	_floor_tint(f, k, 0.1, W - 0.05, Color("5f6a80"))
	_reg("roof_solar_drone", k, 0.0, W)
	# painéis solares inclinados (duas fileiras)
	var cols := maxi(2, int((W * 0.55) / 1.9))
	for r in 2:
		for i in cols:
			var px := 1.3 + float(i) * 1.9
			var pz := zb + 0.9 + float(r) * 1.4
			f.box(Vector3(px, y + 0.35, pz), Vector3(1.7, 0.05, 1.0), Color("1f3a6b"), 0.0, 0.0, 0.5)
			f.box(Vector3(px, y + 0.2, pz), Vector3(0.08, 0.4, 0.08), Color("8f9bb3"), 0.0, 0.0)
			e.box(Vector3(px, y + 0.375, pz), Vector3(1.5, 0.008, 0.02), Color("3a5a9a"), 0.0, 0.0, 0.5)
	# heliponto
	var hx := W - 2.3
	var hz := zb + 2.4
	f.prism(Vector3(hx, y + 0.04, hz), 1.5, 0.08, 20, Color("39425a"))
	e.prism(Vector3(hx, y + 0.09, hz), 1.38, 0.02, 20, Color("14b8a6"))
	f.prism(Vector3(hx, y + 0.1, hz), 1.28, 0.02, 20, Color("2b3345"))
	e.box(Vector3(hx - 0.3, y + 0.12, hz), Vector3(0.12, 0.01, 0.7), Color("e8ecf4"), 0.0, 0.0)
	e.box(Vector3(hx + 0.3, y + 0.12, hz), Vector3(0.12, 0.01, 0.7), Color("e8ecf4"), 0.0, 0.0)
	e.box(Vector3(hx, y + 0.12, hz), Vector3(0.6, 0.01, 0.12), Color("e8ecf4"), 0.0, 0.0)
	# drone (animado: paira e gira)
	var dr := MeshBuilder.new()
	dr.box(Vector3(0, 0, 0), Vector3(0.5, 0.14, 0.5), Color("e8ecf4"), 0.0, 0.1)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			dr.box(Vector3(sx * 0.34, 0.03, sz * 0.34), Vector3(0.5, 0.04, 0.05), Color("39425a"), atan2(sz, sx) * 0.0 + (PI * 0.25 if sx * sz > 0.0 else -PI * 0.25), 0.0)
			dr.prism(Vector3(sx * 0.5, 0.1, sz * 0.5), 0.22, 0.02, 12, Color(0.4, 0.45, 0.55))
	dr.box(Vector3(0, -0.1, 0), Vector3(0.2, 0.12, 0.2), Color("14b8a6"), 0.0, 0.0)
	parts.append({"name": "drone", "b": dr, "pos": Vector3(hx, y + 1.1, hz)})
	# antena e unidades de ar-condicionado
	f.box(Vector3(0.6, y + 1.2, zb + 0.5), Vector3(0.08, 2.4, 0.08), Color("8f9bb3"), 0.0, 0.0)
	e.box(Vector3(0.6, y + 2.45, zb + 0.5), Vector3(0.14, 0.14, 0.14), Color("ff5d6c"), 0.0, 0.0)
	f.box(Vector3(W * 0.5, y + 0.4, zb + 2.9), Vector3(1.2, 0.8, 0.9), Color("c6d0e2"), 0.0, 0.1)
	f.box(Vector3(W * 0.5 + 1.4, y + 0.4, zb + 2.9), Vector3(1.2, 0.8, 0.9), Color("c6d0e2"), 0.0, 0.1)
	s.call("_plant", f, Vector3(0.7, y, _zf(k) - 0.7), 1.2, true)
	# muro baixo no fundo da cobertura
	f.box(Vector3(W * 0.5, y + 0.45, zb + 0.05), Vector3(W, 0.9, 0.12), Color("c6d0e2"), 0.0, 0.05)

# ───────────── degrau bloqueado: fantasma com cadeado ─────────────
func _ghost(f: MeshBuilder, e: MeshBuilder, g: MeshBuilder, k: int) -> void:
	var y := yk(k)
	var zb := _zb(k)
	var zf := _zf(k)
	var h := 2.4
	var col := Color("3a5a8a")
	var t := 0.07
	# laje translúcida e arestas de luz
	g.box(Vector3(W * 0.5, y - 0.1, (zb + zf) * 0.5), Vector3(W, 0.2, RD), Color(0.4, 0.6, 1.0, 0.18), 0.0, 0.0)
	for yy in [y - 0.2, y + h]:
		for zz in [zb, zf]:
			e.box(Vector3(W * 0.5, yy, zz), Vector3(W, t, t), col, 0.0, 0.0)
		for xx in [0.0, W]:
			e.box(Vector3(xx, yy, (zb + zf) * 0.5), Vector3(t, t, RD), col, 0.0, 0.0)
	for xx in [0.0, W]:
		for zz in [zb, zf]:
			e.box(Vector3(xx, y + (h - 0.2) * 0.5, zz), Vector3(t, h + 0.2, t), col, 0.0, 0.0)
	# cadeado dourado
	var cx := W * 0.5
	var cz := (zb + zf) * 0.5
	f.box(Vector3(cx, y + 1.0, cz), Vector3(0.7, 0.55, 0.3), Color("e0b040"), 0.0, 0.1)
	f.box(Vector3(cx - 0.2, y + 1.5, cz), Vector3(0.1, 0.4, 0.1), Color("c9c9d4"), 0.0, 0.0)
	f.box(Vector3(cx + 0.2, y + 1.5, cz), Vector3(0.1, 0.4, 0.1), Color("c9c9d4"), 0.0, 0.0)
	f.box(Vector3(cx, y + 1.72, cz), Vector3(0.5, 0.1, 0.1), Color("c9c9d4"), 0.0, 0.0)
	ghost = {"step": k, "anchor": Vector3(cx, y + 2.4, cz), "y": y, "rect": Rect2(0.0, zb, W, RD)}

## Figura simples (corpo + cabeça), só decoração viva dos andares.
func _figure(f: MeshBuilder, pos: Vector3, coat: Color, pants: Color) -> void:
	f.box(pos + Vector3(0, 0.23, 0), Vector3(0.26, 0.46, 0.16), pants, 0.0, 0.0)
	f.box(pos + Vector3(0, 0.72, 0), Vector3(0.34, 0.52, 0.2), coat, 0.0, 0.05)
	f.prism(pos + Vector3(0, 1.1, 0), 0.12, 0.2, 8, Color("e8b894"), 0.0, Color("3a2a20"))
