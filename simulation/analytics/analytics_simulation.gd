class_name AnalyticsSimulation
extends RefCounted
## Captura snapshots diários a partir do livro-caixa e do estado da simulação.
## Todos os gráficos usam esta série histórica; nenhum painel recalcula eventos ou inventa valores.

const SCHEMA_VERSION := 1
const MAX_DAILY_POINTS := 1095
const EXPENSE_KINDS := ["cogs", "payroll", "overhead", "marketing", "research", "tax", "hiring_fee", "severance", "interest", "other_expenses"]

static func ensure_state(st: CompanyState) -> void:
	EconomyLedger.ensure_state(st)
	if not st.economy.has("analytics") or typeof(st.economy["analytics"]) != TYPE_DICTIONARY:
		st.economy["analytics"] = {"schema_version": SCHEMA_VERSION, "daily": [], "last_recorded_day": -1}
	var analytics: Dictionary = st.economy["analytics"]
	if typeof(analytics.get("daily", [])) != TYPE_ARRAY:
		analytics["daily"] = []
	if int(analytics.get("schema_version", 0)) != SCHEMA_VERSION:
		analytics["schema_version"] = SCHEMA_VERSION
		analytics["last_recorded_day"] = -1
	st.economy["analytics"] = analytics

## Pode ser chamada mais de uma vez no mesmo dia: o ponto é atualizado, nunca duplicado.
## O fechamento mensal chama este método novamente para refletir os impostos no último dia do mês.
static func record_day(st: CompanyState) -> Dictionary:
	ensure_state(st)
	var analytics: Dictionary = st.economy["analytics"]
	var daily: Array = analytics.get("daily", [])
	var date := st.date_today()
	var tx_day := st.day_index + 1
	var totals := {}
	for kind in ["sales_revenue", "other_income", "cogs", "payroll", "overhead", "marketing",
			"research", "research_refund", "tax", "hiring_fee", "severance", "interest", "other_expenses", "equity_issue", "dividend", "buyback"]:
		totals[kind] = 0
	var cash_in := 0
	var cash_out := 0
	var tx_count := 0
	for transaction in st.economy.get("transactions", []):
		if int(transaction.get("day", -1)) != tx_day:
			continue
		if int(transaction.get("year", -1)) != date.x or int(transaction.get("month", -1)) != date.y:
			continue
		var kind := String(transaction.get("kind", ""))
		var amount := maxi(0, int(transaction.get("amount", 0)))
		if totals.has(kind):
			totals[kind] = int(totals[kind]) + amount
		var delta := int(transaction.get("cash_delta", 0))
		if delta > 0:
			cash_in += delta
		elif delta < 0:
			cash_out += absi(delta)
		tx_count += 1
	var revenue := int(totals.sales_revenue) + int(totals.other_income)
	# Reembolso de P&D é reversão de despesa, não receita. Limita a reversão ao saldo
	# de pesquisa já debitado no mesmo mês, igual ao EconomyLedger.close_month().
	var research_balance_before_day := 0
	var research_refund_applied_today := 0
	for transaction in st.economy.get("transactions", []):
		if int(transaction.get("year", -1)) != date.x or int(transaction.get("month", -1)) != date.y:
			continue
		if int(transaction.get("day", -1)) > tx_day:
			continue
		var transaction_kind := String(transaction.get("kind", ""))
		if transaction_kind == "research":
			research_balance_before_day += maxi(0, int(transaction.get("amount", 0)))
		elif transaction_kind == "research_refund":
			var applied := mini(research_balance_before_day, maxi(0, int(transaction.get("amount", 0))))
			research_balance_before_day -= applied
			if int(transaction.get("day", -1)) == tx_day:
				research_refund_applied_today += applied
	var research_net_today := int(totals.research) - research_refund_applied_today
	var expenses := 0
	for kind in EXPENSE_KINDS:
		expenses += int(totals.get(kind, 0))
	expenses = expenses - int(totals.research) + research_net_today
	var cash_flow := cash_in - cash_out
	if tx_count == 0:
		cash_flow = int(st.economy.get("last_daily_net", st.daily_delta))
	var wf := WorkforceSimulation.report(st)
	var products := 0
	var production_units := 0
	var inventory_units := 0
	var price_total := 0.0
	var quality_total := 0.0
	var rating_total := 0.0
	var awareness_total := 0.0
	var rated_products := 0
	for product in st.market_products:
		if not bool(product.get("active", true)):
			continue
		products += 1
		production_units += int(product.get("last_produced", 0))
		inventory_units += int(product.get("stock_on_hand", 0))
		price_total += float(product.get("price", 0.0))
		quality_total += float(product.get("quality", 0.0))
		awareness_total += float(product.get("awareness", 0.0))
		if float(product.get("customer_rating", 0.0)) > 0.0:
			rating_total += float(product.customer_rating)
			rated_products += 1
	var market := st.market_report
	var categories: Dictionary = market.get("by_category", {})
	var category_market_share := {}
	var category_units := {}
	var category_lost_demand := {}
	for category_id in categories:
		var category_report: Dictionary = categories[category_id]
		category_market_share[String(category_id)] = float(category_report.get("market_share", 0.0)) * 100.0
		category_units[String(category_id)] = int(category_report.get("player_units", 0))
		category_lost_demand[String(category_id)] = int(category_report.get("lost_demand", 0))
	var schedules: Dictionary = wf.get("schedule_distribution", {})
	var rival_units: Dictionary = market.get("rival_units_by_id", {})
	var rival_names := {}
	for rival in st.rival_companies:
		var rival_id := String(rival.get("id", ""))
		rival_names[rival_id] = String(rival.get("name", rival_id))
	var development := ProductDevelopmentSimulation.report(st)
	var active_development: Dictionary = development.get("active", {})
	var operating_reserve := FinanceModel.operating_reserve(st)
	var month_to_date: Dictionary = st.economy.get("month", {})
	var revenue_mtd := int(month_to_date.get("revenue", 0))
	var expenses_mtd := int(month_to_date.get("expenses", 0))
	var stock_snapshot := StockMarket.snapshot(st)
	var company_valuation := StockMarket.valuation(st)
	var report: Dictionary = {
		"day_index": st.day_index, "day": tx_day, "year": date.x, "month": date.y, "day_of_month": date.z,
		"date_label": "%02d/%02d/%04d" % [date.z, date.y, date.x], "cash": st.money,
		"revenue": revenue, "sales_revenue": int(totals.sales_revenue), "other_income": int(totals.other_income),
		"expenses": expenses, "cogs": int(totals.cogs), "payroll": int(totals.payroll),
		"other_expenses": int(totals.other_expenses),
		"revenue_mtd": revenue_mtd, "expenses_mtd": expenses_mtd,
		"net_profit_mtd": revenue_mtd - expenses_mtd,
		"overhead": int(totals.overhead), "marketing": int(totals.marketing), "research": research_net_today, "research_refund": research_refund_applied_today,
		"tax": int(totals.tax), "hiring_fee": int(totals.hiring_fee), "severance": int(totals.severance),
		"interest": int(totals.interest), "equity_issue": int(totals.equity_issue),
		"dividend": int(totals.dividend), "buyback": int(totals.buyback),
		"net_profit": revenue - expenses, "cash_flow": cash_flow, "cash_in": cash_in, "cash_out": cash_out,
		"tax_to_revenue_pct": float(totals.tax) / float(revenue) * 100.0 if revenue > 0 else 0.0,
		"operating_reserve": operating_reserve, "cash_above_reserve": maxi(0, st.money - operating_reserve),
		"company_valuation": company_valuation, "stock_listed": bool(stock_snapshot.get("listed", false)),
		"stock_price": float(stock_snapshot.get("price", 0.0)) if bool(stock_snapshot.get("listed", false)) else 0.0,
		"stock_market_cap": float(stock_snapshot.get("market_cap", 0.0)) if bool(stock_snapshot.get("listed", false)) else 0.0,
		"stock_dividend_yield_pct": float(stock_snapshot.get("dividend_yield_annualized", 0.0)) * 100.0,
		"cash_burn_monthly": int(FinanceModel.metrics(st).get("burn_per_month", 0)),
		"market_share": float(market.get("market_share", 0.0)),
		"market_share_pct": float(market.get("market_share", 0.0)) * 100.0,
		"category_market_share_pct": category_market_share, "category_units": category_units,
		"category_lost_demand": category_lost_demand,
		"rival_units_by_id": rival_units, "rival_names_by_id": rival_names,
		"market_units": int(market.get("market_units", 0)), "player_units": int(market.get("player_units", 0)),
		"lost_demand": int(market.get("lost_demand", 0)), "production_units": production_units,
		"inventory_units": inventory_units, "active_products": products,
		"average_price": price_total / float(products) if products > 0 else 0.0,
		"average_quality": quality_total / float(products) if products > 0 else 0.0,
		"average_awareness": awareness_total / float(products) if products > 0 else 0.0,
		"average_awareness_pct": awareness_total / float(products) * 100.0 if products > 0 else 0.0,
		"average_customer_rating": rating_total / float(rated_products) if rated_products > 0 else 0.0,
		"employees": int(wf.employees), "scheduled_today": int(wf.scheduled_today),
		"attendance_today": int(wf.attendance_today), "hours_worked": int(wf.hours_worked_today),
		"attendance_rate_pct": float(wf.attendance_today) / float(wf.scheduled_today) * 100.0 if int(wf.scheduled_today) > 0 else 0.0,
		"average_weekly_hours": float(wf.average_weekly_hours),
		"production_efficiency_pct": float(wf.production_factor) * 100.0,
		"satisfaction_pct": float(wf.average_satisfaction) * 100.0,
		"fatigue_pct": float(wf.average_fatigue) * 100.0,
		"shift_day": int(wf.shift_attendance.get("morning", 0)),
		"shift_evening": int(wf.shift_attendance.get("evening", 0)),
		"shift_night": int(wf.shift_attendance.get("night", 0)),
		"schedule_4x3": int(schedules.get("4x3", 0)), "schedule_5x2": int(schedules.get("5x2", 0)),
		"schedule_6x1": int(schedules.get("6x1", 0)), "schedule_7x0": int(schedules.get("7x0", 0)),
		"research_progress_pct": float(st.research_active.get("progress", 0.0)) * 100.0,
		"active_product_development": not active_development.is_empty(),
		"product_development_progress_pct": float(active_development.get("progress", 0.0)) * 100.0,
		"product_development_days_remaining": int(active_development.get("remaining_days", 0)),
		"product_development_cost_remaining": int(active_development.get("remaining_cost", 0)),
		"rival_companies": st.rival_companies.size()
	}
	var found := -1
	for i in daily.size():
		if int(daily[i].get("day_index", -1)) == st.day_index:
			found = i
			break
	if found >= 0:
		daily[found] = report
	else:
		daily.append(report)
	daily.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("day_index", 0)) < int(b.get("day_index", 0)))
	while daily.size() > MAX_DAILY_POINTS:
		daily.pop_front()
	analytics["daily"] = daily
	analytics["last_recorded_day"] = maxi(int(analytics.get("last_recorded_day", -1)), st.day_index)
	st.economy["analytics"] = analytics
	return report

static func daily_history(st: CompanyState) -> Array:
	ensure_state(st)
	return (st.economy["analytics"].get("daily", []) as Array).duplicate(true)

static func latest(st: CompanyState) -> Dictionary:
	var history := daily_history(st)
	return (history.back() as Dictionary).duplicate(true) if not history.is_empty() else {}
