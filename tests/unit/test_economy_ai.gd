extends RefCounted
## Economia, mercado, bolsa, pesquisa e decisões da IA. Dados fictícios e versionados.

static func _state(data: Dictionary) -> CompanyState:
	var st := CompanyState.new()
	st.founded = true
	st.company_name = "Nova Tech"
	st.start_year = 2020
	st.money = 1000000
	EconomySimulation.ensure_state(st, data, TechDataLoader.load_catalog())
	return st

static func run(t) -> void:
	print("ECONOMIA-IA: carregando dados")
	var bundle := EconomyDataLoader.load_bundle()
	t.ok(bool(bundle.ok), "JSON de mercado e concorrentes válido: " + str(bundle.errors))
	if not bool(bundle.ok):
		return
	var data: Dictionary = bundle.data
	t.eq((data.categories as Array).size(), 2, "categorias de smartphone e microfone")
	t.eq((data.rivals as Array).size(), 5, "cinco empresas rivais")

	var st := _state(data)
	st.market_products.append({"id":"test_phone","name":"Teste Phone","category":"smartphone","price":600,
		"unit_cost":300,"quality":100.0,"capacity":5,"awareness":1.0,"marketing":0.0,"active":true})
	var report := MarketSimulation.run_day(st, data.categories)
	t.ok(int(report.player_units) <= 5, "vendas respeitam capacidade")
	t.eq(int(report.player_units), 5, "capacidade cinco entrega cinco unidades")
	t.ok(int(report.lost_demand) > 0, "demanda não atendida vira venda perdida")
	t.eq(int(st.economy.month.revenue), 3000, "receita considera só unidades entregues")
	t.eq(int(st.economy.month.cogs), 1500, "custo acompanha unidades entregues")
	t.ok(float(report.market_share) > 0.0 and float(report.market_share) < 1.0, "participação usa vendas realizadas")
	t.eq(int(st.market_products[0].last_units), 5, "produto registra unidades do dia")
	var staffed_market := _state(data)
	staffed_market.employees = [{"id":"operator","name":"Operador","role":"Operador","skill":0.35,"salary":2500}]
	WorkforceSimulation.step_day(staffed_market)
	var staff_factor := WorkforceSimulation.production_factor(staffed_market)
	staffed_market.market_products.append({"id":"staffed_phone","name":"Staffed Phone","category":"smartphone","price":600,
		"unit_cost":300,"quality":80.0,"capacity":10,"awareness":1.0,"marketing":0.0,"active":true})
	MarketSimulation.run_day(staffed_market, data.categories, staff_factor)
	t.eq(int(staffed_market.market_products[0].last_production_capacity), int(floor(10.0 * staff_factor)),
		"mercado usa eficiência real da equipe para limitar a capacidade do produto")
	print("ECONOMIA-IA: mercado concluído")

	var innovator: Dictionary = {}
	for item in data.rivals:
		if String(item.strategy) == "innovator":
			innovator = (item as Dictionary).duplicate(true)
			break
	var finance_state := _state(data)
	finance_state.money = 100000
	EconomyLedger.post(finance_state, "overhead", 1000, "Custo diário")
	var finance_metrics := FinanceModel.metrics(finance_state)
	t.eq(int(finance_metrics.burn_per_month), 30000, "burn mensal projeta o custo diário por trinta dias")
	t.near(float(finance_metrics.runway_days), 99.0, "runway usa o ritmo diário de caixa")
	var reserve := RivalAI.reserve(innovator)
	innovator["cash"] = reserve + 10000
	var context := {"market_share": 0.08, "market_units": 1000, "rival_units_by_id": {}}
	var d1 := RivalAI.decide(innovator, context, 7)
	var d2 := RivalAI.decide(innovator, context, 7)
	t.eq(d1.action, d2.action, "decisão da IA é determinística")
	t.eq(d1.spend, d2.spend, "gasto da IA é determinístico")
	t.ok(int(d1.spend) <= 10000, "IA não gasta acima do caixa excedente")
	t.ok(int(d1.rival.cash) >= reserve, "IA preserva reserva operacional")
	var volume_a := {"capacity": 100, "last_units": 100, "last_demand": 180, "quality": 60, "awareness": 0.4, "price": 100, "unit_cost": 70}
	var volume_b := {"capacity": 100, "last_units": 20, "last_demand": 30, "quality": 60, "awareness": 0.4, "price": 100, "unit_cost": 70}
	t.ok(RivalAI.product_opportunity_score(volume_a, "volume") > RivalAI.product_opportunity_score(volume_b, "volume"),
		"estratégia de volume prioriza produto com procura não atendida")
	var innovation_low := {"capacity": 100, "last_units": 30, "last_demand": 30, "quality": 30, "awareness": 0.4, "price": 100, "unit_cost": 70}
	var innovation_high := {"capacity": 100, "last_units": 30, "last_demand": 30, "quality": 85, "awareness": 0.4, "price": 100, "unit_cost": 70}
	t.ok(RivalAI.product_opportunity_score(innovation_low, "innovator") > RivalAI.product_opportunity_score(innovation_high, "innovator"),
		"estratégia inovadora prioriza produto com maior lacuna de qualidade")
	var specialist: Dictionary = innovator.duplicate(true)
	var specialist_products: Array = specialist.products
	specialist_products[0]["last_units"] = int(specialist_products[0].capacity)
	specialist_products[1]["last_units"] = 0
	specialist["products"] = specialist_products
	var mic_decision := RivalAI.decide(specialist, context, 14)
	t.ok(float(mic_decision.rival.products[1].quality) > float(specialist_products[1].quality),
		"IA seleciona e melhora o microfone subutilizado")
	print("ECONOMIA-IA: IA concorrente concluída")

	var stock_state := _state(data)
	var invalid_ipo := StockMarket.open_ipo(stock_state, 0.90)
	t.ok(not bool(invalid_ipo.ok), "IPO acima de 49% é recusado")
	var revenue_before_ipo := int(stock_state.economy.month.revenue)
	var ipo := StockMarket.open_ipo(stock_state, 0.30)
	t.ok(bool(ipo.ok), "IPO válido é aberto")
	t.eq(int(stock_state.economy.month.revenue), revenue_before_ipo, "captação de ações não é contabilizada como faturamento")
	t.ok(int(ipo.shares) <= int(stock_state.economy.stock.shares_outstanding * 0.49), "free float respeita 49%")
	t.near(StockMarket.market_cap(stock_state), float(stock_state.economy.stock.shares_outstanding) * float(stock_state.economy.stock.price), "capitalização por ações em circulação")
	var buyback := StockMarket.buyback(stock_state, 1000)
	t.ok(bool(buyback.ok), "recompra respeita reserva e funciona")
	t.ok(int(stock_state.economy.stock.shares_float) < int(ipo.shares), "recompra reduz free float")
	EconomyLedger.post(stock_state, "sales_revenue", 100000, "Receita de teste")
	EconomyLedger.post(stock_state, "cogs", 10000, "Custo de teste")
	EconomySimulation.close_month(stock_state, {"settings":{"corporate_tax_rate":0.0,"employer_contribution_rate":0.0}})
	t.ok(int(stock_state.economy.retained_earnings) > 0, "lucro líquido acumula resultado retido")
	var div := StockMarket.pay_dividend(stock_state, 200000)
	t.ok(bool(div.ok) and int(div.amount) <= 54000, "dividendo respeita payout máximo de 60% do lucro mensal")
	var expenses_before_distribution := int(stock_state.economy.month.expenses)
	t.eq(expenses_before_distribution, 0, "dividendos e recompras não reduzem lucro operacional")
	print("ECONOMIA-IA: bolsa concluída")

	var tax_state := _state(data)
	EconomyLedger.post(tax_state, "sales_revenue", 10000, "Vendas")
	EconomyLedger.post(tax_state, "cogs", 2000, "CMV")
	EconomyLedger.post(tax_state, "payroll", 1000, "Folha")
	EconomyLedger.post(tax_state, "overhead", 1000, "Operação")
	var tax_report := EconomySimulation.close_month(tax_state, {"settings":{"corporate_tax_rate":0.18,"employer_contribution_rate":0.08}})
	t.eq(int(tax_report.taxes), 1160, "imposto corporativo e contribuição patronal calculados no fechamento")
	t.eq(int(tax_report.net_profit), 4840, "resultado líquido mensal considera impostos")
	print("ECONOMIA-IA: tributos concluídos")

	var techs := TechDataLoader.load_catalog()
	var research_state := _state(data)
	var blocked := ResearchSimulation.estimate(research_state, techs, "cpu_3nm")
	t.ok(not bool(blocked.ok), "sem equipe não antecipa tecnologia")
	for i in 6:
		research_state.employees.append({"id":"r%d" % i,"name":"Pesquisador","role":"Pesquisador",
			"role_id":"researcher","skill":1.0,"salary":3600})
	var estimate := ResearchSimulation.estimate(research_state, techs, "cpu_3nm")
	t.ok(bool(estimate.ok), "equipe libera projeto futuro com pré-requisitos")
	var before_cash := research_state.money
	var started := ResearchSimulation.start(research_state, techs, "cpu_3nm")
	t.ok(bool(started.ok), "P&D inicia")
	t.ok(int(research_state.research_active.cost) > 0 and research_state.money < before_cash, "investimento em P&D é debitado")
	for i in 250:
		ResearchSimulation.advance_day(research_state, techs)
	t.ok(research_state.research_active.is_empty() and research_state.researched_technologies.has("cpu_3nm"), "pesquisa conclui e persiste tecnologia")
	print("ECONOMIA-IA: P&D concluído")

	var save_state := _state(data)
	save_state.market_products.append({"id":"save_mic","name":"Mic","category":"microphone","price":120,
		"unit_cost":40,"quality":70.0,"capacity":20})
	save_state.researched_technologies.append("cpu_3nm")
	EconomyLedger.post(save_state, "sales_revenue", 1234, "Persistência")
	var pack := CompanyFounding.to_save(save_state)
	var restored := CompanyFounding.state_from_save(pack.data)
	t.ok(restored != null, "save com economia é carregado")
	t.eq(restored.market_products.size(), 1, "ofertas são persistidas")
	t.ok(restored.researched_technologies.has("cpu_3nm"), "tecnologias pesquisadas são persistidas")
	t.eq(int(restored.economy.month.revenue), 1234, "livro-caixa é persistido")
	var legacy: Dictionary = pack.data.duplicate(true)
	for key in ["economy","market_products","rival_companies","market_report","researched_technologies","research_active",
		"research_count","research_queue","stock_price","stock_change_pct"]:
		legacy.erase(key)
	var old_loaded := CompanyFounding.state_from_save(legacy)
	t.ok(old_loaded != null and old_loaded.economy.has("month"), "save v1 antigo ganha estrutura econômica padrão")
	print("ECONOMIA-IA: saves concluídos")

	var session := GameSession.new()
	session.state.founded = true
	session.state.money = 100000
	session.tick(3.1)
	t.eq(session.state.rival_companies.size(), 5, "sessão carrega concorrentes ao iniciar")
	t.eq(session.state.day_index, 1, "simulação integrada ao relógio")
	t.ok(session.state.money < 100000, "operação diária desconta do caixa")
	print("ECONOMIA-IA: sessão integrada concluída")
	var product_dev_state := _state(data)
	product_dev_state.money = 1000000
	product_dev_state.employees = [{"id":"designer_1","name":"Designer","role":"Designer","role_id":"designer","skill":0.9,"salary":3000}]
	var product_offer := {"id":"studio_test_phone","draft_id":"sp_test","name":"Studio Test Phone","category":"smartphone",
		"price":799,"unit_cost":360,"capacity":12,"quality":84.0,"awareness":0.08,"rnd_investment":20000}
	var product_plan := {"total":2,"stages":[{"id":"concept","label":"Conceito","days":2}]}
	var no_team_state := _state(data)
	var no_team_start := ProductDevelopmentSimulation.start(no_team_state, product_offer, product_plan)
	t.ok(not bool(no_team_start.ok), "desenvolvimento bloqueia empresa sem funcionários")
	var dev_start := ProductDevelopmentSimulation.start(product_dev_state, product_offer, product_plan)
	t.ok(bool(dev_start.ok), "desenvolvimento de produto inicia com equipe e reserva suficientes")
	var dev_save := CompanyFounding.to_save(product_dev_state)
	var dev_restored := CompanyFounding.state_from_save(dev_save.data)
	t.ok(dev_restored != null, "save com projeto ativo é carregado")
	if dev_restored != null:
		var restored_report: Dictionary = ProductDevelopmentSimulation.report(dev_restored)
		var restored_project: Dictionary = restored_report.get("active", {})
		t.eq(String(restored_project.get("name", "")), "Studio Test Phone", "projeto ativo persiste dentro da campanha")
		t.eq(int(restored_project.get("remaining_days", 0)), 2, "cronograma de desenvolvimento persiste no save")
	var cash_after_signal := product_dev_state.money
	EconomySimulation.after_day(product_dev_state, data, techs)
	t.ok(product_dev_state.money < cash_after_signal, "parcela diária de P&D é debitada durante o projeto")
	product_dev_state.day_index += 1
	EconomySimulation.after_day(product_dev_state, data, techs)
	var development_report := ProductDevelopmentSimulation.report(product_dev_state)
	t.ok((development_report.active as Dictionary).is_empty(), "projeto sai da fila ativa depois de concluir")
	t.eq(String(development_report.last_completed.status), "released", "conclusão publica e registra o produto")
	var released := false
	for product in product_dev_state.market_products:
		if String(product.get("id", "")) == "studio_test_phone":
			released = true
			t.eq(int(product.get("price", 0)), 799, "produto lançado preserva o preço do Studio")
	t.ok(released, "produto concluído entra no mercado e no inventário")
	print("ECONOMIA-IA: desenvolvimento e lançamento de produto concluídos")
