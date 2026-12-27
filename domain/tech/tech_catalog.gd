class_name TechCatalog
extends RefCounted
## Catálogo de tecnologias por categoria, cada uma com o ANO DE REFERÊNCIA em que se torna comum no jogo.
## Domínio puro: recebe o Dictionary já lido (quem lê o arquivo é infrastructure/world/tech_data_loader.gd).
## Os anos são referências de jogo, não dados oficiais (o aviso vem do próprio arquivo).

const SUPPORTED_SCHEMA := 1
const YEAR_MIN := 2000
const YEAR_MAX := 2100

var errors: Array[String] = []
var data_status: String = ""
var notice: String = ""
var categories: Array = []     # [{id,label,icon}]
var _techs: Array = []         # [{id,name,category,year,requires}]
var _by_id: Dictionary = {}

static func parse(d: Dictionary) -> TechCatalog:
	var c := TechCatalog.new()
	if int(d.get("schema_version", 0)) != SUPPORTED_SCHEMA:
		c.errors.append("esquema de tecnologias não suportado: %s" % str(d.get("schema_version", "ausente")))
		return c
	c.data_status = String(d.get("data_status", ""))
	c.notice = String(d.get("notice", ""))
	c.categories = d.get("categories", [])
	c._techs = d.get("techs", [])
	c._validate()
	return c

func is_valid() -> bool:
	return errors.is_empty() and not _techs.is_empty()

func all_techs() -> Array:
	return _techs

func tech(id: String) -> Dictionary:
	return _by_id.get(id, {})

func techs_in(category: String) -> Array:
	var out: Array = []
	for t in _techs:
		if String(t.category) == category:
			out.append(t)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.year) < int(b.year))
	return out

## {available, early, locked} para um ano e uma eficiência de pesquisa (ver TechAvailability).
func counts(current_year: int, efficiency: float, category: String = "") -> Dictionary:
	var r := {"available": 0, "early": 0, "locked": 0}
	for t in _techs:
		if category != "" and String(t.category) != category:
			continue
		r[TechAvailability.status(int(t.year), current_year, efficiency)] += 1
	return r

func _validate() -> void:
	var cat_ids := {}
	for c in categories:
		var cid := String(c.get("id", ""))
		if cid == "" or cat_ids.has(cid):
			errors.append("categoria inválida ou repetida: '%s'" % cid)
		cat_ids[cid] = true
	for t in _techs:
		var id := String(t.get("id", ""))
		if id == "" or _by_id.has(id):
			errors.append("tecnologia sem id ou repetida: '%s'" % id)
			continue
		if not cat_ids.has(String(t.get("category", ""))):
			errors.append("%s: categoria inexistente" % id)
		var y := int(t.get("year", 0))
		if y < YEAR_MIN or y > YEAR_MAX:
			errors.append("%s: ano fora do intervalo (%d)" % [id, y])
		_by_id[id] = t
	for t in _techs:
		for r in t.get("requires", []):
			var req := String(r)
			if req == String(t.get("id", "")) or not _by_id.has(req):
				errors.append("%s: pré-requisito inválido '%s'" % [String(t.get("id", "")), req])
			elif int(_by_id[req].year) > int(t.year):
				errors.append("%s: exige '%s', que é mais recente" % [String(t.get("id", "")), req])
