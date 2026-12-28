class_name SmartphoneEval
extends RefCounted
## Avalia um rascunho de smartphone: compatibilidade, peso, espessura, autonomia, térmica, as 7 pontuações, custos e margem.
## Domínio puro e determinístico: o mesmo rascunho no mesmo contexto dá sempre o mesmo resultado.
## TODAS as constantes abaixo são regras de jogo provisórias, para calibrar por simulação.
##
## Contexto: {year:int, efficiency:float, techs:TechCatalog}. Componente de tecnologia futura só entra se a eficiência de
## pesquisa permitir antecipar (status "early"), e então custa mais P&D (TechAvailability.early_cost_factor).

const TARGET_MARGIN := {"entry": 0.25, "mid": 0.35, "premium": 0.48, "flagship": 0.55, "gaming": 0.40}
const PROFILES := {
	"general": {"performance": 0.20, "camera": 0.15, "battery": 0.15, "design": 0.15, "innovation": 0.10, "value": 0.15, "reliability": 0.10},
	"gamer": {"performance": 0.35, "camera": 0.05, "battery": 0.15, "design": 0.10, "innovation": 0.10, "value": 0.10, "reliability": 0.15},
	"photo": {"performance": 0.15, "camera": 0.40, "battery": 0.10, "design": 0.15, "innovation": 0.10, "value": 0.05, "reliability": 0.05},
	"budget": {"performance": 0.15, "camera": 0.05, "battery": 0.25, "design": 0.05, "innovation": 0.0, "value": 0.35, "reliability": 0.15},
}
const DIMENSIONS := ["performance", "camera", "battery", "design", "innovation", "reliability", "value"]
const DIMENSION_NAMES := {"performance": "Desempenho", "camera": "Câmeras", "battery": "Bateria", "design": "Design",
	"innovation": "Inovação", "reliability": "Confiabilidade", "value": "Custo-benefício"}
const GROUPS := [["display", "Tela"], ["soc", "Processador"], ["memory", "Memória e armazenamento"], ["camera", "Câmeras"],
	["battery", "Bateria"], ["structure", "Estrutura e resistência"], ["connect", "Conectividade"], ["extras", "Áudio, sensores e software"]]
const RND_BASE := 150000.0
const RND_PER_COST := 1200.0

static func _num(c: Dictionary, k: String) -> float:
	return float(c.get(k, 0.0))

