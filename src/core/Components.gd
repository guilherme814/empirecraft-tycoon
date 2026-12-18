class_name Components
extends RefCounted
## Catálogo de componentes por eixo de especificação (bateria, tela, câmera, GPU...).
## Cada peça muda a eficácia do eixo (q), o custo e o consumo. Algumas exigem pesquisa, um formato
## compatível ou capacidades do processador (nó, NPU, ISP, GPU): chips próprios abrem as peças top.
## Sem escolha, vale a peça de nível 0 — produtos antigos mantêm exatamente os mesmos números.

static func _data() -> Dictionary:
	return GameData._load("components")

static func parts(axis: String) -> Array:
	return (_data().axes as Dictionary).get(axis, [])

static func label(axis: String) -> String:
	return str((_data().labels as Dictionary).get(axis, GameData.AXIS_LABELS.get(axis, axis)))

static func part(axis: String, id: String) -> Dictionary:
	for p in parts(axis):
		if p.id == id:
			return p
	return {}

static func base_part(axis: String) -> Dictionary:
	var l := parts(axis)
	return l[0] if not l.is_empty() else {}

## Peça escolhida no design para o eixo (ou a básica).
static func chosen(design: Dictionary, axis: String) -> Dictionary:
	var sel: String = str((design.get("parts", {}) as Dictionary).get(axis, ""))
	var p := part(axis, sel) if sel != "" else {}
	if p.is_empty() and sel == "":
		# sem escolha: um formato que exige peça específica (dobrável -> tela dobrável) usa essa peça
		var rule: Dictionary = (_data().shape_rules as Dictionary).get(str(design.get("shape", "")), {})
		if rule.has(axis):
			p = part(axis, str((rule[axis] as Array)[0]))
	return p if not p.is_empty() else base_part(axis)

## Multiplicadores pequenos e limitados: os parâmetros técnicos complementam o tier do componente.
## Assim, dois sensores ou painéis do mesmo tier ainda podem ter diferenças mensuráveis.
static func _technical_quality(axis: String, p: Dictionary) -> float:
	var mult := 1.0
	if axis == "camera" and p.has("sensor_mp"):
		var mp := maxf(12.0, float(p.get("sensor_mp", 12.0)))
		var area := maxf(15.5, float(p.get("sensor_area_mm2", 15.5)))
		var aperture := maxf(0.8, float(p.get("aperture_f", 1.8)))
		mult *= 1.0 + minf(0.045, log(mp / 12.0) * 0.012)
		mult *= 1.0 + minf(0.025, (area - 15.5) * 0.0008)
		mult *= clampf(pow(1.8 / aperture, 0.08), 0.97, 1.03)
		if bool(p.get("ois", false)):
			mult *= 1.02
		if bool(p.get("pdaf", false)):
			mult *= 1.01
		mult *= 1.0 + minf(0.02, maxf(0.0, float(p.get("max_video_fps", 30)) - 30.0) / 4500.0)
	elif axis == "display" and p.has("resolution_mp"):
		var resolution := maxf(2.59, float(p.get("resolution_mp", 2.59)))
		var refresh := maxf(60.0, float(p.get("refresh_hz", 60)))
		var brightness := maxf(450.0, float(p.get("brightness_nits", 450)))
		mult *= 1.0 + minf(0.02, log(resolution / 2.59) * 0.012)
		mult *= 1.0 + minf(0.02, (refresh - 60.0) / 6000.0)
		mult *= 1.0 + minf(0.015, (brightness - 450.0) / 100000.0)
	return mult

static func _technical_cost(axis: String, p: Dictionary) -> float:
	if axis == "camera" and p.has("sensor_mp"):
		return (
			1.0
			+ minf(0.08, maxf(0.0, float(p.get("sensor_mp", 12)) - 12.0) * 0.0003)
			+ maxf(0.0, float(p.get("sensor_area_mm2", 15.5)) - 15.5) * 0.001
			+ (0.025 if bool(p.get("ois", false)) else 0.0)
			+ (0.01 if bool(p.get("pdaf", false)) else 0.0)
			+ maxf(0.0, float(p.get("max_video_fps", 30)) - 30.0) * 0.0002
		)
	if axis == "display" and p.has("resolution_mp"):
		return (
			1.0
			+ maxf(0.0, float(p.get("resolution_mp", 2.59)) - 2.59) * 0.012
			+ maxf(0.0, float(p.get("refresh_hz", 60)) - 60.0) * 0.0004
			+ maxf(0.0, float(p.get("brightness_nits", 450)) - 450.0) * 0.000025
		)
	return 1.0

