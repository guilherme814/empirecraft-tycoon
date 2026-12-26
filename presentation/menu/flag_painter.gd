class_name FlagPainter
extends RefCounted
## Bandeiras nacionais desenhadas por código (formas vetoriais originais, sem imagens de terceiros), com os detalhes de cada uma:
## 13 listras e 50 estrelas dos EUA, estrelas da China, globo e 27 estrelas do Brasil, folha do Canadá, trigramas da Coreia, etc.
## Tudo numa grade de 30 x 20 unidades (proporção 3:2); `paint` ajusta a grade ao retângulo pedido.
## Cores e proporções seguem as descrições oficiais públicas de cada bandeira.

const W := 30.0
const H := 20.0
const CODES := ["US", "CA", "BR", "CL", "DE", "GB", "FR", "IE", "JP", "KR", "SG", "IN", "AU", "ZA", "CN"]

const WHITE := Color(1, 1, 1)
const BLACK := Color(0.05, 0.05, 0.05)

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
	func rect(x: float, y: float, w: float, h: float, col: Color) -> void:
		ci.draw_rect(Rect2(p(x, y), Vector2(w, h) * s), col)
	func poly(pts: Variant, col: Color) -> void:
		var arr := PackedVector2Array()
		for q in pts:
			arr.append(p(q.x, q.y))
		if arr.size() >= 3:
			ci.draw_colored_polygon(arr, col)
	## Desenha o polígono recortado ao retângulo `box` (em unidades da grade).
	func clipped(pts: Array, col: Color, box: Rect2) -> void:
		var a := PackedVector2Array(pts)
		var b := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
		for part in Geometry2D.intersect_polygons(a, b):
			poly(part, col)
	func band(a: Vector2, b: Vector2, w: float, col: Color, box: Rect2) -> void:
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x) * w * 0.5
		var a2 := a - d * w
		var b2 := b + d * w
		clipped([a2 + n, b2 + n, b2 - n, a2 - n], col, box)
	func circle(c: Vector2, r: float, col: Color) -> void:
		ci.draw_circle(p(c.x, c.y), r * s, col)
	func ring(c: Vector2, r: float, w: float, col: Color) -> void:
		ci.draw_arc(p(c.x, c.y), r * s, 0.0, TAU, 56, col, maxf(1.0, w * s), true)
	func line(a: Vector2, b: Vector2, w: float, col: Color) -> void:
		ci.draw_line(p(a.x, a.y), p(b.x, b.y), col, maxf(1.0, w * s), true)
	func star(c: Vector2, r: float, rot: float, col: Color, n: int = 5) -> void:
		poly(FlagPainter.star_points(c, maxf(r, 0.9 / s), rot, n), col)
	func rrect(c: Vector2, w: float, h: float, ang: float, col: Color) -> void:
		var pts: Array = []
		for k in [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]:
			pts.append(c + (k * 0.5).rotated(ang))
		poly(pts, col)

# ------------------------------------------------------------------ geometria testável

static func has_flag(code: String) -> bool:
	return CODES.has(code)

static func star_points(c: Vector2, r: float, rot: float, n: int = 5) -> Array:
	var ratio := 0.382 if n == 5 else 0.5
	var pts: Array = []
	for k in n * 2:
		var rr := r if k % 2 == 0 else r * ratio
		var a := rot + PI * float(k) / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts

## Cantão dos EUA: 7 listras de altura e 40% da largura.
static func us_canton() -> Rect2:
	return Rect2(0.0, 0.0, W * 0.4, H * 7.0 / 13.0)

## 50 estrelas em 9 fileiras alternadas de 6 e 5.
static func us_stars() -> PackedVector2Array:
	var cn := us_canton()
	var out := PackedVector2Array()
	for i in 9:
		var y := cn.size.y * float(i + 1) / 10.0
		if i % 2 == 0:
			for j in 6:
				out.append(Vector2(cn.size.x * float(1 + 2 * j) / 12.0, y))
		else:
			for j in 5:
				out.append(Vector2(cn.size.x * float(2 + 2 * j) / 12.0, y))
	return out

## 27 estrelas dentro do globo (raio unitário), distribuição em espiral.
static func brazil_stars() -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 27:
		var r := 0.9 * sqrt((float(k) + 0.5) / 27.0)
		var a := float(k) * 2.399963
		out.append(Vector2(cos(a), sin(a)) * r)
	return out

