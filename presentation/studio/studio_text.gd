class_name StudioText
extends RefCounted
## Textos, agrupamento e cores do Studio de Smartphone (só apresentação). As contas vêm de SmartphoneEval.

## Grupos da lista "Configuração do Produto". `stats`: leituras calculadas mostradas no fim do grupo.
const GROUPS := [
	{"id": "design", "label": "Design & Estrutura", "cats": ["format", "material", "finish", "resistance"], "stats": ["thickness", "weight"]},
	{"id": "display", "label": "Tela (Display)", "cats": ["display"], "stats": []},
	{"id": "soc", "label": "Processador (SoC)", "cats": ["soc", "cooling"], "stats": ["thermal"]},
	{"id": "memory", "label": "Memória e Armazenamento", "cats": ["ram", "storage"], "stats": []},
	{"id": "camera", "label": "Câmeras", "cats": ["camera_main", "camera_front", "camera_extra"], "stats": []},
	{"id": "battery", "label": "Bateria & Carregamento", "cats": ["battery"], "stats": ["autonomy", "charge"]},
	{"id": "connect", "label": "Conectividade", "cats": ["connectivity", "nfc"], "stats": []},
	{"id": "audio", "label": "Áudio", "cats": ["audio"], "stats": []},
	{"id": "sensors", "label": "Sensores", "cats": ["sensors"], "stats": []},
	{"id": "software", "label": "Software & IA", "cats": ["software"], "stats": []},
	{"id": "colors", "label": "Cores & Acabamento", "cats": [], "stats": [], "colors": true},
]
const COLOR_NAMES := {"graphite": "Grafite", "silver": "Prata", "white": "Branco", "blue": "Azul", "red": "Vermelho", "green": "Verde"}
const COLOR_VALUES := {
	"graphite": Color(0.16, 0.17, 0.19), "silver": Color(0.76, 0.78, 0.80), "white": Color(0.94, 0.94, 0.92),
	"blue": Color(0.13, 0.28, 0.62), "red": Color(0.72, 0.13, 0.17), "green": Color(0.10, 0.42, 0.33),
}
const FRAME_VALUES := {
	"mt_poly": Color(0.34, 0.35, 0.38), "mt_alu": Color(0.74, 0.76, 0.79), "mt_glass": Color(0.58, 0.64, 0.70),
	"mt_ceramic": Color(0.90, 0.90, 0.87), "mt_titan": Color(0.62, 0.60, 0.56),
}
## Problema de compatibilidade -> grupos onde ele aparece (o número vermelho do grupo).
const ISSUE_GROUPS := {
	"modem": ["connect", "soc"], "ram_tech": ["memory", "soc"], "fold": ["design", "display"],
	"ai": ["software", "soc"], "wireless": ["battery", "design"], "thickness": ["design"],
}

static func f1(x: float) -> String:
	return ("%.1f" % x).replace(".", ",")

static func score_color(v: float) -> Color:
	if v >= 75.0:
		return HudTheme.POS
	if v >= 50.0:
		return HudTheme.AMBER
	return HudTheme.NEG

static func _i(c: Dictionary, k: String) -> int:
	return int(round(float(c.get(k, 0.0))))

## Segunda linha do cartão de opção: o que a peça entrega, em poucas palavras.
static func describe(category: String, c: Dictionary) -> String:
	match category:
		"soc":
			return "Desempenho %d · NPU %d · %dG" % [_i(c, "perf"), _i(c, "npu"), _i(c, "modem")]
		"ram":
			return "Memória %s" % String(c.get("ram_tech", ""))
		"storage":
			return "Velocidade %d" % _i(c, "speed")
		"display":
			return "%s\" · %d Hz · qualidade %d" % [f1(float(c.get("size", 0.0))), _i(c, "refresh"), _i(c, "quality")]
		"battery":
			return "Carga %d W%s" % [_i(c, "charge_w"), " · sem fio" if bool(c.get("wireless", false)) else ""]
		"camera_main":
			return "Qualidade %d%s" % [_i(c, "quality"), " · estabilizada" if bool(c.get("ois", false)) else ""]
		"camera_front":
			return "Qualidade %d" % _i(c, "quality")
		"camera_extra":
			return "Bônus de câmeras +%d" % _i(c, "bonus")
		"connectivity":
			return "Modem %dG" % _i(c, "modem")
		"audio", "sensors":
			return "Nota %d" % _i(c, "score")
		"cooling":
			return "Dissipação +%d · +%s mm" % [_i(c, "capacity"), f1(float(c.get("extra_mm", 0.0)))]
		"software":
			return "Fluidez %d%s" % [_i(c, "smooth"), " · exige NPU %d" % _i(c, "requires_npu") if float(c.get("requires_npu", 0.0)) > 0.0 else ""]
		"resistance":
			return "Durabilidade %d · +%s mm" % [_i(c, "durability"), f1(float(c.get("extra_mm", 0.0)))]
		"format":
			return "Espessura base %s mm" % f1(float(c.get("base_mm", 0.0)))
		"material":
			return "Design %d · durabilidade %d" % [_i(c, "design"), _i(c, "durability")]
		"finish":
			return "Design %d" % _i(c, "design")
	return ""

## Número de problemas bloqueantes que moram em um grupo (mostrado como bolinha vermelha na lista).
static func group_errors(group: Dictionary, s: StudioSession) -> int:
	var n := 0
	for cid in group.cats:
		if s.cat.is_multi(cid):
			for x in s.draft.selections.get(cid, []):
				if s.status_of(s.cat.component(String(x))) == "locked":
					n += 1
		else:
			var comp := s.cat.component(String(s.draft.selections.get(cid, "")))
			if not comp.is_empty() and s.status_of(comp) == "locked":
				n += 1
	for code in SmartphoneEval.issue_codes(s.ev):
		if (ISSUE_GROUPS.get(code, []) as Array).has(group.id) and _is_error(s.ev, code):
			n += 1
	return n

static func _is_error(ev: Dictionary, code: String) -> bool:
	for i in ev.get("issues", []):
		if String(i.code) == code:
			return String(i.level) == "error"
	return false

## "Disponível em 2019" para peça travada; "Antecipar: +2 anos, P&D x1,70" para peça antecipável.
static func availability_note(c: Dictionary, s: StudioSession) -> Dictionary:
	var st := s.status_of(c)
	var t: Variant = c.get("tech", null)
	if st == "available" or t == null:
		return {"state": "available", "text": ""}
	var ty := int(s.techs.tech(String(t)).year)
	if st == "locked":
		return {"state": "locked", "text": "Disponível em %d" % ty}
	var yrs := TechAvailability.years_early(ty, s.year())
	return {"state": "early", "text": "Antecipar +%d %s · P&D x%s" % [yrs, "ano" if yrs == 1 else "anos", f1(TechAvailability.early_cost_factor(ty, s.year()))]}
