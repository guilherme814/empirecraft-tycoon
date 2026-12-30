class_name CompanyFounding
extends RefCounted
## Fundação da empresa a partir do assistente, e conversão do estado da campanha para/de dados de save.
## Domínio puro: nada de nós nem arquivos. A empresa começa SÓ com o jogador: zero funcionários.

const SAVE_VERSION := 1

## Erros que impedem a fundação (vazio = pode fundar).
static func validate(w: WizardState, cat: CountryCatalog) -> Array[String]:
	var errs: Array[String] = []
	for i in WizardState.STEP_REVIEW:
		var m := w.missing_text(i, cat)
		if m != "":
			errs.append("%s: %s" % [String(WizardState.STEP_NAMES[i]), m])
	if StartOptions.capital(w.capital_id).is_empty():
		errs.append("Capital inicial inválido.")
	if StartOptions.era(w.era_id).is_empty():
		errs.append("Época inicial inválida.")
	return errs

## Cria o estado inicial da campanha. Devolve null se as escolhas forem inválidas.
static func create_state(w: WizardState, cat: CountryCatalog) -> CompanyState:
	if not validate(w, cat).is_empty():
		return null
	var s := CompanyState.new()
	s.founded = true
	s.company_name = w.company_name.strip_edges()
	s.owner_name = w.owner_name.strip_edges()
	s.slogan = w.slogan.strip_edges()
	s.logo_id = w.logo_id
	s.color_id = w.color_id
	s.country_id = w.country_id
	s.region_id = w.region_id
	s.difficulty_id = w.difficulty_id
	s.era_id = w.era_id
	s.hr_seed = hash("%s|%s|%s|%s" % [w.company_name.strip_edges(), w.owner_name.strip_edges(), w.country_id, w.region_id])
	s.start_year = StartOptions.era_year(w.era_id)
	s.money = StartOptions.capital_amount(w.capital_id)
	s.hq_level = 1
	s.founding = w.to_dict()
	var reg := cat.region(w.country_id, w.region_id)
	var where := "%s, %s" % [String(reg.get("city", "")), String(cat.country(w.country_id).get("name", ""))]
	s.notify("Empresa fundada", "%s foi fundada em %s. Você começa sozinho: contrate sua primeira equipe para crescer." % [s.company_name, where])
	return s

## {meta, data} prontos para o SaveManager. `cat` só serve para gravar nomes legíveis no resumo do save.
static func to_save(s: CompanyState, cat: CountryCatalog = null) -> Dictionary:
	var country_name := s.country_id
	var region_name := s.region_id
	if cat != null:
		country_name = String(cat.country(s.country_id).get("name", s.country_id))
		region_name = String(cat.region(s.country_id, s.region_id).get("name", s.region_id))
	var notes: Array = []
	for n in s.notifications:
		notes.append({"id": int(n.id), "title": String(n.title), "text": String(n.text), "day": int(n.day), "read": bool(n.read)})
	var meta := {"company": s.company_name, "owner": s.owner_name, "country": country_name, "region": region_name,
		"logo_id": s.logo_id, "color_id": s.color_id, "day": s.day_index + 1, "year": s.start_year}
	var data := {"version": SAVE_VERSION, "company_name": s.company_name, "owner_name": s.owner_name, "slogan": s.slogan,
		"logo_id": s.logo_id, "color_id": s.color_id, "country_id": s.country_id, "region_id": s.region_id,
		"difficulty_id": s.difficulty_id, "era_id": s.era_id, "start_year": s.start_year, "hr_seed": s.hr_seed, "drafts": s.drafts.duplicate(true), "money": s.money, "day_index": s.day_index, "hq_level": s.hq_level,
		"speed": s.speed, "employees": s.employees.duplicate(true), "notifications": notes, "founding": s.founding,
		"daily_delta": s.daily_delta, "economy": s.economy.duplicate(true), "market_products": s.market_products.duplicate(true),
		"rival_companies": s.rival_companies.duplicate(true), "market_report": s.market_report.duplicate(true),
		"researched_technologies": s.researched_technologies.duplicate(), "research_active": s.research_active.duplicate(true),
		"research_count": s.research_count, "research_queue": s.research_queue.duplicate(true),
		"stock_price": s.stock_price, "stock_change_pct": s.stock_change_pct}
	return {"meta": meta, "data": data}

