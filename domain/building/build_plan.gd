class_name BuildPlan
extends RefCounted
## Planta construível por andar, em metros: limites do piso e obstáculos fixos. Domínio puro.
## Quem conhece o prédio 3D (cena) preenche a planta; as regras só a consultam.
##   hard = paredes, colunas, pedestais: nada atravessa (nem tapete).
##   soft = móveis fixos e áreas reservadas: bloqueiam móveis, mas não tapetes.
##   walk = áreas funcionais de circulação (corredores): podem receber móveis, mas estreitar a passagem gera aviso
##          (amarelo) ou bloqueio (vermelho) conforme a largura que sobra. Não são colisão física.

var _floors: Dictionary = {}    # andar -> {"bounds", "hard", "soft", "walk"}

func set_floor(floor_id: String, bounds: Rect2) -> void:
	_floors[floor_id] = {"bounds": bounds, "hard": [] as Array[Rect2], "soft": [] as Array[Rect2], "walk": [] as Array[Rect2]}

func has_floor(floor_id: String) -> bool:
	return _floors.has(floor_id)

func floors() -> Array:
	return _floors.keys()

func bounds(floor_id: String) -> Rect2:
	return _floors[floor_id].bounds if _floors.has(floor_id) else Rect2()

func add_hard(floor_id: String, r: Rect2) -> void:
	if _floors.has(floor_id) and r.size.x > 0.0 and r.size.y > 0.0:
		(_floors[floor_id].hard as Array).append(r)

func add_soft(floor_id: String, r: Rect2) -> void:
	if _floors.has(floor_id) and r.size.x > 0.0 and r.size.y > 0.0:
		(_floors[floor_id].soft as Array).append(r)

func add_walk(floor_id: String, r: Rect2) -> void:
	if _floors.has(floor_id) and r.size.x > 0.0 and r.size.y > 0.0:
		(_floors[floor_id].walk as Array).append(r)

func walk(floor_id: String) -> Array:
	return _floors[floor_id].walk if _floors.has(floor_id) else []

func hard(floor_id: String) -> Array:
	return _floors[floor_id].hard if _floors.has(floor_id) else []

func soft(floor_id: String) -> Array:
	return _floors[floor_id].soft if _floors.has(floor_id) else []
