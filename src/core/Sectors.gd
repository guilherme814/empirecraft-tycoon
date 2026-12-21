class_name Sectors
extends RefCounted
## Contrato entre a simulação e o prédio em corte (equivalente ao sectors_state.json do guia).
## Pura (sem nós): devolve nível do prédio, preset de qualidade e a lista de setores com
## nível, desbloqueio, status, selo e ação de clique. O cenário só lê isto; nada de lógica no 3D.
## status: idle | working | blocked | alert

const GOOD_C := "#10b981"
const INFO_C := "#3b82f6"
const TEAL_C := "#14b8a6"
const WARN_C := "#f59e0b"
const MUTE_C := "#94a3b8"

## id, rótulo, andar, fase mínima (OfficeLayout.stage_for), ação, página aberta
const DEFS := [
	{"id": "workspace", "label": "Baias & Equipe", "floor": 0, "unlock": 0, "click_action": "open_team", "page": "team", "z_index": 10},
	{"id": "lobby_showroom", "label": "Recepção & Vitrine", "floor": 0, "unlock": 0, "click_action": "open_stores", "page": "stores", "z_index": 11},
	{"id": "rd_hardware_lab", "label": "Lab de Hardware & P&D", "floor": 1, "unlock": 1, "click_action": "open_research", "page": "research", "z_index": 21},
	{"id": "servers_room", "label": "Sala de Servidores & SO", "floor": 1, "unlock": 1, "click_action": "open_os_servers", "page": "system", "z_index": 22},
	{"id": "design_meeting", "label": "Design & Reuniões", "floor": 2, "unlock": 2, "click_action": "open_office_design", "page": "products", "z_index": 30},
	{"id": "roof_solar_drone", "label": "Cobertura & Heliponto", "floor": 3, "unlock": 3, "click_action": "open_roof", "page": "office", "z_index": 40},
]

const PRESETS := {"eco": "low", "bal": "balanced", "high": "high"}

## Texto de desbloqueio por fase (reflete OfficeLayout.stage_for: equipe OU nível de escritório).
static func unlock_text(stage: int) -> String:
	match stage:
		1:
			return "6 funcionários ou escritório nv. 3"
		2:
			return "14 funcionários ou escritório nv. 4"
		3:
			return "26 funcionários ou escritório nv. 5"
	return ""

static func stage_of(c: Company) -> int:
	var lvl := 1
	for k in c.office_level:
		lvl = maxi(lvl, int(c.office_level[k]))
	return OfficeLayout.stage_for(c.staff.size(), lvl)

static func state(c: Company, preset_key: String = "bal") -> Dictionary:
	var stage := stage_of(c)
	var out: Array = []
	for d in DEFS:
		var s: Dictionary = (d as Dictionary).duplicate()
		var unlocked := stage >= int(d.unlock)
		s["unlocked"] = unlocked
		s["level"] = clampi(stage - int(d.unlock) + 1, 1, 3) if unlocked else 0
		s["required"] = "" if unlocked else unlock_text(int(d.unlock))
		_status(c, s)
		out.append(s)
	return {"building_level": stage + 1, "active_quality_preset": str(PRESETS.get(preset_key, "balanced")), "sectors": out}

static func find(st: Dictionary, id: String) -> Dictionary:
	for s in st.sectors:
		if str(s.id) == id:
			return s
	return {}

static func _status(c: Company, s: Dictionary) -> void:
	var st := "idle"
	var txt := ""
	var col := MUTE_C
	if not bool(s.unlocked):
		s["status"] = "blocked"
		s["badge_text"] = "BLOQUEADO"
		s["badge_color"] = WARN_C
		return
	match str(s.id):
		"workspace":
			var n := c.staff.size()
			st = "working" if n > 0 else "idle"
			txt = "%d COLAB." % n
			col = INFO_C
		"lobby_showroom":
			var rel := c.released_products()
			var stock := 0
			for p in rel:
				stock += (p as Product).stock
			if not c.stores.is_empty() and not rel.is_empty() and stock <= 0:
				st = "alert"
				txt = "SEM ESTOQUE"
				col = WARN_C
			else:
				st = "working" if not c.stores.is_empty() else "idle"
				txt = "HYPE %d%%" % int(round(c.loyalty))
				col = TEAL_C
		"rd_hardware_lab":
			var lv := 0
			for k in c.research_levels:
				lv += int(c.research_levels[k])
			if c.chip_dev != null:
				st = "working"
				txt = "CHIP EM PROJETO"
				col = INFO_C
			else:
				st = "idle"
				txt = "P&D NV. %d" % lv
				col = INFO_C
		"servers_room":
			var v := int(c.own_os.get("version", 0))
			var dev = c.own_os.get("dev", null)
			if dev != null:
				st = "working"
				txt = "SO v%d EM DESENV." % (v + 1)
				col = GOOD_C
			elif v > 0:
				st = "working"
				txt = "SO v%d" % v
				col = GOOD_C
			else:
				txt = "SEM SO PRÓPRIO"
		"design_meeting":
			var dev_p := c.dev_products()
			if not dev_p.is_empty():
				var p0: Product = dev_p[0]
				st = "working"
				txt = "%d%% %s" % [int(p0.progress() * 100.0), "EM DESENV."]
				col = GOOD_C
			else:
				txt = "LIVRE"
		"roof_solar_drone":
			txt = "NÍVEL %d" % int(s.level)
			col = MUTE_C
	s["status"] = st
	s["badge_text"] = txt
	s["badge_color"] = col

## Assinatura para só reconstruir os selos quando algo mudar.
static func signature(stt: Dictionary) -> String:
	var parts: Array = [str(stt.building_level), str(stt.active_quality_preset)]
	for s in stt.sectors:
		parts.append("%s:%s:%s:%d" % [s.id, s.status, s.badge_text, int(s.level)])
	return "|".join(parts)