static func axis_q(design: Dictionary, axis: String) -> float:
	var p := chosen(design, axis)
	return float(p.get("q", 1.0)) * _technical_quality(axis, p)

static func axis_cost(design: Dictionary, axis: String) -> float:
	var p := chosen(design, axis)
	return float(p.get("cost", 1.0)) * _technical_cost(axis, p)

## Capacidades do processador do design (SoC genérico se não houver chip próprio).
static func chip_caps(c: Company, design: Dictionary) -> Dictionary:
	var cid := int(design.get("chip", 0))
	if cid == 0:
		return (_data().generic_chip as Dictionary).duplicate()
	var ch := Chips.get_chip(c, cid)
	if ch.is_empty():
		return (_data().generic_chip as Dictionary).duplicate()
	return Chips.caps(ch)

## Motivo pelo qual a peça não pode ser usada agora ("" = livre).
static func part_blocker(c: Company, p: Dictionary, design: Dictionary) -> String:
	if c.research_level("res_specs") < int(p.lvl):
		return "Eng. de Materiais nv.%d" % int(p.lvl)
	var need: Dictionary = p.get("chip", {})
	if not need.is_empty():
		var caps := chip_caps(c, design)
		if need.has("node") and int(caps.node) < int(need.node):
			return "chip em nó mais avançado"
		if need.has("npu") and int(caps.npu) < int(need.npu):
			return "chip com NPU"
		if need.has("isp") and bool(need.isp) and not bool(caps.isp):
			return "chip com ISP"
		if need.has("gpu") and int(caps.gpu) < int(need.gpu):
			return "chip com %d+ unidades de GPU" % int(need.gpu)
		if need.has("rt") and bool(need.rt) and not bool(caps.rt):
			return "chip com ray tracing"
		if need.has("mem") and int(caps.mem) < int(need.mem):
			return "chip com %d+ canais de memória" % int(need.mem)
	var shape := str(design.get("shape", ""))
	if (p.get("forbid_shapes", []) as Array).has(shape):
		return "incompatível com o formato"
	var only: Array = p.get("only_shapes", [])
	if not only.is_empty() and not only.has(shape):
		return "só em formato dobrável"
	return ""

## Problemas do conjunto (peças bloqueadas, formato que exige peça específica).
static func problems(c: Company, cat_id: String, design: Dictionary) -> Array:
	var out: Array = []
	var cat: Dictionary = GameData.category(cat_id)
	for a in cat.axes:
		var p := chosen(design, str(a))
		if p.is_empty():
			continue
		var why := part_blocker(c, p, design)
		if why != "":
			out.append("%s (%s): %s" % [label(str(a)), str(p.name), why])
	var rules: Dictionary = (_data().shape_rules as Dictionary).get(str(design.get("shape", "")), {})
	for a in rules:
		if cat.axes.has(a) and not (rules[a] as Array).has(str(chosen(design, str(a)).get("id", ""))):
			out.append("Formato %s exige %s específica" % [str(design.get("shape", "")), label(str(a)).to_lower()])
	return out

static func _pivot(cat_id: String) -> float:
	var n: int = (GameData.category(cat_id).axes as Dictionary).size()
	return float(floori(float(Rules.SPEC_BUDGET_BASE) / float(n) / float(Rules.SPEC_STEP)) * Rules.SPEC_STEP)

static func _chip_tdp(c: Company, cat_id: String, design: Dictionary) -> float:
	var cid := int(design.get("chip", 0))
	if cid != 0:
		var ch := Chips.get_chip(c, cid)
		if not ch.is_empty():
			return float(Chips.stats(ch).tdp)
	return float(GameData.chips().thermal_cap.get(cat_id, 8.0)) * 0.35