## Reconstrói o estado a partir de um save. Devolve null se o conteúdo for inválido (nunca estoura).
static func state_from_save(d: Dictionary) -> CompanyState:
	if int(d.get("version", 0)) != SAVE_VERSION:
		return null
	var nm := String(d.get("company_name", "")).strip_edges()
	if nm.length() < WizardState.NAME_MIN or nm.length() > WizardState.NAME_MAX:
		return null
	var s := CompanyState.new()
	s.founded = true
	s.company_name = nm
	s.owner_name = String(d.get("owner_name", ""))
	s.slogan = String(d.get("slogan", ""))
	var lg := String(d.get("logo_id", ""))
	var cl := String(d.get("color_id", ""))
	s.logo_id = lg if BrandCatalog.has_logo(lg) else BrandCatalog.default_logo()
	s.color_id = cl if BrandCatalog.has_color(cl) else BrandCatalog.default_color()
	s.country_id = String(d.get("country_id", ""))
	s.region_id = String(d.get("region_id", ""))
	s.difficulty_id = String(d.get("difficulty_id", ""))
	var eid := String(d.get("era_id", StartOptions.DEFAULT_ERA))
	s.era_id = eid if not StartOptions.era(eid).is_empty() else StartOptions.DEFAULT_ERA
	s.start_year = StartOptions.era_year(s.era_id)
	s.money = int(d.get("money", 0))
	s.day_index = maxi(0, int(d.get("day_index", 0)))
	s.hq_level = maxi(1, int(d.get("hq_level", 1)))
	s.speed = int(d.get("speed", 1)) if int(d.get("speed", 1)) in CompanyState.SPEEDS else 1
	for e in d.get("employees", []):
		if typeof(e) == TYPE_DICTIONARY:
			s.employees.append(_employee_from_save(e))
	s.hr_seed = int(d.get("hr_seed", 0))
	for x in d.get("drafts", []):
		if typeof(x) == TYPE_DICTIONARY and String(x.get("id", "")) != "" and typeof(x.get("selections", null)) == TYPE_DICTIONARY:
			s.drafts.append(x)
	var maxid := 0
	for n in d.get("notifications", []):
		if typeof(n) == TYPE_DICTIONARY:
			s.notifications.append({"id": int(n.get("id", 0)), "title": String(n.get("title", "")), "text": String(n.get("text", "")),
				"day": int(n.get("day", 1)), "read": bool(n.get("read", false))})
			maxid = maxi(maxid, int(n.get("id", 0)))
	s._next_note = maxid + 1
	var f: Variant = d.get("founding", {})
	s.founding = f if typeof(f) == TYPE_DICTIONARY else {}
	s.daily_delta = int(d.get("daily_delta", 0))
	var econ: Variant = d.get("economy", {})
	s.economy = (econ as Dictionary).duplicate(true) if typeof(econ) == TYPE_DICTIONARY else {}
	EconomyLedger.ensure_state(s)
	for p in d.get("market_products", []):
		if typeof(p) == TYPE_DICTIONARY and String(p.get("id", "")) != "" and String(p.get("category", "")) != "":
			s.market_products.append(p.duplicate(true))
	for rival in d.get("rival_companies", []):
		if typeof(rival) == TYPE_DICTIONARY and String(rival.get("id", "")) != "":
			s.rival_companies.append(rival.duplicate(true))
	var mr: Variant = d.get("market_report", {})
	s.market_report = (mr as Dictionary).duplicate(true) if typeof(mr) == TYPE_DICTIONARY else {}
	var researched: Variant = d.get("researched_technologies", [])
	if typeof(researched) == TYPE_ARRAY:
		for tech_id in researched:
			if typeof(tech_id) == TYPE_STRING and not s.researched_technologies.has(String(tech_id)):
				s.researched_technologies.append(String(tech_id))
	var active: Variant = d.get("research_active", {})
	s.research_active = (active as Dictionary).duplicate(true) if typeof(active) == TYPE_DICTIONARY else {}
	s.research_count = 1 if not s.research_active.is_empty() else 0
	var queue: Variant = d.get("research_queue", [])
	if typeof(queue) == TYPE_ARRAY:
		for queued_item in queue:
			if typeof(queued_item) == TYPE_DICTIONARY:
				s.research_queue.append((queued_item as Dictionary).duplicate(true))
	s.stock_price = float(d.get("stock_price", -1.0))
	s.stock_change_pct = float(d.get("stock_change_pct", 0.0))
	return s

## Funcionário vindo do save, com todos os campos validados (nunca confia no arquivo).
static func _employee_from_save(e: Dictionary) -> Dictionary:
	var rid := String(e.get("role_id", ""))
	var out := {"id": String(e.get("id", "")), "name": String(e.get("name", "")), "role": String(e.get("role", HrCatalog.role_name(rid)))}
	if rid != "" and HrCatalog.has_role(rid):
		out["role_id"] = rid
	out["skill"] = clampf(float(e.get("skill", 0.0)), 0.0, 1.0)
	out["salary"] = maxi(0, int(e.get("salary", 0)))
	out["seat"] = int(e.get("seat", -1))
	out["hired_day"] = maxi(0, int(e.get("hired_day", 0)))
	var lk: Variant = e.get("look", {})
	out["look"] = lk if typeof(lk) == TYPE_DICTIONARY else {}
	return out
