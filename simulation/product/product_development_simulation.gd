class_name ProductDevelopmentSimulation
extends RefCounted
## Ciclo persistente de desenvolvimento de produtos. O jogo cobra P&D por dia útil,
## pausa quando falta equipe/caixa e publica a oferta somente ao concluir as etapas.

const INITIAL_PAYMENT_RATIO := 0.05
const MAX_PROJECT_DAYS := 3650
const MAX_PROJECT_COST := 1000000000

static func ensure_state(st: CompanyState) -> void:
	EconomyLedger.ensure_state(st)
	if not st.economy.has("product_development") or typeof(st.economy.get("product_development")) != TYPE_DICTIONARY:
		st.economy["product_development"] = {"schema_version": 1, "next_id": 1, "active": {}, "last_completed": {}}

static func start(st: CompanyState, offer: Dictionary, plan: Dictionary) -> Dictionary:
	ensure_state(st)
	var state: Dictionary = st.economy["product_development"]
	if not (state.get("active", {}) as Dictionary).is_empty():
		return {"ok": false, "error": "Já existe um produto em desenvolvimento. Conclua ou cancele o projeto atual."}
	if st.employees.is_empty():
		return {"ok": false, "error": "Contrate pelo menos um funcionário antes de iniciar o desenvolvimento."}
	var product_id := String(offer.get("id", "")).strip_edges()
	var name := String(offer.get("name", "")).strip_edges()
	var category := String(offer.get("category", "")).strip_edges()
	var price := int(offer.get("price", 0))
	var unit_cost := int(offer.get("unit_cost", -1))
	var capacity := int(offer.get("capacity", 0))
	var quality := float(offer.get("quality", -1.0))
	var total_cost := int(offer.get("rnd_investment", 0))
	if product_id == "" or name == "" or category == "" or price <= 0 or unit_cost < 0 or capacity <= 0 or not is_finite(quality) or quality < 0.0 or quality > 100.0:
		return {"ok": false, "error": "A oferta do Studio é inválida. Revise o nome, preço, custo, capacidade e qualidade."}
	if total_cost < 1000 or total_cost > MAX_PROJECT_COST:
		return {"ok": false, "error": "Investimento em P&D fora do limite permitido."}
	var total_days := int(plan.get("total", 0))
	var stages_raw: Variant = plan.get("stages", [])
	if total_days < 1 or total_days > MAX_PROJECT_DAYS or typeof(stages_raw) != TYPE_ARRAY or (stages_raw as Array).is_empty():
		return {"ok": false, "error": "O cronograma de desenvolvimento é inválido."}
	var stages: Array[Dictionary] = []
	var checked_days := 0
	for raw_stage in stages_raw:
		if typeof(raw_stage) != TYPE_DICTIONARY:
			return {"ok": false, "error": "Uma etapa do cronograma é inválida."}
		var stage: Dictionary = raw_stage
		var days := int(stage.get("days", 0))
		if days < 0 or days > MAX_PROJECT_DAYS:
			return {"ok": false, "error": "Duração de etapa inválida."}
		if days <= 0:
			continue
		stages.append({"id": String(stage.get("id", "stage_%d" % stages.size())),
			"label": String(stage.get("label", "Etapa %d" % (stages.size() + 1))), "days": days})
		checked_days += days
	if stages.is_empty() or checked_days != total_days:
		return {"ok": false, "error": "As etapas não correspondem à duração total estimada."}
	var initial_payment := maxi(1, int(ceil(float(total_cost) * INITIAL_PAYMENT_RATIO)))
	var reserve := FinanceModel.operating_reserve(st)
	if st.money - reserve < initial_payment:
		return {"ok": false, "error": "Caixa livre insuficiente para o sinal de P&D. Preserve a reserva operacional."}
	var remaining_cost := total_cost - initial_payment
	var next_id := maxi(1, int(state.get("next_id", 1)))
	var project_id := "dev_%d_%d" % [st.day_index + 1, next_id]
	state["next_id"] = next_id + 1
	var project := {
		"id": project_id, "product_id": product_id, "draft_id": String(offer.get("draft_id", "")),
		"name": name, "offer": offer.duplicate(true), "stages": stages, "stage_index": 0,
		"stage_days_remaining": int(stages[0].days), "current_stage": String(stages[0].label),
		"total_days": total_days, "remaining_days": total_days, "elapsed_days": 0,
		"total_cost": total_cost, "cost_paid": initial_payment, "remaining_cost": remaining_cost,
		"daily_cost": int(ceil(float(remaining_cost) / float(total_days))) if remaining_cost > 0 else 0,
		"progress": 0.0, "status": "active", "last_error": "", "created_day": st.day_index + 1
	}
	EconomyLedger.post(st, "research", initial_payment, "Sinal de desenvolvimento: " + name)
	state["active"] = project
	st.economy["product_development"] = state
	st.notify("Desenvolvimento iniciado", "%s entrou na etapa %s. O P&D será pago conforme o projeto avança." % [name, String(project.current_stage)])
	return {"ok": true, "project": project.duplicate(true)}

