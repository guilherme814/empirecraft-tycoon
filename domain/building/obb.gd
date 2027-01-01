class_name Obb
extends RefCounted
## Retângulo girado (caixa orientada) no plano do piso, em metros. Domínio puro.
## Convenção igual à da cena: girar `a` graus em torno de Y leva o eixo local x para (cos a, −sin a) e o eixo local z
## para (sin a, cos a) em (x, z) do mundo, ou seja, `Basis(Vector3.UP, a)`.
## Encostar não é sobrepor: só conta quando a invasão passa de EPS.

const EPS := 0.0001

var c: Vector2 = Vector2.ZERO       # centro
var h: Vector2 = Vector2.ZERO       # meia largura (x local) e meia profundidade (z local)
var u: Vector2 = Vector2.RIGHT      # eixo x local, no mundo
var v: Vector2 = Vector2.DOWN       # eixo z local, no mundo
var aabb: Rect2 = Rect2()           # retângulo alinhado que contém a caixa
var aligned: bool = true            # girada em múltiplo de 90°: a caixa é o próprio `aabb`

static func make(center: Vector2, size: Vector2, angle_deg: float) -> Obb:
	var o := Obb.new()
	o.c = center
	o.h = size * 0.5
	var a := deg_to_rad(angle_deg)
	o.u = Vector2(cos(a), -sin(a))
	o.v = Vector2(sin(a), cos(a))
	o.aligned = is_zero_approx(fposmod(angle_deg, 90.0)) or is_equal_approx(fposmod(angle_deg, 90.0), 90.0)
	if o.aligned:
		# 90° troca largura e profundidade; os eixos viram múltiplos exatos de 1 (evita ruído de ponto flutuante)
		var q := posmod(roundi(angle_deg / 90.0), 4)
		o.u = [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)][q]
		o.v = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][q]
	var ex := absf(o.u.x) * o.h.x + absf(o.v.x) * o.h.y
	var ez := absf(o.u.y) * o.h.x + absf(o.v.y) * o.h.y
	o.aabb = Rect2(center.x - ex, center.y - ez, ex * 2.0, ez * 2.0)
	return o

static func from_rect(r: Rect2) -> Obb:
	return make(r.position + r.size * 0.5, r.size, 0.0)

func has_point(p: Vector2) -> bool:
	if aligned:
		return aabb.has_point(p)
	var d := p - c
	return absf(d.dot(u)) <= h.x and absf(d.dot(v)) <= h.y

## Os dois se sobrepõem de verdade (encostar não conta).
func overlaps(o: Obb) -> bool:
	if not aabb.intersects(o.aabb, false):
		return false
	if aligned and o.aligned:
		return true
	var d := o.c - c
	for n in [u, v, o.u, o.v]:
		var r1 := h.x * absf(n.dot(u)) + h.y * absf(n.dot(v))
		var r2 := o.h.x * absf(n.dot(o.u)) + o.h.y * absf(n.dot(o.v))
		if absf(n.dot(d)) >= r1 + r2 - EPS:
			return false
	return true

func overlaps_rect(r: Rect2) -> bool:
	if not aabb.intersects(r, false):
		return false
	return aligned or overlaps(from_rect(r))

## Todos os cantos dentro de `r` (para um retângulo alinhado, basta o `aabb` caber).
func inside(r: Rect2) -> bool:
	return r.encloses(aabb)

## Trecho (t0, t1) de uma reta `o + d·t` que passa dentro da caixa; t0 > t1 quando a reta não a toca.
func line_span(o: Vector2, d: Vector2) -> Vector2:
	var po := o - c
	var lo := Vector2(po.dot(u), po.dot(v))
	var ld := Vector2(d.dot(u), d.dot(v))
	var t0 := -INF
	var t1 := INF
	for i in 2:
		var p: float = lo[i]
		var q: float = ld[i]
		var hh: float = h[i]
		if is_zero_approx(q):
			if absf(p) > hh:
				return Vector2(1.0, -1.0)
			continue
		var a := (-hh - p) / q
		var b := (hh - p) / q
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	return Vector2(t0, t1)
