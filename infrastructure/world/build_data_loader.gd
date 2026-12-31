class_name BuildDataLoader
extends RefCounted
## Lê data/building/items.json. Único ponto que toca em arquivo para o catálogo de construção.

const PATH := "res://data/building/items.json"

static func load_catalog(path: String = PATH) -> BuildCatalog:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		var bad := BuildCatalog.new()
		bad.errors.append("arquivo não encontrado: " + path)
		return bad
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		var bad2 := BuildCatalog.new()
		bad2.errors.append("JSON inválido: " + path)
		return bad2
	return BuildCatalog.parse(data)
