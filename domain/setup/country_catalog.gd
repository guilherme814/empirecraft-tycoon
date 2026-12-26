class_name CountryCatalog
extends RefCounted
## Catálogo de países, regiões e indicadores da criação de empresa. Domínio puro: recebe o Dictionary já lido do JSON
## (quem lê o arquivo é infrastructure/world/world_data_loader.gd) e valida o formato. Nenhum valor é "hardcoded" na interface.

const SUPPORTED_SCHEMA := 1

var errors: Array[String] = []
var data_status: String = ""
var notice: String = ""
var indicators: Array = []        # [{id,label,icon,kind,min,max,unit?,scale?}]
var continents: Array = []        # [{id,label}]
var scales: Dictionary = {}
var _countries: Array = []        # [{id,name,code,continent,regions:[{id,name,city,values}]}]

static func parse(d: Dictionary) -> CountryCatalog:
	var c := CountryCatalog.new()
	if int(d.get("schema_version", 0)) != SUPPORTED_SCHEMA:
		c.errors.append("esquema de dados não suportado: %s" % str(d.get("schema_version", "ausente")))
		return c
	c.data_status = String(d.get("data_status", ""))
	c.notice = String(d.get("notice", ""))
	c.scales = d.get("scales", {})
	c.indicators = d.get("indicators", [])
	c.continents = d.get("continents", [])
	c._countries = d.get("countries", [])
	c._validate()
	return c

func is_valid() -> bool:
	return errors.is_empty() and not _countries.is_empty()

func is_provisional() -> bool:
	return data_status != "sourced"

func _validate() -> void:
	if indicators.is_empty():
		errors.append("sem indicadores")
	var ind_ids: Array[String] = []
	for i in indicators:
		ind_ids.append(String(i.get("id", "")))
	var cont_ids: Array[String] = []
	for k in continents:
		cont_ids.append(String(k.get("id", "")))
	var seen: Dictionary = {}
	for c in _countries:
		var cid := String(c.get("id", ""))
		if cid == "" or seen.has(cid):
			errors.append("país com id vazio ou repetido: '%s'" % cid)
		seen[cid] = true
		if not cont_ids.has(String(c.get("continent", ""))):
			errors.append("%s: continente desconhecido" % cid)
		var regs: Array = c.get("regions", [])
		if regs.is_empty():
			errors.append("%s: sem regiões" % cid)
		var rseen: Dictionary = {}
		for r in regs:
			var rid := String(r.get("id", ""))
			if rid == "" or rseen.has(rid):
				errors.append("%s: região com id vazio ou repetido '%s'" % [cid, rid])
			rseen[rid] = true
			var vals: Dictionary = r.get("values", {})
			for i in indicators:
				var iid := String(i.id)
				if not vals.has(iid):
					errors.append("%s/%s: falta o indicador %s" % [cid, rid, iid])
					continue
				var v := float(vals[iid])
				if v < float(i.get("min", -INF)) or v > float(i.get("max", INF)):
					errors.append("%s/%s: %s fora do intervalo (%s)" % [cid, rid, iid, str(v)])

# ------------------------------------------------------------------ consultas

func countries() -> Array:
	return _countries

func country(id: String) -> Dictionary:
	for c in _countries:
		if String(c.id) == id:
			return c
	return {}

func region(country_id: String, region_id: String) -> Dictionary:
	for r in country(country_id).get("regions", []):
		if String(r.id) == region_id:
			return r
	return {}

func has_region(country_id: String, region_id: String) -> bool:
	return not region(country_id, region_id).is_empty()

## Países filtrados por continente ("" ou "todos" = todos) e texto (sem diferenciar maiúsculas/acentos simples).
func search(text: String, continent: String = "") -> Array:
	var q := _fold(text)
	var out: Array = []
	for c in _countries:
		if continent != "" and continent != "todos" and String(c.continent) != continent:
			continue
		if q != "":
			var hay := _fold(String(c.name))
			for r in c.regions:
				hay += " " + _fold(String(r.name)) + " " + _fold(String(r.city))
			if not hay.contains(q):
				continue
		out.append(c)
	return out

## Rótulo de um nível (1-5) numa escala nomeada ("bureaucracy", "intensity"). Dado puro; a formatação final é da interface.
func level_label(scale: String, value: float) -> String:
	var sc: Array = scales.get(scale, [])
	if sc.is_empty():
		return str(int(value))
	return String(sc[clampi(int(round(value)) - 1, 0, sc.size() - 1)])

static func _fold(s: String) -> String:
	var t := s.to_lower()
	for pair in [["á","a"],["à","a"],["â","a"],["ã","a"],["é","e"],["ê","e"],["í","i"],["ó","o"],["ô","o"],["õ","o"],["ú","u"],["ç","c"]]:
		t = t.replace(pair[0], pair[1])
	return t
