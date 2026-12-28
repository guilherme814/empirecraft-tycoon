class_name SmartphoneTemplates
extends RefCounted
## Modelos prontos por segmento. Cada modelo escolhe, em cada categoria, uma posição entre as opções JÁ disponíveis na
## época (0 = a mais simples, 1 = a melhor) e corrige as incompatibilidades (modem, memória, IA, carga sem fio, espessura).
## Resultado garantido: um rascunho sem erros. Domínio puro e determinístico.

const KINDS := ["entry", "mid", "premium", "flagship", "gaming"]
const DEFAULT_FRACTION := {"entry": 0.0, "mid": 0.4, "premium": 0.7, "flagship": 1.0, "gaming": 0.5}
const OVERRIDES := {
	"entry": {"battery": 0.4},
	"gaming": {"soc": 1.0, "ram": 1.0, "cooling": 1.0, "display": 0.8, "battery": 0.9, "camera_main": 0.3, "camera_front": 0.3, "audio": 0.9, "storage": 0.8},
}
const EXTRAS := {"entry": 0, "mid": 1, "premium": 2, "flagship": 3, "gaming": 1}
const ORDER := ["soc", "ram", "storage", "connectivity", "nfc", "software", "battery", "material", "display", "format", "finish",
	"resistance", "cooling", "camera_main", "camera_front", "audio", "sensors"]

static func _pick(list: Array, frac: float) -> Dictionary:
	if list.is_empty():
		return {}
	return list[clampi(int(round(frac * float(list.size() - 1))), 0, list.size() - 1)]

static func _frac(kind: String, category: String) -> float:
	var o: Dictionary = OVERRIDES.get(kind, {})
	return float(o.get(category, DEFAULT_FRACTION.get(kind, 0.4)))

static func build(kind: String, cat: SmartphoneCatalog, techs: TechCatalog, year: int, efficiency: float = 0.0) -> SmartphoneDraft:
	var base := SmartphoneDraft.make_default(cat, techs, year, efficiency)
	base.segment = kind if KINDS.has(kind) else "mid"
	var d := SmartphoneDraft.make_default(cat, techs, year, efficiency)
	d.segment = base.segment
	var pick := {}
	for cid in ORDER:
		var list: Array = []
		for c in cat.in_category(cid):
			if SmartphoneDraft.component_status(c, techs, year, 0.0) != "available":
				continue            # modelos prontos nunca antecipam tecnologia
			if _compatible(cid, c, pick):
				list.append(c)
		var chosen := _pick(list, _frac(kind, cid))
		if not chosen.is_empty():
			pick[cid] = chosen
			d.selections[cid] = String(chosen.id)
	var extras: Array = []
	for c in cat.in_category("camera_extra"):
		if SmartphoneDraft.component_status(c, techs, year, 0.0) == "available" and extras.size() < int(EXTRAS.get(kind, 0)):
			extras.append(String(c.id))
	d.selections["camera_extra"] = extras
	return _repair(d, cat, techs, year, efficiency, base)

## Filtra opções que dependem de escolhas anteriores (a ordem de ORDER garante que elas já existem).
static func _compatible(cid: String, c: Dictionary, pick: Dictionary) -> bool:
	match cid:
		"ram":
			return (pick.soc.ram_techs as Array).has(String(c.ram_tech))
		"connectivity":
			return float(c.modem) <= float(pick.soc.modem)
		"software":
			return float(c.requires_npu) <= float(pick.soc.npu)
		"material":
			return not bool(pick.battery.get("wireless", false)) or bool(c.get("wireless_ok", true))
		"display":
			return not bool(c.foldable)
		"format":
			return not bool(c.foldable)
	return true

## Se ainda sobrar erro (por exemplo, espessura), tira refrigeração e bateria extra até fechar; no pior caso volta ao padrão.
static func _repair(d: SmartphoneDraft, cat: SmartphoneCatalog, techs: TechCatalog, year: int, eff: float, fallback: SmartphoneDraft) -> SmartphoneDraft:
	var ctx := {"year": year, "efficiency": eff, "techs": techs}
	for _i in 6:
		var ev := SmartphoneEval.evaluate(d, cat, ctx)
		if bool(ev.get("ok", false)):
			return d
		var codes := SmartphoneEval.issue_codes(ev)
		if codes.has("thickness"):
			var cl := cat.component(String(d.selections.get("cooling", "")))
			if not cl.is_empty() and float(cl.get("extra_mm", 0.0)) > 0.0:
				d.selections["cooling"] = String(cat.in_category("cooling")[0].id)
				continue
			var res := cat.component(String(d.selections.get("resistance", "")))
			if not res.is_empty() and float(res.get("extra_mm", 0.0)) > 0.0:
				d.selections["resistance"] = String(cat.in_category("resistance")[0].id)
				continue
		break
	return fallback