## Trigramas da Coreia do Sul: true = barra inteira, false = barra partida (de cima para baixo).
static func korea_trigrams() -> Dictionary:
	return {"geon": [true, true, true], "gon": [false, false, false], "gam": [false, true, false], "ri": [true, false, true]}

# ------------------------------------------------------------------ pintura

## Desenha a bandeira `code` dentro de `area` (grade 3:2 centralizada). Código desconhecido vira um quadro cinza.
static func paint(ci: CanvasItem, code: String, area: Rect2) -> void:
	var s := minf(area.size.x / W, area.size.y / H)
	var o := area.position + (area.size - Vector2(W, H) * s) * 0.5
	var f := Ctx.new(ci, o, s)
	match code:
		"US": _us(f)
		"CN": _cn(f)
		"BR": _br(f)
		"CA": _ca(f)
		"CL": _cl(f)
		"DE": _de(f)
		"GB": _jack(f, Rect2(0, 0, W, H))
		"FR": _tri_v(f, Color("#0055A4"), WHITE, Color("#EF4135"))
		"IE": _tri_v(f, Color("#169B62"), WHITE, Color("#FF883E"))
		"JP": _jp(f)
		"KR": _kr(f)
		"SG": _sg(f)
		"IN": _in(f)
		"AU": _au(f)
		"ZA": _za(f)
		_:
			f.rect(0, 0, W, H, Color(0.35, 0.40, 0.42))

static func _tri_v(f: Ctx, a: Color, b: Color, c: Color) -> void:
	f.rect(0, 0, W / 3.0 + 0.05, H, a)
	f.rect(W / 3.0, 0, W / 3.0 + 0.05, H, b)
	f.rect(W * 2.0 / 3.0, 0, W / 3.0, H, c)

static func _de(f: Ctx) -> void:
	f.rect(0, 0, W, H / 3.0 + 0.05, BLACK)
	f.rect(0, H / 3.0, W, H / 3.0 + 0.05, Color("#DD0000"))
	f.rect(0, H * 2.0 / 3.0, W, H / 3.0, Color("#FFCE00"))

static func _us(f: Ctx) -> void:
	var red := Color("#B22234")
	for i in 13:
		f.rect(0, H * float(i) / 13.0, W, H / 13.0 + 0.04, red if i % 2 == 0 else WHITE)
	var cn := us_canton()
	f.rect(cn.position.x, cn.position.y, cn.size.x, cn.size.y, Color("#3C3B6E"))
	for st in us_stars():
		f.star(st, 0.62, -PI / 2.0, WHITE)

static func _cn(f: Ctx) -> void:
	f.rect(0, 0, W, H, Color("#DE2910"))
	var yel := Color("#FFDE00")
	var big := Vector2(5, 5)
	f.star(big, 3.0, -PI / 2.0, yel)
	for c in [Vector2(10, 2), Vector2(12, 4), Vector2(12, 7), Vector2(10, 9)]:
		f.star(c, 1.0, (big - c).angle(), yel)

static func _br(f: Ctx) -> void:
	f.rect(0, 0, W, H, Color("#009B3A"))
	f.poly([Vector2(2.55, 10), Vector2(15, 2.4), Vector2(27.45, 10), Vector2(15, 17.6)], Color("#FEDF00"))
	var c := Vector2(15, 10)
	var rg := 5.0
	f.circle(c, rg, Color("#002776"))
	for st in brazil_stars():
		f.circle(c + st * rg, 0.30, WHITE)
	# faixa branca "Ordem e Progresso": arco que sobe da esquerda para a direita, recortado ao globo
	var upper: Array = []
	var lower: Array = []
	for k in 25:
		var t := -1.0 + 2.0 * float(k) / 24.0
		var x := c.x + 5.4 * t
		var y := c.y + 0.8 - 2.2 * t + 1.0 * t * t
		upper.append(Vector2(x, y - 0.55))
		lower.append(Vector2(x, y + 0.55))
	lower.reverse()
	upper.append_array(lower)
	var disc: Array = []
	for k in 64:
		var a := TAU * float(k) / 64.0
		disc.append(c + Vector2(cos(a), sin(a)) * rg)
	for part in Geometry2D.intersect_polygons(PackedVector2Array(upper), PackedVector2Array(disc)):
		f.poly(part, WHITE)

