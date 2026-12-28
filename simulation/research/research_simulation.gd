class_name ResearchSimulation
extends RefCounted
## P&D com pré-requisitos, equipe habilitada, custo upfront e progresso diário.

static func initialize_known(st: CompanyState, techs: TechCatalog) -> void:
	if techs == null or not techs.is_valid():
		return
	var known: Array[String] = st.researched_technologies.duplicate()
	for tech in techs.all_techs():
		var id := String(tech.get("id", ""))
		if int(tech.get("year", 9999)) <= st.start_year and not known.has(id):
			known.append(id)
	st.researched_technologies = known

static func estimate(st: CompanyState, techs: TechCatalog, tech_id: String) -> Dictionary:
	if techs == null:
		return {"ok": false, "error": "Catálogo de tecnologias indisponível."}
	var tech := techs.tech(tech_id)
	if tech.is_empty():
		return {"ok": false, "error": "Tecnologia desconhecida."}
	if st.researched_technologies.has(tech_id):
		return {"ok": false, "error": "Tecnologia já pesquisada."}
	var efficiency := float(ResearchEfficiency.from_state(st).total)
	var status := TechAvailability.status(int(tech.year), st.date_today().x, efficiency)
	if status != "early":
		return {"ok": false, "error": "A tecnologia ainda não pode ser antecipada pela equipe atual."}
	for req in tech.get("requires", []):
		if not st.researched_technologies.has(String(req)):
			return {"ok": false, "error": "Pré-requisito pendente: %s." % String(techs.tech(String(req)).get("name", req))}
	var years := TechAvailability.years_early(int(tech.year), st.date_today().x)
	var factor := TechAvailability.early_cost_factor(int(tech.year), st.date_today().x)
	var base_cost := 18000 + years * 9000
	var base_days := 35 + years * 18
	return {"ok": true, "tech_id": tech_id, "name": String(tech.name), "cost": int(ceil(float(base_cost) * factor)),
		"days": int(ceil(float(base_days) * factor)), "efficiency": efficiency, "years_early": years}

static func start(st: CompanyState, techs: TechCatalog, tech_id: String) -> Dictionary:
	if not st.research_active.is_empty():
		return {"ok": false, "error": "Já existe uma pesquisa em andamento."}
	var estimate_result := estimate(st, techs, tech_id)
	if not bool(estimate_result.get("ok", false)):
		return estimate_result
	var cost := int(estimate_result.cost)
	if st.money < cost:
		return {"ok": false, "error": "Caixa insuficiente para financiar o projeto de P&D."}
	EconomyLedger.post(st, "research", cost, "Início de P&D: " + String(estimate_result.name))
	st.research_active = {"tech_id": tech_id, "name": String(estimate_result.name), "total_days": int(estimate_result.days),
		"remaining_days": int(estimate_result.days), "cost": cost, "progress": 0.0}
	st.research_count = 1
	st.notify("Pesquisa iniciada", "%s: prazo-base de %d dias." % [String(estimate_result.name), int(estimate_result.days)])
	return {"ok": true, "project": st.research_active.duplicate(true)}

static func advance_day(st: CompanyState, techs: TechCatalog) -> void:
	if st.research_active.is_empty():
		return
	var efficiency := float(ResearchEfficiency.from_state(st).total)
	if efficiency <= 0.0:
		return
	var active := st.research_active
	active["remaining_days"] = maxi(0, int(active.get("remaining_days", 1)) - maxi(1, int(round(efficiency * 2.0))))
	active["progress"] = 1.0 - float(active.remaining_days) / maxf(1.0, float(active.total_days))
	if int(active.remaining_days) <= 0:
		var id := String(active.tech_id)
		if not st.researched_technologies.has(id):
			st.researched_technologies.append(id)
		st.research_active = {}
		st.research_count = 0
		st.notify("Tecnologia pesquisada", String(active.get("name", id)) + " foi concluída e adicionada ao portfólio tecnológico.")
	else:
		st.research_active = active
		st.research_count = 1

static func cancel(st: CompanyState) -> Dictionary:
	if st.research_active.is_empty():
		return {"ok": false, "error": "Não há pesquisa ativa."}
	var active := st.research_active
	var progress := clampf(float(active.get("progress", 0.0)), 0.0, 1.0)
	var refund := int(floor(float(active.get("cost", 0)) * (1.0 - progress) * 0.5))
	st.research_active = {}
	st.research_count = 0
	if refund > 0:
		EconomyLedger.post(st, "research_refund", refund, "Reembolso parcial de P&D")
	return {"ok": true, "refund": refund}
