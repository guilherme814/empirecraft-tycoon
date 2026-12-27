class_name LogoPainter
extends RefCounted
## Desenha os 24 logotipos da biblioteca (BrandCatalog.LOGOS) por código: marcas geométricas originais, numa grade de 100 x 100.
## Uma única cor da marca, com variações de tom nos detalhes. `paint` ajusta a grade ao retângulo pedido.

class Ctx extends RefCounted:
	var ci: CanvasItem
	var o: Vector2
	var s: float
	func _init(c: CanvasItem, origin: Vector2, scale: float) -> void:
		ci = c
		o = origin
		s = scale
	func p(x: float, y: float) -> Vector2:
		return o + Vector2(x, y) * s
	func poly(pts: Array, c: Color) -> void:
		var arr := PackedVector2Array()
		for q in pts:
			arr.append(p(q.x, q.y))
		if arr.size() >= 3:
			ci.draw_colored_polygon(arr, c)
	func outline(pts: Array, w: float, c: Color, closed: bool = true) -> void:
		var arr := PackedVector2Array()
		for q in pts:
			arr.append(p(q.x, q.y))
		if closed and arr.size() > 0:
			arr.append(arr[0])
		if arr.size() >= 2:
			ci.draw_polyline(arr, c, maxf(1.0, w * s), true)
	func rect(x: float, y: float, w: float, h: float, c: Color) -> void:
		ci.draw_rect(Rect2(p(x, y), Vector2(w, h) * s), c)
	func disc(c: Vector2, r: float, col: Color) -> void:
		ci.draw_circle(p(c.x, c.y), r * s, col)
	func ring(c: Vector2, r: float, w: float, col: Color) -> void:
		ci.draw_arc(p(c.x, c.y), r * s, 0.0, TAU, 48, col, maxf(1.0, w * s), true)
	func line(a: Vector2, b: Vector2, w: float, col: Color) -> void:
		ci.draw_line(p(a.x, a.y), p(b.x, b.y), col, maxf(1.0, w * s), true)

static func has_logo(id: String) -> bool:
	return BrandCatalog.has_logo(id)

static func _reg(n: int, c: Vector2, r: float, rot_deg: float = 0.0) -> Array:
	var out: Array = []
	for k in n:
		var a := deg_to_rad(rot_deg + 360.0 * float(k) / float(n))
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out

