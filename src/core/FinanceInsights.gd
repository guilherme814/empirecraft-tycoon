class_name FinanceInsights
extends RefCounted
## Indicadores financeiros derivados. Não altera o caixa nem o ledger da empresa.

static func cash_runway(cash: float, monthly_burn: float) -> float:
	if monthly_burn <= 0.0:
		return INF
	return maxf(0.0, cash) / monthly_burn

static func break_even_revenue(fixed_costs: float, contribution_margin: float) -> float:
	if contribution_margin <= 0.0:
		return INF
	return maxf(0.0, fixed_costs) / contribution_margin

static func project_cash(cash: float, monthly_net_flow: float, months: int) -> Array:
	var result: Array = []
	var balance := cash
	for month in range(0, maxi(0, months) + 1):
		result.append({"month": month, "cash": balance})
		balance += monthly_net_flow
	return result

static func health(cash: float, monthly_revenue: float, monthly_costs: float, debt: float) -> Dictionary:
	var net := monthly_revenue - monthly_costs
	var margin := net / monthly_revenue if monthly_revenue > 0.0 else 0.0
	var burn := maxf(0.0, -net)
	var runway := cash_runway(cash, burn)
	var debt_ratio := debt / maxf(cash + debt, 1.0)
	var status := "healthy"
	if cash < 0.0 or runway < 1.0:
		status = "critical"
	elif runway < 3.0 or debt_ratio > 0.7:
		status = "warning"
	return {
		"revenue": monthly_revenue, "costs": monthly_costs, "net": net,
		"margin": margin, "burn": burn, "runway_months": runway,
		"debt_ratio": debt_ratio, "status": status
	}

static func validate_ledger(ledger: Dictionary) -> Dictionary:
	var total := 0.0
	var valid := true
	for key in ledger:
		var value := float(ledger[key])
		if not is_finite(value):
			valid = false
		total += value
	return {"valid": valid, "net_result": total, "categories": ledger.size()}