static func _maple_leaf() -> Array:
	var raw := [Vector2(0, -1), Vector2(0.2, -0.6), Vector2(0.45, -0.7), Vector2(0.38, -0.25), Vector2(0.8, -0.45), Vector2(0.7, -0.05),
		Vector2(0.95, 0.0), Vector2(0.62, 0.28), Vector2(0.7, 0.45), Vector2(0.12, 0.38), Vector2(0.1, 0.92), Vector2(-0.1, 0.92),
		Vector2(-0.12, 0.38), Vector2(-0.7, 0.45), Vector2(-0.62, 0.28), Vector2(-0.95, 0.0), Vector2(-0.7, -0.05), Vector2(-0.8, -0.45),
		Vector2(-0.38, -0.25), Vector2(-0.45, -0.7), Vector2(-0.2, -0.6)]
	return raw

static func _ca(f: Ctx) -> void:
	var red := Color("#D52B1E")
	f.rect(0, 0, W, H, WHITE)
	f.rect(0, 0, 7.5, H, red)
	f.rect(22.5, 0, 7.5, H, red)
	var pts: Array = []
	for q in _maple_leaf():
		pts.append(Vector2(15.0 + q.x * 5.2, 10.0 + q.y * 5.6))
	f.poly(pts, red)

static func _cl(f: Ctx) -> void:
	f.rect(0, 0, W, H / 2.0, WHITE)
	f.rect(0, H / 2.0, W, H / 2.0, Color("#D52B1E"))
	f.rect(0, 0, H / 2.0, H / 2.0, Color("#0039A6"))
	f.star(Vector2(5, 5), 3.0, -PI / 2.0, WHITE)

static func _jp(f: Ctx) -> void:
	f.rect(0, 0, W, H, WHITE)
	f.circle(Vector2(15, 10), 6.0, Color("#BC002D"))

## Union Jack dentro de `r` (também usada como cantão da Austrália).
static func _jack(f: Ctx, r: Rect2) -> void:
	var blue := Color("#012169")
	var red := Color("#C8102E")
	var c := r.get_center()
	var h := r.size.y
	f.rect(r.position.x, r.position.y, r.size.x, r.size.y, blue)
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	f.band(corners[0], corners[2], h * 0.2, WHITE, r)
	f.band(corners[1], corners[3], h * 0.2, WHITE, r)
	# diagonais vermelhas deslocadas (contra-mudança): cada braço fica de um lado do eixo
	var signs := [-1.0, 1.0, -1.0, 1.0]
	for i in 4:
		var d: Vector2 = (corners[i] - c).normalized()
		var sh: Vector2 = Vector2(-d.y, d.x) * float(signs[i]) * h * 0.045
		f.band(c + sh, corners[i] + sh, h * 0.07, red, r)
	# cruz de São Jorge
	f.rect(r.position.x, c.y - h / 6.0, r.size.x, h / 3.0, WHITE)
	f.rect(c.x - h / 6.0, r.position.y, h / 3.0, r.size.y, WHITE)
	f.rect(r.position.x, c.y - h * 0.1, r.size.x, h * 0.2, red)
	f.rect(c.x - h * 0.1, r.position.y, h * 0.2, r.size.y, red)

static func _au(f: Ctx) -> void:
	f.rect(0, 0, W, H, Color("#012169"))
	_jack(f, Rect2(0, 0, W / 2.0, H / 2.0))
	f.star(Vector2(7.5, 15.0), 2.9, -PI / 2.0, WHITE, 7)
	for c in [Vector2(22.5, 3.2), Vector2(26.6, 8.0), Vector2(22.5, 16.4), Vector2(18.4, 10.6)]:
		f.star(c, 1.25, -PI / 2.0, WHITE, 7)
	f.star(Vector2(24.6, 12.0), 0.7, -PI / 2.0, WHITE, 5)

