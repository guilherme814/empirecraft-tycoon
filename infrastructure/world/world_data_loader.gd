class_name WorldDataLoader
extends RefCounted
## Lê data/world/countries.json. Único ponto que toca em arquivo para o catálogo de países.

const PATH := "res://data/world/countries.json"

static func load_catalog(path: String = PATH) -> CountryCatalog:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		var bad := CountryCatalog.new()
		bad.errors.append("arquivo não encontrado: " + path)
		return bad
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		var bad2 := CountryCatalog.new()
		bad2.errors.append("JSON inválido: " + path)
		return bad2
	return CountryCatalog.parse(data)
