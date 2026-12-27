class_name TechDataLoader
extends RefCounted
## Lê data/tech/techs.json. Único ponto que toca em arquivo para o catálogo de tecnologias.

const PATH := "res://data/tech/techs.json"

static func load_catalog(path: String = PATH) -> TechCatalog:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		var bad := TechCatalog.new()
		bad.errors.append("arquivo não encontrado: " + path)
		return bad
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		var bad2 := TechCatalog.new()
		bad2.errors.append("JSON inválido: " + path)
		return bad2
	return TechCatalog.parse(data)
