class_name SmartphoneDraft
extends RefCounted
## Rascunho de smartphone: nome, escolha de um componente por categoria (uma lista nas categorias múltiplas), segmento, preço e
## histórico de decisões. Serializa para JSON e valida contra o catálogo ao carregar. Domínio puro.

const NAME_MAX := 28
const HISTORY_MAX := 50
const SEGMENTS := ["entry", "mid", "premium", "flagship", "gaming"]
const SEGMENT_NAMES := {"entry": "Entrada", "mid": "Intermediário", "premium": "Premium", "flagship": "Flagship", "gaming": "Gaming"}
const COLORS := ["graphite", "silver", "white", "blue", "red", "green"]

var id: String = ""
var name: String = ""
var selections: Dictionary = {}     # categoria -> id do componente, ou Array de ids (categoria múltipla)
var segment: String = "mid"
var price: int = 0                  # 0 = usar o preço sugerido
var color: String = "graphite"
var history: Array = []             # [{day, text}]
var created_day: int = 0

## Um rascunho válido para o ano e a eficiência dados: em cada categoria, o primeiro componente já disponível.
static func make_default(cat: SmartphoneCatalog, techs: TechCatalog, year: int, efficiency: float = 0.0) -> SmartphoneDraft:
	var d := SmartphoneDraft.new()
	d.name = "Novo smartphone"
	for cid in cat.category_ids():
		if cat.is_multi(cid):
			d.selections[cid] = []
			continue
		for c in cat.in_category(cid):
			if component_status(c, techs, year, efficiency) == "available":
				d.selections[cid] = String(c.id)
				break
	return d

## "available", "early" ou "locked" conforme o ano e a eficiência de pesquisa. Componente sem tecnologia está sempre disponível.
static func component_status(c: Dictionary, techs: TechCatalog, year: int, efficiency: float) -> String:
	var t: Variant = c.get("tech", null)
	if t == null or techs == null:
		return "available"
	var tech := techs.tech(String(t))
	return TechAvailability.status(int(tech.year), year, efficiency) if not tech.is_empty() else "locked"

func set_choice(category: String, comp_id: String) -> void:
	selections[category] = comp_id

func toggle_extra(comp_id: String, limit: int = 3) -> void:
	var list: Array = selections.get("camera_extra", [])
	if list.has(comp_id):
		list.erase(comp_id)
	elif list.size() < limit:
		list.append(comp_id)
	selections["camera_extra"] = list

func log_change(day: int, text: String) -> void:
	history.append({"day": day, "text": text})
	while history.size() > HISTORY_MAX:
		history.pop_front()

func to_dict() -> Dictionary:
	return {"id": id, "name": name, "selections": selections.duplicate(true), "segment": segment, "price": price, "color": color,
		"history": history.duplicate(true), "created_day": created_day}

## null quando o dicionário é inválido; `errs` recebe o motivo. Componente desconhecido invalida o rascunho.
static func from_dict(d: Dictionary, cat: SmartphoneCatalog, errs: Array = []) -> SmartphoneDraft:
	var out := SmartphoneDraft.new()
	out.id = String(d.get("id", ""))
	out.name = String(d.get("name", "")).strip_edges().substr(0, NAME_MAX)
	if out.id == "" or out.name == "":
		errs.append("rascunho sem id ou nome")
		return null
	var sel: Variant = d.get("selections", {})
	if typeof(sel) != TYPE_DICTIONARY:
		errs.append("seleções inválidas")
		return null
	for cid in cat.category_ids():
		var v: Variant = (sel as Dictionary).get(cid, [] if cat.is_multi(cid) else "")
		if cat.is_multi(cid):
			var list: Array = []
			for x in (v if typeof(v) == TYPE_ARRAY else []):
				if cat.component(String(x)).is_empty() or String(cat.component(String(x)).category) != cid:
					errs.append("componente desconhecido: " + String(x))
					return null
				list.append(String(x))
			out.selections[cid] = list
		else:
			var comp := cat.component(String(v))
			if comp.is_empty() or String(comp.category) != cid:
				errs.append("componente inválido em %s: %s" % [cid, String(v)])
				return null
			out.selections[cid] = String(v)
	out.segment = String(d.get("segment", "mid")) if SEGMENTS.has(String(d.get("segment", "mid"))) else "mid"
	out.price = maxi(0, int(d.get("price", 0)))
	out.color = String(d.get("color", "graphite")) if COLORS.has(String(d.get("color", "graphite"))) else "graphite"
	out.created_day = maxi(0, int(d.get("created_day", 0)))
	for h in d.get("history", []):
		if typeof(h) == TYPE_DICTIONARY:
			out.history.append({"day": int(h.get("day", 0)), "text": String(h.get("text", ""))})
	while out.history.size() > HISTORY_MAX:
		out.history.pop_front()
	return out