## Massa estimada do aparelho. Modelo comparativo para o estúdio, não custo físico da simulação.
static func _estimated_weight_g(cat_id: String, design: Dictionary) -> float:
	var bases := {"phone": 185.0, "laptop": 1450.0, "watch": 48.0, "console": 2800.0}
	var weight := float(bases.get(cat_id, 500.0))
	var w := float(design.get("w", 5))
	var h := float(design.get("h", 5))
	var dep := float(design.get("d", 5))
	var dimensions := clampf(1.0 + (w - 5.0) * 0.025 + (h - 5.0) * 0.025 + (dep - 5.0) * 0.04, 0.72, 1.45)
	weight *= dimensions
	if str(design.get("shape", "")) == "fold":
		weight *= 1.12
	var finish_id := str(design.get("finish", ""))
	for finish in GameData.designs().finishes:
		if str(finish.id) == finish_id:
			weight *= 0.94 + 0.12 * float(finish.get("metal", 0.4))
			break
	var tier_grams := {"performance": 3.0, "battery": 7.0, "display": 4.0, "camera": 3.0,
		"thermal": 10.0, "storage": 4.0, "sensors": 1.0, "graphics": 18.0, "audio": 2.0, "design": 5.0}
	var cat: Dictionary = GameData.category(cat_id)
	for axis in cat.axes:
		var p := chosen(design, str(axis))
		weight += float(tier_grams.get(str(axis), 2.0)) * float(p.get("tier", 0))
	return maxf(1.0, weight)

## Ganho de dissipação do conjunto. "q" é eficácia térmica, não consumo elétrico.
## O consumo do cooler continua em draw; a capacidade de dissipação entra separadamente.
static func _thermal_cooling_multiplier(design: Dictionary) -> float:
	var cooling_q := maxf(float(chosen(design, "thermal").get("q", 1.0)), 0.5)
	return 1.0 + maxf(0.0, cooling_q - 1.0) * 2.8

## Temperatura estimada em carga sustentada. Usa consumo, TDP e capacidade térmica do produto.
static func _estimated_temperature_c(cat_id: String, specs: Dictionary, design: Dictionary, draw: float) -> float:
	var capacity := Chips.thermal_cap(cat_id, specs) * _thermal_cooling_multiplier(design)
	var load := draw / maxf(capacity, 0.1)
	return clampf(24.0 + 22.0 * pow(maxf(load, 0.05), 0.72), 24.0, 95.0)

## Balanço de engenharia: estimativas físicas e autonomia relativa (1.0 = configuração básica).
## Peso e temperatura são informativos; não alteram economia, qualidade ou balanceamento.
static func analysis(c: Company, cat_id: String, specs: Dictionary, design: Dictionary) -> Dictionary:
	var cat: Dictionary = GameData.category(cat_id)
	var has_battery: bool = (cat.axes as Dictionary).has("battery")
	var scale := float((_data().draw_scale as Dictionary).get(cat_id, 1.0))
	var draw := 0.0
	var ref := 0.0
	for a in cat.axes:
		draw += float(chosen(design, str(a)).get("power", 0.0)) * scale
		ref += float(base_part(str(a)).get("power", 0.0)) * scale
	draw += 0.45 * _chip_tdp(c, cat_id, design)
	ref += 0.45 * float(GameData.chips().thermal_cap.get(cat_id, 8.0)) * 0.35
	var autonomy := 1.0
	var q_mult := 1.0
	if has_battery:
		var bat := chosen(design, "battery")
		var pts := float(specs.get("battery", _pivot(cat_id)))
		var cap := float(bat.get("cap", 1.0)) * clampf(pts / _pivot(cat_id), 0.3, 1.7)
		autonomy = cap / maxf(draw / maxf(ref, 0.01), 0.05)
		q_mult = clampf(0.80 + 0.2 * autonomy, 0.80, 1.05)
	var weight := _estimated_weight_g(cat_id, design)
	var temperature := _estimated_temperature_c(cat_id, specs, design, draw)
	return {"has_battery": has_battery, "autonomy": autonomy, "q_mult": q_mult, "draw": draw,
		"weight_g": weight, "temperature_c": temperature, "thermal_load": draw / maxf(Chips.thermal_cap(cat_id, specs) * _thermal_cooling_multiplier(design), 0.1)}
