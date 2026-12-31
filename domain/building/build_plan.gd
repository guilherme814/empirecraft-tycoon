class_name BuildPlan
extends RefCounted
## Planta construível por andar, em metros: limites do piso e obstáculos fixos. Domínio puro.
## Quem conhece o prédio 3D (cena) preenche a planta; as regras só a consultam.
##   hard = paredes, colunas, pedestais: nada atravessa (nem tapete).
##   soft = móveis fixos e corredores de circulação: bloqueiam móveis, mas não tapetes.

var _floors: Dictionary = {}    # andar -> {"bounds": Rect2, "hard": Array[Rect2], "soft": Array[Rect2]}

func set_floor(floor_id: String, bounds: Rect2) -> void:
	_floors[floor_id] = {"bounds": bounds, "hard": [] as Array[Rect2], "soft": [] as Array[Rect2]}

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

func hard(floor_id: String) -> Array:
	return _floors[floor_id].hard if _floors.has(floor_id) else []

func soft(floor_id: String) -> Array:
	return _floors[floor_id].soft if _floors.has(floor_id) else []
