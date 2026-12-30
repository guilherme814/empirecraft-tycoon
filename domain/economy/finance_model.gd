class_name FinanceModel
extends RefCounted
## Indicadores derivados do livro-caixa. Métricas de caixa são projetadas pelo ritmo diário do mês atual.

static func monthly_payroll(st: CompanyState) -> int:
	return HrRules.monthly_payroll(st)

static func monthly_fixed_cost(st: CompanyState) -> int:
	EconomyLedger.ensure_state(st)
	var daily := maxi(0, int(st.economy.get("operating_cost_per_day", 0)))
	return monthly_payroll(st) + daily * 30

static func operating_reserve(st: CompanyState) -> int:
	return monthly_payroll(st) * 2 + maxi(0, int(_daily_overhead(st))) * 60 + 10000

static func _daily_overhead(st: CompanyState) -> int:
	EconomyLedger.ensure_state(st)
	return int(st.economy.get("operating_cost_per_day", 0))

static func metrics(st: CompanyState) -> Dictionary:
	EconomyLedger.ensure_state(st)
	var month: Dictionary = st.economy["month"]
	var revenue := int(month.get("revenue", 0))
	var expenses := int(month.get("expenses", 0))
	var cogs := int(month.get("cogs", 0))
	var gross := revenue - cogs
	var net := revenue - expenses
	var gross_margin := float(gross) / float(revenue) if revenue > 0 else 0.0
	var days_elapsed := maxi(1, st.date_today().z)
	var scale := 30.0 / float(days_elapsed)
	var burn_monthly := maxf(0.0, float(expenses - revenue) * scale)
	var fixed_monthly := maxf(0.0, float(expenses - cogs) * scale)
	var runway := -1.0 if burn_monthly <= 0.0 else float(maxi(0, st.money)) / (burn_monthly / 30.0)
	var breakeven := -1
	if gross_margin > 0.001:
		breakeven = int(ceil(fixed_monthly / gross_margin))
	return {"cash": st.money, "revenue_mtd": revenue, "expenses_mtd": expenses,
		"gross_profit_mtd": gross, "net_profit_mtd": net, "gross_margin": gross_margin,
		"break_even_revenue": breakeven, "burn_per_month": int(round(burn_monthly)),
		"runway_days": runway, "days_elapsed_in_month": days_elapsed,
		"operating_reserve": operating_reserve(st), "cash_above_reserve": maxi(0, st.money - operating_reserve(st)),
		"retained_earnings": int(st.economy.get("retained_earnings", 0)),
		"dividend_allowance": int(st.economy.get("dividend_allowance", 0))}

static func health(st: CompanyState) -> String:
	var m := metrics(st)
	if int(m.cash) < int(m.operating_reserve):
		return "critical"
	if float(m.runway_days) >= 0.0 and float(m.runway_days) < 90.0:
		return "warning"
	if int(m.net_profit_mtd) < 0:
		return "watch"
	return "healthy"
