class_name ArtLogic
extends RefCounted
## Lógica pura da arte do prédio (sem nós nem autoloads, para poder ser testada por script).

## Arte da fase: a da própria fase ou, se faltar, a mais alta anterior. {} se nada existe.
static func pick_stage(stages: Dictionary, stage: int, has_image: Callable) -> Dictionary:
	for s in range(stage, -1, -1):
		var e: Dictionary = stages.get(str(s), {})
		if not e.is_empty() and bool(has_image.call(str(e.get("image", "")))):
			return e
	return {}

## Setor sob o ponto normalizado (0..1 da imagem): vence o de maior z entre os liberados.
static func pick_in(entry: Dictionary, p: Vector2, open: Dictionary) -> String:
	var best := ""
	var best_z := -1000000
	var secs: Dictionary = entry.get("sectors", {})
	for id in secs:
		if not bool(open.get(id, false)):
			continue
		var poly := PackedVector2Array()
		for pt in secs[id].get("poly", []):
			poly.append(Vector2(float(pt[0]), float(pt[1])))
		if poly.size() >= 3 and Geometry2D.is_point_in_polygon(p, poly):
			var z := int(secs[id].get("z", 0))
			if z > best_z:
				best_z = z
				best = str(id)
	return best

static func load_stages(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	return (data as Dictionary).get("stages", {}) if typeof(data) == TYPE_DICTIONARY else {}
