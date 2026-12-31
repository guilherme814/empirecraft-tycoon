class_name EconomySimulation
extends RefCounted
## Orquestra mercado, operações diárias, impostos mensais, bolsa, P&D e IA concorrente.

static func ensure_state(st: CompanyState, data: Dictionary, techs: TechCatalog) -> void:
	EconomyLedger.ensure_state(st)
	var settings: Dictionary = data.get("settings", {})
	st.economy["operating_cost_per_day"] = maxi(0, int(settings.get("operating_cost_per_day", 220)))
	if st.rival_companies.is_empty():
		for rival_data in data.get("rivals", []):
			if typeof(rival_data) == TYPE_DICTIONARY:
				st.rival_companies.append((rival_data as Dictionary).duplicate(true))
	ResearchSimulation.initialize_known(st, techs)
	WorkforceSimulation.ensure_state(st)
	CustomerExperience.ensure_state(st)
	NewsSimulation.ensure_state(st)
	ProductDevelopmentSimulation.ensure_state(st)
	AnalyticsSimulation.ensure_state(st)

## Fecha o mês anterior antes de avançar para o primeiro dia do mês seguinte.
static func before_day(st: CompanyState, data: Dictionary) -> void:
	if not st.founded:
		return
	var next_date := st.civil_date(st.day_index + 1)
	if st.day_index <= 0 or next_date.z != 1:
		return
	close_month(st, data)
	AnalyticsSimulation.record_day(st) # atualiza o último dia com os tributos do fechamento

static func after_day(st: CompanyState, data: Dictionary, techs: TechCatalog) -> void:
	if not st.founded:
		return
	var cash_before := st.money
	ResearchSimulation.advance_day(st, techs)
	var overhead := maxi(0, int(st.economy.get("operating_cost_per_day", 0)))
	if overhead > 0:
		EconomyLedger.post(st, "overhead", overhead, "Despesas operacionais diárias")
	run_marketing(st)
	WorkforceSimulation.step_day(st)
	var workforce_factor := WorkforceSimulation.production_factor(st)
	var development := ProductDevelopmentSimulation.step_day(st)
	if bool(development.get("completed", false)):
		var publication := publish_product(st, development.get("offer", {}), data)
		ProductDevelopmentSimulation.finish(st, publication)
	var report := MarketSimulation.run_day(st, data.get("categories", []), workforce_factor)
	st.economy["last_workforce_production_factor"] = workforce_factor
	CustomerExperience.record_day(st)
	RivalAI.pay_daily_costs(st)
	if (st.day_index + 1) % 7 == 0:
		var changes := RivalAI.step_all(st, report)
		if not changes.is_empty():
			st.economy["last_rival_actions"] = changes
		NewsSimulation.step_week(st)
	st.economy["last_daily_net"] = st.money - cash_before
	AnalyticsSimulation.record_day(st)

static func close_month(st: CompanyState, data: Dictionary) -> Dictionary:
	EconomyLedger.ensure_state(st)
	var month: Dictionary = st.economy["month"]
	var settings: Dictionary = data.get("settings", {})
	var revenue := int(month.get("revenue", 0))
	var expenses_before_tax := int(month.get("expenses", 0))
	var payroll := int(month.get("payroll", 0))
	var taxable_profit := maxi(0, revenue - expenses_before_tax)
	var employer_tax := int(round(float(payroll) * clampf(float(settings.get("employer_contribution_rate", 0.08)), 0.0, 0.5)))
	var corporate_rate := _corporate_tax_rate(st, settings)
	var corporate_tax := int(round(float(taxable_profit) * clampf(corporate_rate, 0.0, 0.6)))
	var taxes := employer_tax + corporate_tax
	if taxes > 0:
		EconomyLedger.post(st, "tax", taxes, "Contribuições e imposto sobre lucro")
	var net := revenue - int(st.economy["month"].expenses)
	var month_before_close: Dictionary = st.economy["month"]
	month_before_close["employer_contribution_tax"] = employer_tax
	month_before_close["corporate_income_tax"] = corporate_tax
	month_before_close["taxes"] = taxes
	st.economy["month"] = month_before_close
	st.economy["retained_earnings"] = int(st.economy.get("retained_earnings", 0)) + net
	st.economy["last_month_profit"] = net
	st.economy["dividend_allowance"] = int(floor(float(maxi(0, net)) * StockMarket.MAX_PAYOUT_RATIO))
	var date := st.date_today()
	var share := float(st.market_report.get("market_share", 0.0))
	StockMarket.revalue_monthly(st, net, share)
	var closed := EconomyLedger.close_month(st, "%02d/%d" % [date.y, date.x], date.x, date.y, net)
	closed["taxes"] = taxes
	closed["employer_contribution_tax"] = employer_tax
	closed["corporate_income_tax"] = corporate_tax
	var month_history: Array = st.economy.get("months", [])
	if not month_history.is_empty():
		var last_record: Dictionary = month_history.back()
		last_record["taxes"] = taxes
		last_record["employer_contribution_tax"] = employer_tax
		last_record["corporate_income_tax"] = corporate_tax
		month_history[month_history.size() - 1] = last_record
		st.economy["months"] = month_history
	st.economy["last_month"] = closed
	if net < 0:
		st.notify("Fechamento mensal negativo", "Resultado do mês: %s. Revise custos, equipe e preços." % MoneyText.usd(net))
	else:
		st.notify("Fechamento mensal concluído", "Resultado do mês: %s." % MoneyText.usd(net))
	return closed