static func evaluate(d: SmartphoneDraft, cat: SmartphoneCatalog, ctx: Dictionary) -> Dictionary:
	var year := int(ctx.get("year", 2020))
	var eff := float(ctx.get("efficiency", 0.0))
	var techs: TechCatalog = ctx.get("techs", null)
	var issues: Array = []
	# --- componentes escolhidos
	var pick := {}
	var all_ids: Array = []
	for cid in cat.category_ids():
		if cat.is_multi(cid):
			continue
		var comp := cat.component(String(d.selections.get(cid, "")))
		if comp.is_empty() or String(comp.category) != cid:
			issues.append({"level": "error", "code": "missing", "text": "Falta escolher: %s." % cid})
			continue
		pick[cid] = comp
		all_ids.append(comp)
	var extras: Array = []
	for x in d.selections.get("camera_extra", []):
		var xc := cat.component(String(x))
		if not xc.is_empty():
			extras.append(xc)
			all_ids.append(xc)
	if pick.size() < cat.category_ids().size() - 1:
		return {"ok": false, "issues": issues, "complete": false}
	var soc: Dictionary = pick.soc
	var ram: Dictionary = pick.ram
	var sto: Dictionary = pick.storage
	var dsp: Dictionary = pick.display
	var bat: Dictionary = pick.battery
	var cam: Dictionary = pick.camera_main
	var frt: Dictionary = pick.camera_front
	var con: Dictionary = pick.connectivity
	var fmt: Dictionary = pick.format
	var mat: Dictionary = pick.material
	var fin: Dictionary = pick.finish
	var res: Dictionary = pick.resistance
	var sw: Dictionary = pick.software
	var cl: Dictionary = pick.cooling
	# --- disponibilidade por época e antecipação
	var early_ids: Array = []
	var early_cost := 0.0
	var rnd_comp := 0.0
	var max_early := 0
	for c in all_ids:
		var st := SmartphoneDraft.component_status(c, techs, year, eff)
		var f := 1.0
		if st == "locked":
			issues.append({"level": "error", "code": "locked", "text": "%s ainda não está disponível." % String(c.name)})
		elif st == "early":
			var ty := int(techs.tech(String(c.tech)).year)
			f = TechAvailability.early_cost_factor(ty, year)
			max_early = maxi(max_early, TechAvailability.years_early(ty, year))
			early_ids.append(String(c.name))
		rnd_comp += _num(c, "cost") * RND_PER_COST * f
	if not early_ids.is_empty():
		issues.append({"level": "warn", "code": "early", "text": "Tecnologia antecipada (%s): P&D e prazo custam mais." % ", ".join(early_ids)})
	early_cost = rnd_comp
	# --- compatibilidade
	if _num(con, "modem") > _num(soc, "modem"):
		issues.append({"level": "error", "code": "modem", "text": "O processador não tem modem %dG." % int(_num(con, "modem"))})
	if not (soc.ram_techs as Array).has(String(ram.ram_tech)):
		issues.append({"level": "error", "code": "ram_tech", "text": "O processador não aceita memória %s." % String(ram.ram_tech)})
	if bool(dsp.foldable) != bool(fmt.foldable):
		issues.append({"level": "error", "code": "fold", "text": "Tela dobrável exige o formato dobrável (e o contrário)."})
	if _num(sw, "requires_npu") > _num(soc, "npu"):
		issues.append({"level": "error", "code": "ai", "text": "Este software de IA exige uma NPU mais potente."})
	if bool(bat.get("wireless", false)) and not bool(mat.get("wireless_ok", true)):
		issues.append({"level": "error", "code": "wireless", "text": "Carga sem fio não funciona com traseira de alumínio unibody."})
	# --- peso e espessura
	var thickness := _num(fmt, "base_mm") + _num(bat, "extra_mm") + _num(cl, "extra_mm") + _num(res, "extra_mm")
	var weight := _num(fmt, "base_g") * _num(mat, "weight") + _num(bat, "weight") + _num(dsp, "weight") + 22.0 + 3.0 * (1.0 + extras.size()) + _num(cl, "capacity") * 0.3
	var bump := _num(cam, "bump")
	for x in extras:
		bump += _num(x, "bump")
	if thickness > _num(fmt, "max_mm"):
		issues.append({"level": "error", "code": "thickness", "text": "Não cabe: %.1f mm passa do limite de %.1f mm do formato." % [thickness, _num(fmt, "max_mm")]})
	# --- consumo, autonomia e térmica
	var avg_w := 0.25 + _num(dsp, "power") * (_num(dsp, "size") / 6.0) + _num(soc, "power") * 0.20 + _num(con, "power") + _num(pick.sensors, "power") + _num(sw, "drain")
	var wh := _num(bat, "mah") * 3.85 / 1000.0
	var autonomy := wh / avg_w
	var heat_load := 0.5 * (_num(soc, "heat") + _num(dsp, "heat")) + _num(bat, "charge_w") * 0.08
	var capacity := _num(mat, "dissipation") + _num(cl, "capacity") + (thickness - 5.0) * 3.0
	var thermal := clampf(0.6 + 0.4 * capacity / maxf(heat_load, 0.001), 0.6, 1.0)
	if thermal < 0.85:
		issues.append({"level": "warn", "code": "throttle", "text": "Esquenta sob carga: o desempenho cai %d%% (limite térmico)." % int(round((1.0 - thermal) * 100.0))})
	if weight > 220.0:
		issues.append({"level": "warn", "code": "heavy", "text": "Aparelho pesado (%d g)." % int(weight)})
	if autonomy < 6.0:
		issues.append({"level": "warn", "code": "short_battery", "text": "Autonomia curta (%.1f h)." % autonomy})
	# --- pontuações (0 a 100)
	var ram_score := minf(100.0, log(_num(ram, "gb")) / log(2.0) / 4.0 * 100.0)
	var perf := (0.65 * _num(soc, "perf") + 0.20 * ram_score + 0.05 * _num(sto, "speed") + 0.10 * _num(sw, "smooth")) * thermal
	var extras_sum := 0.0
	for x in extras:
		extras_sum += _num(x, "bonus")
	var camera := clampf(0.60 * _num(cam, "quality") + 0.10 * _num(frt, "quality") + 0.08 * _num(soc, "perf") + 0.07 * _num(soc, "npu") + minf(extras_sum, 25.0), 0.0, 100.0)
	var charging := minf(100.0, _num(bat, "charge_w") + (10.0 if bool(bat.get("wireless", false)) else 0.0))
	var battery := 0.75 * clampf(autonomy / 12.0 * 100.0, 0.0, 100.0) + 0.25 * charging
	var ergo := clampf(100.0 - maxf(0.0, thickness - 7.0) * 12.0 - maxf(0.0, weight - 170.0) * 0.25 - bump * 2.0, 0.0, 100.0)
	var design := 0.35 * _num(mat, "design") + 0.15 * _num(fin, "design") + 0.20 * _num(dsp, "quality") + 0.15 * ergo + 0.15 * _num(res, "durability")
	var innov_sum := 0.0
	var innov_n := 0
	for k in ["soc", "display", "battery", "camera_main", "connectivity", "software", "format", "material", "cooling", "ram"]:
		var c: Dictionary = pick[k]
		var v := _num(c, "innov")
		var t: Variant = c.get("tech", null)
		if t != null and techs != null and not techs.tech(String(t)).is_empty():
			v -= 8.0 * maxf(0.0, float(year - int(techs.tech(String(t)).year) - 3))
		innov_sum += clampf(v, 0.0, 100.0)
		innov_n += 1
	var innovation := innov_sum / float(innov_n)
	var reliability := clampf(60.0 + 0.15 * _num(mat, "durability") + 0.15 * _num(res, "durability") - (12.0 if bool(fmt.foldable) else 0.0)
		- minf(15.0, 3.0 * early_ids.size()) - (1.0 - thermal) * 40.0, 0.0, 100.0)
	# --- custos
	var g := {"display": _num(dsp, "cost"), "soc": _num(soc, "cost"), "memory": _num(ram, "cost") + _num(sto, "cost"),
		"camera": _num(cam, "cost") + _num(frt, "cost"), "battery": _num(bat, "cost"),
		"structure": _num(fmt, "cost") + _num(mat, "cost") + _num(fin, "cost") + _num(res, "cost") + _num(cl, "cost"),
		"connect": _num(con, "cost") + _num(pick.nfc, "cost"), "extras": _num(pick.audio, "cost") + _num(pick.sensors, "cost") + _num(sw, "cost")}
	for x in extras:
		g["camera"] += _num(x, "cost")
	var comps := 0.0
	for k in g:
		comps += float(g[k])
	var assembly := 12.0 + 1.2 * float(all_ids.size()) + 4.5
	var logistics := comps * 0.03
	var quality := comps * 0.02
	var warranty := comps * 0.03
	var unit := comps + assembly + logistics + quality + warranty
	var rnd := RND_BASE + rnd_comp
	# --- preço, margem e custo-benefício
	var target: float = TARGET_MARGIN.get(d.segment, 0.35)
	var suggested := int(ceil(unit / (1.0 - target) / 10.0) * 10.0) - 1
	var price := d.price if d.price > 0 else suggested
	var margin := (float(price) - unit) / float(price) * 100.0
	var avg_q := (perf + camera + battery + design) / 4.0
	var fair := 120.0 + 10.0 * pow(maxf(avg_q, 1.0), 1.15)
	var value := clampf(50.0 * fair / float(price), 0.0, 100.0)
	if margin < 0.0:
		issues.append({"level": "warn", "code": "loss", "text": "Preço abaixo do custo: prejuízo de %s por unidade." % MoneyText.usd(int(round(unit - price)))})
	elif margin < 10.0:
		issues.append({"level": "warn", "code": "low_margin", "text": "Margem baixa (%.1f%%)." % margin})
	var scores := {"performance": clampf(perf, 0.0, 100.0), "camera": camera, "battery": clampf(battery, 0.0, 100.0), "design": clampf(design, 0.0, 100.0),
		"innovation": innovation, "reliability": reliability, "value": value}
	var by_profile := {}
	for p in PROFILES:
		var s := 0.0
		for dim in DIMENSIONS:
			s += float(scores[dim]) * float(PROFILES[p][dim])
		by_profile[p] = s
	var errs := 0
	for i in issues:
		if String(i.level) == "error":
			errs += 1
	return {"ok": errs == 0, "complete": true, "issues": issues, "scores": scores, "overall": by_profile.general, "profile_scores": by_profile,
		"stats": {"thickness_mm": thickness, "weight_g": weight, "autonomy_h": autonomy, "avg_power_w": avg_w, "thermal_factor": thermal,
			"heat_load": heat_load, "cooling_capacity": capacity, "charge_w": _num(bat, "charge_w"), "camera_bump_mm": bump},
		"cost": {"groups": g, "components": comps, "assembly": assembly, "logistics": logistics, "quality": quality, "warranty": warranty, "unit_total": unit},
		"suggested_price": suggested, "price": price, "margin_pct": margin, "fair_price": int(round(fair)),
		"break_even_units": int(ceil(rnd / (float(price) - unit))) if float(price) > unit else -1,
		"dev": {"rnd_investment": rnd, "early_components": early_ids, "max_early_years": max_early}}

static func issue_codes(ev: Dictionary) -> Array:
	var out: Array = []
	for i in ev.get("issues", []):
		out.append(String(i.code))
	return out