## Chamado uma vez por dia pelo orquestrador econômico. O projeto só consome prazo e caixa
## quando a equipe está produtiva; pausas por caixa preservam o progresso existente.
static func step_day(st: CompanyState) -> Dictionary:
	ensure_state(st)
	var state: Dictionary = st.economy["product_development"]
	var project: Dictionary = state.get("active", {})
	if project.is_empty():
		return {"ok": true, "active": false, "completed": false}
	var status := String(project.get("status", "active"))
	if status == "awaiting_release" or status == "release_error":
		return {"ok": true, "active": true, "completed": true, "offer": (project.get("offer", {}) as Dictionary).duplicate(true)}
	var productivity := WorkforceSimulation.production_factor(st)
	if productivity <= 0.0:
		project["status"] = "paused_capacity"
		project["last_error"] = "Sem capacidade produtiva da equipe hoje. O cronograma será retomado quando houver presença."
		state["active"] = project
		st.economy["product_development"] = state
		st.changed.emit()
		return {"ok": true, "active": true, "completed": false, "paused": true}
	var daily_cost := mini(int(project.get("daily_cost", 0)), int(project.get("remaining_cost", 0)))
	if daily_cost > 0 and st.money - FinanceModel.operating_reserve(st) < daily_cost:
		project["status"] = "paused_cash"
		project["last_error"] = "Caixa livre insuficiente para a parcela diária de P&D. Reduza despesas ou aumente a receita."
		state["active"] = project
		st.economy["product_development"] = state
		st.changed.emit()
		return {"ok": true, "active": true, "completed": false, "paused": true}
	if daily_cost > 0:
		EconomyLedger.post(st, "research", daily_cost, "P&D diário: " + String(project.get("name", "Produto")))
		project["cost_paid"] = int(project.get("cost_paid", 0)) + daily_cost
		project["remaining_cost"] = maxi(0, int(project.get("remaining_cost", 0)) - daily_cost)
	project["status"] = "active"
	project["last_error"] = ""
	project["elapsed_days"] = int(project.get("elapsed_days", 0)) + 1
	project["remaining_days"] = maxi(0, int(project.get("remaining_days", 1)) - 1)
	project["stage_days_remaining"] = maxi(0, int(project.get("stage_days_remaining", 1)) - 1)
	project["progress"] = clampf(float(project.elapsed_days) / maxf(1.0, float(project.total_days)), 0.0, 1.0)
	if int(project.stage_days_remaining) <= 0:
		var next_stage := int(project.get("stage_index", 0)) + 1
		var stages: Array = project.get("stages", [])
		if next_stage < stages.size():
			project["stage_index"] = next_stage
			project["stage_days_remaining"] = int(stages[next_stage].get("days", 1))
			project["current_stage"] = String(stages[next_stage].get("label", "Desenvolvimento"))
	if int(project.remaining_days) <= 0:
		project["status"] = "awaiting_release"
		project["current_stage"] = "Lançamento"
		project["progress"] = 1.0
		state["active"] = project
		st.economy["product_development"] = state
		st.changed.emit()
		return {"ok": true, "active": true, "completed": true, "offer": (project.get("offer", {}) as Dictionary).duplicate(true)}
	state["active"] = project
	st.economy["product_development"] = state
	st.changed.emit()
	return {"ok": true, "active": true, "completed": false, "project": project.duplicate(true)}

## Finaliza somente depois que EconomySimulation confirmar que a oferta foi publicada.
static func finish(st: CompanyState, publication: Dictionary) -> void:
	ensure_state(st)
	var state: Dictionary = st.economy["product_development"]
	var project: Dictionary = state.get("active", {})
	if project.is_empty():
		return
	if bool(publication.get("ok", false)):
		state["last_completed"] = {"id": String(project.get("id", "")), "draft_id": String(project.get("draft_id", "")),
			"name": String(project.get("name", "")), "product_id": String(project.get("product_id", "")),
			"completed_day": st.day_index + 1, "total_cost": int(project.get("cost_paid", 0)),
			"status": "released"}
		state["active"] = {}
	else:
		project["status"] = "release_error"
		project["last_error"] = String(publication.get("error", "Não foi possível publicar o produto."))
		state["active"] = project
	st.economy["product_development"] = state
	st.changed.emit()

static func cancel(st: CompanyState) -> Dictionary:
	ensure_state(st)
	var state: Dictionary = st.economy["product_development"]
	var project: Dictionary = state.get("active", {})
	if project.is_empty():
		return {"ok": false, "error": "Não há produto em desenvolvimento."}
	state["last_completed"] = {"id": String(project.get("id", "")), "draft_id": String(project.get("draft_id", "")),
		"name": String(project.get("name", "")), "completed_day": st.day_index + 1,
		"total_cost": int(project.get("cost_paid", 0)), "status": "cancelled"}
	state["active"] = {}
	st.economy["product_development"] = state
	st.notify("Desenvolvimento cancelado", "%s foi cancelado. Os gastos já realizados não são reembolsados." % String(project.get("name", "Produto")))
	return {"ok": true, "cost_paid": int(project.get("cost_paid", 0))}

static func report(st: CompanyState) -> Dictionary:
	ensure_state(st)
	var state: Dictionary = st.economy["product_development"]
	return {"active": (state.get("active", {}) as Dictionary).duplicate(true),
		"last_completed": (state.get("last_completed", {}) as Dictionary).duplicate(true)}
