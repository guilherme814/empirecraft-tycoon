class_name TapSlop
extends RefCounted
## Tolerância de um toque: o dedo pode tremer até esta distância (em unidades lógicas) e ainda é um clique.
## Passou disso, é um arraste: o botão cancela o clique e a rolagem assume.

const DISTANCE: float = 14.0

static func moved(start: Vector2, now: Vector2) -> bool:
	return start.distance_to(now) > DISTANCE
