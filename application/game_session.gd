class_name GameSession
extends RefCounted
## Sessão de jogo: guarda o estado da empresa e o relógio. A interface consulta `state` e envia comandos pelos métodos abaixo.

var state: CompanyState = CompanyState.new()
var seconds_per_day: float = 3.0   # duração de um dia a 1x
var _acc: float = 0.0
var seat_capacity: int = 0          # postos de trabalho da sede (a cena informa); limita a contratação
var _economy_state: CompanyState = null
var _economy_data: Dictionary = {}
var _tech_catalog: TechCatalog = null

func _ensure_economy() -> void:
	if _economy_state == state:
		return
	var bundle := EconomyDataLoader.load_bundle()
	_economy_data = bundle.data if bool(bundle.get("ok", false)) else {}
	_tech_catalog = TechDataLoader.load_catalog()
	EconomySimulation.ensure_state(state, _economy_data, _tech_catalog)
	_economy_state = state

# --- RH

## Avança o tempo de jogo. Chamado uma vez por quadro pela cena (delta em segundos reais).
func tick(delta: float) -> void:
	if state.paused:
		return
	_acc += delta * float(state.speed)
	_ensure_economy()
	while _acc >= seconds_per_day:
		_acc -= seconds_per_day
		EconomySimulation.before_day(state, _economy_data)
		state.advance_day()
		EconomySimulation.after_day(state, _economy_data, _tech_catalog)

# --- comandos (a interface nunca muda o estado por fora)
func cmd_toggle_pause() -> void:
	state.toggle_pause()

func cmd_set_speed(s: int) -> void:
	state.set_speed(s)

func cmd_hire(candidate_id: String) -> Dictionary:
	for c in HrRules.candidates(state):
		if String(c.id) == candidate_id:
			return HrRules.hire(state, c, seat_capacity)
	return {"ok": false, "error": "Candidato indisponível."}

func cmd_fire(employee_id: String) -> Dictionary:
	return HrRules.fire(state, employee_id)

func cmd_set_employee_shift(employee_id: String, shift: String) -> Dictionary:
	_ensure_economy()
	return WorkforceSimulation.set_shift(state, employee_id, shift)

func cmd_set_employee_schedule(employee_id: String, schedule_id: String, hours_per_day: int) -> Dictionary:
	_ensure_economy()
	return WorkforceSimulation.set_work_schedule(state, employee_id, schedule_id, hours_per_day)

func cmd_request_vacation(employee_id: String, days: int) -> Dictionary:
	_ensure_economy()
	return WorkforceSimulation.request_vacation(state, employee_id, days)

func query_workforce_report() -> Dictionary:
	_ensure_economy()
	return WorkforceSimulation.report(state)

func query_customer_reviews(product_id: String = "") -> Array:
	_ensure_economy()
	return CustomerExperience.reviews(state, product_id)

func query_news() -> Array:
	_ensure_economy()
	return NewsSimulation.feed(state)

## API de mercado para a futura etapa de protótipo e fabricação do Studio.
func cmd_start_product_development(offer: Dictionary, plan: Dictionary) -> Dictionary:
	_ensure_economy()
	return ProductDevelopmentSimulation.start(state, offer, plan)

func cmd_cancel_product_development() -> Dictionary:
	_ensure_economy()
	return ProductDevelopmentSimulation.cancel(state)

func query_product_development() -> Dictionary:
	_ensure_economy()
	return ProductDevelopmentSimulation.report(state)

func cmd_publish_product(offer: Dictionary) -> Dictionary:
	_ensure_economy()
	return EconomySimulation.publish_product(state, offer, _economy_data)

func cmd_retire_product(product_id: String) -> bool:
	_ensure_economy()
	return EconomySimulation.retire_product(state, product_id)

func query_inventory() -> Array:
	_ensure_economy()
	var out: Array = []
	for p in state.market_products:
		out.append({"id": String(p.get("id", "")), "name": String(p.get("name", "")),
			"stock_on_hand": int(p.get("stock_on_hand", 0)), "units_produced": int(p.get("units_produced", 0)),
			"units_sold_total": int(p.get("units_sold_total", 0)), "units_lost_total": int(p.get("units_lost_total", 0)),
			"last_units": int(p.get("last_units", 0)), "active": bool(p.get("active", true))})
	return out

func cmd_set_marketing_budget(daily_amount: int) -> Dictionary:
	_ensure_economy()
	return EconomySimulation.set_marketing_budget(state, daily_amount)

func cmd_start_research(tech_id: String) -> Dictionary:
	_ensure_economy()
	return ResearchSimulation.start(state, _tech_catalog, tech_id)

func cmd_cancel_research() -> Dictionary:
	_ensure_economy()
	var result := ResearchSimulation.cancel(state)
	state.changed.emit()
	return result

func cmd_open_ipo(free_float: float = 0.20) -> Dictionary:
	_ensure_economy()
	var shares := int(_economy_data.get("settings", {}).get("starting_shares", StockMarket.DEFAULT_SHARES))
	var result := StockMarket.open_ipo(state, free_float, shares)
	state.changed.emit()
	return result

func cmd_buyback(shares: int) -> Dictionary:
	_ensure_economy()
	var result := StockMarket.buyback(state, shares)
	state.changed.emit()
	return result

func cmd_pay_dividend(amount: int) -> Dictionary:
	_ensure_economy()
	var result := StockMarket.pay_dividend(state, amount)
	state.changed.emit()
	return result

## Consultas imutáveis para painéis financeiros e de mercado.
func query_finance_metrics() -> Dictionary:
	_ensure_economy()
	return FinanceModel.metrics(state)

func query_stock_market() -> Dictionary:
	_ensure_economy()
	return StockMarket.snapshot(state)

func query_market_report() -> Dictionary:
	_ensure_economy()
	return state.market_report.duplicate(true)

func query_rivals() -> Array:
	_ensure_economy()
	return state.rival_companies.duplicate(true)

func query_monthly_history() -> Array:
	_ensure_economy()
	return state.economy.get("months", []).duplicate(true)

## Painel analítico único: dados históricos capturados pela simulação e totais atuais do livro-caixa.
func query_analytics(period_days: int = 90) -> Dictionary:
	_ensure_economy()
	AnalyticsSimulation.record_day(state)
	var daily := AnalyticsSimulation.daily_history(state)
	var monthly: Array = state.economy.get("months", []).duplicate(true)
	var current := {"cash": state.money, "finance": FinanceModel.metrics(state)}
	return CompanyAnalytics.dashboard(daily, monthly, current, period_days)

## Rascunhos de smartphone. O catálogo vem de quem chama (a interface), para a sessão não ler arquivo.
func cmd_save_draft(d: SmartphoneDraft, cat: SmartphoneCatalog) -> Dictionary:
	return DraftBook.save(state, d, cat)

func cmd_delete_draft(id: String) -> bool:
	return DraftBook.remove(state, id)

func cmd_mark_notifications_read() -> void:
	state.mark_all_read()
