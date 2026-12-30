class_name RivalAI
extends RefCounted
## IA concorrente determinística: estratégias distintas, decisões semanais e reserva protegida.

const HISTORY_LIMIT := 30

static func reserve(rival: Dictionary) -> int:
	return maxi(0, int(rival.get("monthly_payroll", 0))) * 2 + maxi(0, int(rival.get("fixed_monthly", 0))) * 2

static func decide(rival: Dictionary, market_report: Dictionary, day: int) -> Dictionary:
	var out: Dictionary = rival.duplicate(true)
	var available := maxi(0, int(out.get("cash", 0)) - reserve(out))
	var strategy := String(out.get("strategy", "balanced"))
	var share := float(market_report.get("market_share", 0.0))
	var action := "hold"
	var spend := 0
	var products: Array = out.get("products", [])
	if products.is_empty() or available < 1000:
		return {"rival": out, "action": "hold", "spend": 0, "reason": "Reserva operacional protegida."}
	var chosen := posmod(int(day / 7), products.size())
	var weakest := INF
	var rotation := chosen
	for i in products.size():
		var candidate: Dictionary = products[i]
		var utilization := float(candidate.get("last_units", 0)) / maxf(1.0, float(candidate.get("capacity", 1)))
		if utilization < weakest - 0.000001 or (is_equal_approx(utilization, weakest) and i == rotation):
			weakest = utilization
			chosen = i
	var p: Dictionary = products[chosen]
	match strategy:
		"value":
			var floor_price := int(ceil(float(p.get("unit_cost", 1)) * 1.18))
			var next_price := maxi(floor_price, int(floor(float(p.get("price", 1)) * 0.985)))
			if next_price < int(p.get("price", 1)):
				p["price"] = next_price
				action = "price_cut"
			elif available >= 2500:
				spend = mini(2500, int(floor(float(available) * 0.02)))
				p["marketing"] = minf(1.0, float(p.get("marketing", 0.0)) + 0.05)
				action = "marketing"
		"premium":
			if float(p.get("quality", 0.0)) >= 70.0:
				p["price"] = int(ceil(float(p.get("price", 1)) * 1.01))
				action = "premium_price"
			elif available >= 5000:
				spend = mini(5000, int(floor(float(available) * 0.02)))
				p["quality"] = minf(100.0, float(p.get("quality", 50.0)) + 1.0)
				action = "quality_upgrade"
		"innovator":
			if available >= 6000:
				spend = mini(6000, int(floor(float(available) * 0.025)))
				p["quality"] = minf(100.0, float(p.get("quality", 50.0)) + 2.0)
				p["unit_cost"] = int(p.get("unit_cost", 1)) + 1
				action = "research"
		"volume":
			if available >= 4000:
				spend = mini(4000, int(floor(float(available) * 0.02)))
				p["capacity"] = int(p.get("capacity", 0)) + 25
				action = "capacity"
		_:
			if share < 0.12 and available >= 3000:
				spend = mini(3000, int(floor(float(available) * 0.02)))
				p["marketing"] = minf(1.0, float(p.get("marketing", 0.0)) + 0.04)
				action = "marketing"
			elif share > 0.25:
				p["price"] = int(ceil(float(p.get("price", 1)) * 1.005))
				action = "margin_price"
	if spend > available:
		spend = available
	if spend > 0:
		out["cash"] = int(out.get("cash", 0)) - spend
		out["monthly_ai_spend"] = int(out.get("monthly_ai_spend", 0)) + spend
	products[chosen] = p
	out["products"] = products
	out["last_action"] = action
	out["last_action_day"] = day
	var history: Array = out.get("ai_history", [])
	history.append({"day": day, "action": action, "spend": spend, "reason": _reason(action)})
	while history.size() > HISTORY_LIMIT:
		history.pop_front()
	out["ai_history"] = history
	return {"rival": out, "action": action, "spend": spend, "reason": _reason(action)}

static func step_all(st: CompanyState, market_report: Dictionary) -> Array:
	var decisions: Array = []
	var units: Dictionary = market_report.get("rival_units_by_id", {})
	var total_units := maxf(1.0, float(market_report.get("market_units", 0)))
	for i in st.rival_companies.size():
		var rival: Dictionary = st.rival_companies[i]
		var local_report := market_report.duplicate(true)
		local_report["market_share"] = float(units.get(String(rival.get("id", "")), 0)) / total_units
		var result := decide(rival, local_report, st.day_index + 1)
		st.rival_companies[i] = result.rival
		if String(result.action) != "hold":
			decisions.append({"rival": String(result.rival.get("name", "")), "action": result.action,
				"spend": int(result.spend), "reason": result.reason})
	return decisions

## Custos recorrentes são debitados antes da próxima decisão discricionária.
static func pay_daily_costs(st: CompanyState) -> void:
	for i in st.rival_companies.size():
		var rival: Dictionary = st.rival_companies[i]
		var daily := int(ceil(float(int(rival.get("monthly_payroll", 0)) + int(rival.get("fixed_monthly", 0))) / 30.0))
		rival["cash"] = int(rival.get("cash", 0)) - daily
		rival["monthly_operating_costs"] = int(rival.get("monthly_operating_costs", 0)) + daily
		st.rival_companies[i] = rival

static func _reason(action: String) -> String:
	match action:
		"price_cut": return "Reduzir preço para ganhar volume."
		"marketing": return "Aumentar consciência de marca e procura."
		"premium_price": return "Monetizar posicionamento premium."
		"quality_upgrade", "research": return "Investir em diferenciação tecnológica."
		"capacity": return "Expandir capacidade para atender mais procura."
		"margin_price": return "Ajustar preço após ganhar participação."
	return "Preservar caixa e reserva operacional."
