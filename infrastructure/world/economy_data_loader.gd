class_name EconomyDataLoader
extends RefCounted
## Carrega parâmetros da economia; a simulação recebe apenas Dictionaries validados.

const MARKET_PATH := "res://data/economy/market.json"
const RIVALS_PATH := "res://data/economy/rivals.json"

static func load_bundle(market_path: String = MARKET_PATH, rivals_path: String = RIVALS_PATH) -> Dictionary:
	var market := _read_json(market_path)
	var rivals := _read_json(rivals_path)
	var errors: Array[String] = []
	if not bool(market.ok):
		errors.append(String(market.error))
	if not bool(rivals.ok):
		errors.append(String(rivals.error))
	if not errors.is_empty():
		return {"ok": false, "errors": errors, "data": {}}
	var md: Dictionary = market.data
	var rd: Dictionary = rivals.data
	if int(md.get("schema_version", 0)) != 1 or int(rd.get("schema_version", 0)) != 1:
		errors.append("Versão de esquema de economia não suportada.")
	var categories: Array = md.get("categories", [])
	var ids := {}
	for c in categories:
		var id := String(c.get("id", ""))
		if id == "" or ids.has(id) or int(c.get("daily_demand", 0)) < 0 or int(c.get("reference_price", 0)) <= 0:
			errors.append("Categoria econômica inválida ou duplicada: " + id)
		ids[id] = true
	var rival_list: Array = rd.get("rivals", [])
	var rival_ids := {}
	for r in rival_list:
		var rid := String(r.get("id", ""))
		if rid == "" or rival_ids.has(rid) or int(r.get("cash", -1)) < 0:
			errors.append("Concorrente inválido ou duplicado: " + rid)
		rival_ids[rid] = true
		var products: Array = r.get("products", [])
		if products.is_empty():
			errors.append(rid + ": concorrente sem produto.")
		for p in products:
			if not ids.has(String(p.get("category", ""))) or int(p.get("price", 0)) <= 0 or int(p.get("unit_cost", -1)) < 0 or int(p.get("capacity", 0)) < 1:
				errors.append(rid + ": produto concorrente inválido.")
	if categories.is_empty() or rival_list.is_empty():
		errors.append("A economia precisa de categorias e concorrentes.")
	if not errors.is_empty():
		return {"ok": false, "errors": errors, "data": {}}
	return {"ok": true, "errors": [], "data": {"settings": md.get("settings", {}),
		"categories": categories, "rivals": rival_list}}

static func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "Arquivo econômico ausente: " + path}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "JSON econômico inválido: " + path}
	return {"ok": true, "data": parsed}
