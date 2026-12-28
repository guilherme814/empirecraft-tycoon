class_name ProductDataLoader
extends RefCounted
## Lê data/product/smartphone_components.json. Único ponto que toca em arquivo para o catálogo de smartphones.

const PATH := "res://data/product/smartphone_components.json"

static func load_catalog(techs: TechCatalog, path: String = PATH) -> SmartphoneCatalog:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		var bad := SmartphoneCatalog.new()
		bad.errors.append("arquivo não encontrado: " + path)
		return bad
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		var bad2 := SmartphoneCatalog.new()
		bad2.errors.append("JSON inválido: " + path)
		return bad2
	return SmartphoneCatalog.parse(data, techs)