static func _sg(f: Ctx) -> void:
	f.rect(0, 0, W, H / 2.0, Color("#EF3340"))
	f.rect(0, H / 2.0, W, H / 2.0, WHITE)
	f.circle(Vector2(5.6, 5.0), 3.4, WHITE)
	f.circle(Vector2(6.8, 5.0), 3.0, Color("#EF3340"))
	for k in 5:
		var a := -PI / 2.0 + TAU * float(k) / 5.0
		f.star(Vector2(10.2, 5.0) + Vector2(cos(a), sin(a)) * 1.9, 0.72, a, WHITE)

static func _in(f: Ctx) -> void:
	f.rect(0, 0, W, H / 3.0 + 0.05, Color("#FF9933"))
	f.rect(0, H / 3.0, W, H / 3.0 + 0.05, WHITE)
	f.rect(0, H * 2.0 / 3.0, W, H / 3.0, Color("#138808"))
	var navy := Color("#000080")
	var c := Vector2(15, 10)
	f.ring(c, 2.5, 0.28, navy)
	f.circle(c, 0.45, navy)
	for k in 24:
		var a := TAU * float(k) / 24.0
		f.line(c, c + Vector2(cos(a), sin(a)) * 2.4, 0.13, navy)

static func _kr(f: Ctx) -> void:
	f.rect(0, 0, W, H, WHITE)
	var c := Vector2(15, 10)
	var red := Color("#CD2E3A")
	var blue := Color("#0047A0")
	var rot := -atan2(2.0, 3.0)   # o taegeuk gira ~33,7 graus
	# metades vermelha (cima) e azul (baixo) e os dois círculos menores, no referencial girado
	var up: Array = []
	var dn: Array = []
	for k in 33:
		var a := PI * float(k) / 32.0
		up.append(c + Vector2(-cos(a), -sin(a)).rotated(rot) * 5.0)
		dn.append(c + Vector2(cos(a), sin(a)).rotated(rot) * 5.0)
	f.poly(up, red)
	f.poly(dn, blue)
	f.circle(c + Vector2(-2.5, 0).rotated(rot), 2.5, red)
	f.circle(c + Vector2(2.5, 0).rotated(rot), 2.5, blue)
	# trigramas nos quatro cantos, com as barras perpendiculares à linha até o centro
	var ang := atan2(6.7, 10.0)
	var tri := korea_trigrams()
	var layout := [[Vector2(-1, -1), "geon"], [Vector2(1, -1), "gam"], [Vector2(-1, 1), "ri"], [Vector2(1, 1), "gon"]]
	for e in layout:
		var sgn: Vector2 = e[0]
		var center := c + Vector2(sgn.x * 10.0, sgn.y * 6.7)
		var along := ang if sgn.x * sgn.y > 0.0 else -ang
		var bar_ang := along + PI / 2.0
		var stack := Vector2(cos(along), sin(along))
		for i in 3:
			var off := stack * (float(i) - 1.0) * 1.05
			var solid: bool = tri[e[1]][i]
			if solid:
				f.rrect(center + off, 3.7, 0.62, bar_ang, BLACK)
			else:
				for side in [-1.0, 1.0]:
					var shift: Vector2 = Vector2(cos(bar_ang), sin(bar_ang)) * float(side) * 1.0
					f.rrect(center + off + shift, 1.55, 0.62, bar_ang, BLACK)

static func _za(f: Ctx) -> void:
	var box := Rect2(0, 0, W, H)
	f.rect(0, 0, W, H / 2.0, Color("#E03C31"))
	f.rect(0, H / 2.0, W, H / 2.0, Color("#001489"))
	var c := Vector2(11.0, 10.0)
	var ends := [Vector2(0, 0), Vector2(0, H), Vector2(W, 10)]
	# "Y" deitado: três braços saindo da junção (a ponta de dentro é reta, a de fora passa da borda e é recortada)
	for layer in [[5.6, WHITE], [3.2, Color("#007749")]]:
		var w: float = layer[0]
		for e in ends:
			var d: Vector2 = (e - c).normalized()
			var n := Vector2(-d.y, d.x) * w * 0.5
			var far: Vector2 = e + d * w
			f.clipped([c + n, far + n, far - n, c - n], layer[1], box)
		f.circle(c, w * 0.5, layer[1])
	f.poly([Vector2(0, 4.4), Vector2(0, 15.6), Vector2(5.4, 10)], Color("#FFB81C"))
	f.poly([Vector2(0, 6.0), Vector2(0, 14.0), Vector2(3.3, 10)], BLACK)