static func _corporate_tax_rate(st: CompanyState, settings: Dictionary) -> float:
	var fallback := clampf(float(settings.get("corporate_tax_rate", 0.18)), 0.0, 0.6)
	if st.country_id == "" or st.region_id == "":
		return fallback
	var catalog := WorldDataLoader.load_catalog()
	var region := catalog.region(st.country_id, st.region_id)
	if region.is_empty():
		return fallback
	return clampf(float(region.get("values", {}).get("corporate_tax", fallback * 100.0)) / 100.0, 0.0, 0.6)

static func publish_product(st: CompanyState, product: Dictionary, data: Dictionary = {}) -> Dictionary:
	var id := String(product.get("id", "")).strip_edges()
	var name := String(product.get("name", "")).strip_edges()
	var category := String(product.get("category", "")).strip_edges()
	var price := int(product.get("price", 0))
	var cost := int(product.get("unit_cost", -1))
	var capacity := int(product.get("capacity", 0))
	var quality := float(product.get("quality", 0.0))
	if id == "" or name == "" or category == "" or price <= 0 or cost < 0 or capacity <= 0 or not is_finite(quality) or quality < 0.0 or quality > 100.0:
		return {"ok": false, "error": "Oferta inválida: confira ID, nome, categoria, preço, custo, capacidade e qualidade."}
	var category_found := false
	for category_cfg in data.get("categories", []):
		if String(category_cfg.get("id", "")) == category:
			category_found = true
			break
	if not category_found:
		return {"ok": false, "error": "Categoria não está configurada no mercado."}
	for current in st.market_products:
		if String(current.get("id", "")) == id:
			return {"ok": false, "error": "Já existe um produto com esse ID."}
	var p := {"id": id, "name": name, "category": category, "price": price, "unit_cost": cost,
		"capacity": capacity, "quality": quality, "awareness": clampf(float(product.get("awareness", 0.1)), 0.0, 1.0),
		"marketing": 0.0, "active": true, "lifetime_units": 0, "last_units": 0}
	st.market_products.append(p)
	st.notify("Produto entrou no mercado", "%s está disponível para venda." % name)
	return {"ok": true, "product": p}

static func retire_product(st: CompanyState, product_id: String) -> bool:
	for i in st.market_products.size():
		if String(st.market_products[i].get("id", "")) == product_id:
			st.market_products[i]["active"] = false
			st.changed.emit()
			return true
	return false

static func set_marketing_budget(st: CompanyState, amount: int) -> Dictionary:
	EconomyLedger.ensure_state(st)
	var value := maxi(0, amount)
	var safe_limit := int(floor(float(maxi(0, st.money - FinanceModel.operating_reserve(st))) / 30.0))
	if value > safe_limit:
		return {"ok": false, "error": "Orçamento acima do limite diário seguro; a reserva operacional seria comprometida."}
	st.economy["marketing_daily_budget"] = value
	st.changed.emit()
	return {"ok": true, "daily_budget": value}

static func run_marketing(st: CompanyState) -> void:
	var budget := maxi(0, int(st.economy.get("marketing_daily_budget", 0)))
	if budget <= 0:
		return
	var has_growth_room := false
	for p in st.market_products:
		if bool(p.get("active", true)) and float(p.get("marketing", 0.0)) < 1.0:
			has_growth_room = true
			break
	if not has_growth_room:
		return
	var spend := mini(budget, maxi(0, st.money - FinanceModel.operating_reserve(st)))
	if spend <= 0:
		return
	EconomyLedger.post(st, "marketing", spend, "Marketing diário")
	for i in st.market_products.size():
		if bool(st.market_products[i].get("active", true)):
			st.market_products[i]["marketing"] = minf(1.0, float(st.market_products[i].get("marketing", 0.0)) + 0.005)