static func paint(ci: CanvasItem, id: String, area: Rect2, col: Color) -> void:
	var s := minf(area.size.x, area.size.y) / 100.0
	var o := area.position + (area.size - Vector2(100, 100) * s) * 0.5
	var f := Ctx.new(ci, o, s)
	var light := col.lightened(0.38)
	var dark := col.darkened(0.38)
	var soft := Color(col.r, col.g, col.b, 0.42)
	match id:
		"tech_cube":
			var hx := _reg(6, Vector2(50, 50), 42.0, -90.0)
			var c := Vector2(50, 50)
			for q in [[c, hx[5], hx[0], hx[1], light], [c, hx[3], hx[4], hx[5], col], [c, hx[1], hx[2], hx[3], dark]]:
				var cen: Vector2 = (q[0] + q[1] + q[2] + q[3]) / 4.0
				var pts: Array = []
				for i in 4:
					pts.append(cen + ((q[i] as Vector2) - cen) * 0.94)
				f.poly(pts, q[4])
		"tech_node":
			var sats := [Vector2(20, 74), Vector2(80, 74), Vector2(50, 14)]
			for sp in sats:
				f.line(Vector2(50, 52), sp, 5.0, soft)
			for sp in sats:
				f.disc(sp, 10.0, light)
			f.disc(Vector2(50, 52), 16.0, col)
		"tech_orbit":
			var ell: Array = []
			for k in 41:
				var a := TAU * float(k) / 40.0
				var v := Vector2(cos(a) * 44.0, sin(a) * 17.0).rotated(deg_to_rad(-28.0))
				ell.append(Vector2(50, 50) + v)
			f.outline(ell, 5.0, light, false)
			f.disc(Vector2(50, 50), 16.0, col)
			f.disc(Vector2(50, 50) + Vector2(44.0, 0.0).rotated(deg_to_rad(-28.0)) * 0.98, 7.0, dark.lightened(0.3))
		"tech_hex":
			f.outline(_reg(6, Vector2(50, 50), 42.0, -90.0), 7.0, col)
			f.poly(_reg(6, Vector2(50, 50), 22.0, -90.0), light)
		"el_bolt":
			f.poly([Vector2(60, 6), Vector2(24, 54), Vector2(46, 54), Vector2(38, 94), Vector2(78, 40), Vector2(55, 40)], col)
		"el_wave":
			for row in 3:
				var pts: Array = []
				for k in 25:
					var x := 8.0 + 84.0 * float(k) / 24.0
					pts.append(Vector2(x, 28.0 + 22.0 * float(row) + 8.0 * sin(float(k) / 24.0 * TAU * 1.5 + float(row) * 0.7)))
				f.outline(pts, 6.5, col if row == 1 else (light if row == 0 else soft), false)
		"el_plug":
			f.rect(36, 14, 8, 24, light)
			f.rect(56, 14, 8, 24, light)
			f.poly([Vector2(26, 38), Vector2(74, 38), Vector2(74, 56), Vector2(62, 70), Vector2(38, 70), Vector2(26, 56)], col)
			f.rect(45, 70, 10, 22, soft)
		"el_screen":
			f.outline([Vector2(10, 16), Vector2(90, 16), Vector2(90, 68), Vector2(10, 68)], 7.0, col)
			f.rect(42, 70, 16, 10, col)
			f.rect(28, 80, 44, 7, col)
			f.poly([Vector2(42, 30), Vector2(42, 54), Vector2(64, 42)], light)
		"hw_chip":
			for i in 4:
				var q := 32.0 + 12.0 * float(i)
				f.rect(q - 2.5, 8, 5, 16, light)
				f.rect(q - 2.5, 76, 5, 16, light)
				f.rect(8, q - 2.5, 16, 5, light)
				f.rect(76, q - 2.5, 16, 5, light)
			f.rect(22, 22, 56, 56, col)
			f.rect(36, 36, 28, 28, dark)
			f.rect(44, 44, 12, 12, light)
		"hw_gear":
			var gp: Array = []
			for k in 8:
				var a0 := deg_to_rad(45.0 * float(k))
				for d in [[-15.0, 30.0], [-9.0, 42.0], [9.0, 42.0], [15.0, 30.0]]:
					var a := a0 + deg_to_rad(float(d[0]))
					gp.append(Vector2(50, 50) + Vector2(cos(a), sin(a)) * float(d[1]))
			f.outline(gp, 6.0, col)
			f.ring(Vector2(50, 50), 13.0, 7.0, light)
		"hw_grid":
			for r in 3:
				for c in 3:
					var on := (r + c) % 2 == 0
					f.rect(12.0 + 28.0 * float(c), 12.0 + 28.0 * float(r), 24, 24, col if on else soft)
		"hw_core":
			f.outline(_reg(4, Vector2(50, 50), 44.0, -90.0), 6.0, col)
			f.poly(_reg(4, Vector2(50, 50), 28.0, -90.0), soft)
			f.poly(_reg(4, Vector2(50, 50), 13.0, -90.0), light)
		"sw_code":
			f.outline([Vector2(34, 22), Vector2(10, 50), Vector2(34, 78)], 9.0, col, false)
			f.outline([Vector2(66, 22), Vector2(90, 50), Vector2(66, 78)], 9.0, col, false)
			f.line(Vector2(57, 18), Vector2(43, 82), 7.0, light)
		"sw_cloud":
			f.disc(Vector2(34, 58), 18.0, col)
			f.disc(Vector2(54, 44), 24.0, col)
			f.disc(Vector2(74, 60), 16.0, col)
			f.rect(34, 56, 40, 20, col)
			f.rect(20, 62, 70, 14, col)
			f.disc(Vector2(54, 44), 9.0, light)
		"sw_layers":
			f.poly([Vector2(50, 12), Vector2(90, 32), Vector2(50, 52), Vector2(10, 32)], col)
			f.outline([Vector2(10, 50), Vector2(50, 70), Vector2(90, 50)], 7.0, light, false)
			f.outline([Vector2(10, 68), Vector2(50, 88), Vector2(90, 68)], 7.0, soft, false)
		"sw_pixel":
			var pat := ["1101", "1011", "0111", "1110"]
			for r in 4:
				for c in 4:
					if String(pat[r])[c] == "1":
						f.rect(8.0 + 22.0 * float(c), 8.0 + 22.0 * float(r), 18, 18, col if (r + c) % 2 == 0 else light)
		"ai_neural":
			var xs := [18.0, 50.0, 82.0]
			var layers := [[26.0, 50.0, 74.0], [18.0, 39.0, 61.0, 82.0], [26.0, 50.0, 74.0]]
			for li in 2:
				for ya in layers[li]:
					for yb in layers[li + 1]:
						f.line(Vector2(xs[li], ya), Vector2(xs[li + 1], yb), 1.8, soft)
			for li in 3:
				for ya in layers[li]:
					f.disc(Vector2(xs[li], ya), 7.0, light if li == 1 else col)
		"ai_spark":
			var star := func(c: Vector2, ro: float, ri: float) -> Array:
				var pts: Array = []
				for k in 8:
					var a := deg_to_rad(45.0 * float(k))
					pts.append(c + Vector2(cos(a), sin(a)) * (ro if k % 2 == 0 else ri))
				return pts
			f.poly(star.call(Vector2(44, 54), 40.0, 9.0), col)
			f.poly(star.call(Vector2(78, 22), 15.0, 4.0), light)
			f.poly(star.call(Vector2(80, 80), 10.0, 3.0), light)
		"ai_eye":
			var up: Array = []
			var lo: Array = []
			for k in 25:
				var x := 6.0 + 88.0 * float(k) / 24.0
				var y := 30.0 * sin(PI * float(k) / 24.0)
				up.append(Vector2(x, 50.0 - y))
				lo.append(Vector2(x, 50.0 + y))
			lo.reverse()
			up.append_array(lo)
			f.outline(up, 6.5, col)
			f.ring(Vector2(50, 50), 16.0, 6.0, light)
			f.disc(Vector2(50, 50), 7.0, col)
		"ai_loop":
			f.ring(Vector2(33, 50), 22.0, 8.0, col)
			f.ring(Vector2(67, 50), 22.0, 8.0, light)
		"in_factory":
			f.rect(14, 22, 10, 28, dark)
			f.rect(38, 22, 10, 28, dark)
			f.disc(Vector2(21, 14), 5.0, soft)
			f.disc(Vector2(30, 8), 3.5, soft)
			f.poly([Vector2(8, 90), Vector2(8, 50), Vector2(32, 66), Vector2(32, 50), Vector2(56, 66), Vector2(56, 50), Vector2(80, 66), Vector2(80, 90)], col)
			f.rect(80, 40, 12, 50, light)
		"in_crane":
			f.outline([Vector2(28, 92), Vector2(40, 22), Vector2(52, 92)], 5.0, col, false)
			f.line(Vector2(31, 66), Vector2(49, 66), 3.5, soft)
			f.line(Vector2(35, 44), Vector2(45, 44), 3.5, soft)
			f.rect(10, 16, 78, 8, light)
			f.rect(8, 24, 14, 12, col)
			f.line(Vector2(78, 24), Vector2(78, 56), 3.0, light)
			f.rect(70, 56, 16, 12, col)
		"in_shield":
			f.outline([Vector2(50, 8), Vector2(86, 22), Vector2(86, 50), Vector2(50, 92), Vector2(14, 50), Vector2(14, 22)], 7.0, col)
			f.outline([Vector2(33, 48), Vector2(46, 62), Vector2(68, 36)], 7.0, light, false)
		"in_nut":
			f.poly(_reg(6, Vector2(50, 50), 42.0, -90.0), soft)
			f.outline(_reg(6, Vector2(50, 50), 42.0, -90.0), 6.0, col)
			f.ring(Vector2(50, 50), 17.0, 8.0, light)
		_:
			f.rect(20, 20, 60, 60, soft)
