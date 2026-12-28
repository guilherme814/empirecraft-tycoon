class_name SmartphoneCatalog
extends RefCounted
## Componentes do Smartphone Studio. Cada componente liga a uma tecnologia do catálogo de tecnologias (campo "tech"), que
## define em que ano ele fica disponível (ver TechAvailability). Domínio puro: recebe o Dictionary já lido.
## Os valores de custo, desempenho e consumo são regras de jogo provisórias.

const SUPPORTED_SCHEMA := 1
## Campos numéricos obrigatórios por categoria (garante que o avaliador nunca encontre dado faltando).
const REQUIRED := {
	"soc": ["perf", "power", "heat", "modem", "npu"], "ram": ["gb"], "storage": ["gb", "speed"],
	"display": ["size", "refresh", "power", "quality", "weight", "heat"], "battery": ["mah", "charge_w", "weight", "extra_mm"],
	"camera_main": ["quality", "bump"], "camera_front": ["quality"], "camera_extra": ["bonus", "bump"],
	"connectivity": ["modem", "power"], "audio": ["score"], "sensors": ["score", "power"], "cooling": ["capacity", "extra_mm"],
	"software": ["smooth", "drain", "requires_npu", "ai"], "resistance": ["durability", "extra_mm"],
	"format": ["base_mm", "max_mm", "base_g"], "material": ["weight", "design", "durability", "dissipation"], "finish": ["design"],
}

var errors: Array[String] = []
var notice: String = ""
var categories: Array = []     # [{id,label,multi}]
var _items: Array = []
var _by_id: Dictionary = {}

static func parse(d: Dictionary, techs: TechCatalog) -> SmartphoneCatalog:
	var c := SmartphoneCatalog.new()
	if int(d.get("schema_version", 0)) != SUPPORTED_SCHEMA:
		c.errors.append("esquema de componentes não suportado")
		return c
	c.notice = String(d.get("notice", ""))
	c.categories = d.get("categories", [])
	c._items = d.get("components", [])
	c._validate(techs)
	return c

func is_valid() -> bool:
	return errors.is_empty() and not _items.is_empty()

func component(id: String) -> Dictionary:
	return _by_id.get(id, {})

func in_category(cat: String) -> Array:
	var out: Array = []
	for c in _items:
		if String(c.category) == cat:
			out.append(c)
	return out

func is_multi(cat: String) -> bool:
	for c in categories:
		if String(c.id) == cat:
			return bool(c.get("multi", false))
	return false

func category_ids() -> Array:
	var out: Array = []
	for c in categories:
		out.append(String(c.id))
	return out

func _validate(techs: TechCatalog) -> void:
	var cat_ids := {}
	for c in categories:
		cat_ids[String(c.id)] = true
	for c in _items:
		var id := String(c.get("id", ""))
		if id == "" or _by_id.has(id):
			errors.append("componente sem id ou repetido: '%s'" % id)
			continue
		_by_id[id] = c
		var cat := String(c.get("category", ""))
		if not cat_ids.has(cat):
			errors.append("%s: categoria inexistente '%s'" % [id, cat])
		var t: Variant = c.get("tech", null)
		if t != null and techs != null and techs.tech(String(t)).is_empty():
			errors.append("%s: tecnologia inexistente '%s'" % [id, String(t)])
		if float(c.get("cost", -1.0)) < 0.0:
			errors.append("%s: custo inválido" % id)
		for f in REQUIRED.get(cat, []):
			if not c.has(f):
				errors.append("%s: falta o campo '%s'" % [id, f])
	for cid in cat_ids:
		if in_category(String(cid)).is_empty():
			errors.append("categoria sem componentes: " + String(cid))
