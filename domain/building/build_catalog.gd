class_name BuildCatalog
extends RefCounted
## Catálogo de itens construíveis. Domínio puro: recebe o Dictionary já lido do JSON (quem lê o arquivo é
## infrastructure/world/build_data_loader.gd) e valida o formato. Preços e reembolso são regras provisórias de jogo.

const SUPPORTED_SCHEMA := 1
const FLOORS := ["ground", "upper"]
const FLOOR_LABELS := {"ground": "Térreo", "upper": "1º andar"}
const MAX_CELLS := 40

var errors: Array[String] = []
var notice: String = ""
var data_status: String = ""
var cell_m: float = 0.4
var refund_rate: float = 0.6
var categories: Array = []          # [{id,label,icon}]
var _items: Dictionary = {}         # id -> item normalizado
var _order: Array[String] = []

static func parse(d: Dictionary) -> BuildCatalog:
	var c := BuildCatalog.new()
	if int(d.get("schema_version", 0)) != SUPPORTED_SCHEMA:
		c.errors.append("esquema de dados não suportado: %s" % str(d.get("schema_version", "ausente")))
		return c
	c.notice = String(d.get("notice", ""))
	c.data_status = String(d.get("data_status", ""))
	c.cell_m = float(d.get("cell_m", 0.4))
	c.refund_rate = float(d.get("refund_rate", 0.6))
	c.categories = d.get("categories", [])
	c._load_items(d.get("items", []))
	c._validate()
	return c

func is_valid() -> bool:
	return errors.is_empty() and not _items.is_empty()

func is_provisional() -> bool:
	return data_status != "sourced"

func _load_items(list: Array) -> void:
	for it in list:
		if typeof(it) != TYPE_DICTIONARY:
			errors.append("item inválido (não é um objeto)")
			continue
		var id := String(it.get("id", ""))
		if id == "" or _items.has(id):
			errors.append("item com id vazio ou repetido: '%s'" % id)
			continue
		_items[id] = (it as Dictionary).duplicate(true)
		_order.append(id)

func _validate() -> void:
	if cell_m < 0.1 or cell_m > 2.0:
		errors.append("tamanho da célula fora do intervalo (0,1 a 2 m)")
	if refund_rate < 0.0 or refund_rate > 1.0:
		errors.append("taxa de reembolso fora de 0..1")
	var cats: Array[String] = []
	for k in categories:
		cats.append(String(k.get("id", "")))
	for id in _order:
		var it: Dictionary = _items[id]
		if not cats.has(String(it.get("category", ""))):
			errors.append("%s: categoria desconhecida" % id)
		var sz: Array = it.get("size", [])
		if sz.size() != 2 or int(sz[0]) < 1 or int(sz[1]) < 1 or int(sz[0]) > MAX_CELLS or int(sz[1]) > MAX_CELLS:
			errors.append("%s: tamanho inválido" % id)
		if int(it.get("price", -1)) < 0:
			errors.append("%s: preço inválido" % id)
		var fl: Array = it.get("floors", [])
		if fl.is_empty():
			errors.append("%s: sem andares permitidos" % id)
		for f in fl:
			if not FLOORS.has(String(f)):
				errors.append("%s: andar desconhecido '%s'" % [id, str(f)])
		var parts: Array = it.get("parts", [])
		if parts.is_empty():
			errors.append("%s: sem partes para desenhar" % id)
		var uses_color := false
		for p in parts:
			if String(p.get("spec", "")) == "":
				errors.append("%s: parte sem spec" % id)
			if String(p.get("spec", "")).contains("{c}"):
				uses_color = true
		var cols: Array = it.get("colors", [])
		if uses_color and cols.is_empty():
			errors.append("%s: usa {c} mas não tem cores" % id)
		for col in cols:
			if not _is_hex(String(col)):
				errors.append("%s: cor inválida '%s'" % [id, str(col)])

static func _is_hex(s: String) -> bool:
	return s.length() == 6 and s.is_valid_hex_number(false)

func ids() -> Array[String]:
	return _order.duplicate()

func has_item(id: String) -> bool:
	return _items.has(id)

func item(id: String) -> Dictionary:
	return _items.get(id, {})

func items_in(category: String) -> Array:
	var out: Array = []
	for id in _order:
		if String(_items[id].get("category", "")) == category:
			out.append(_items[id])
	return out

func colors_of(id: String) -> Array:
	return item(id).get("colors", [])

func default_color(id: String) -> String:
	var cols := colors_of(id)
	return String(cols[0]) if not cols.is_empty() else ""

func price_of(id: String) -> int:
	return int(item(id).get("price", 0))

func refund_of(id: String) -> int:
	return int(floor(float(price_of(id)) * refund_rate))
