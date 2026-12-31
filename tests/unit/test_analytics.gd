extends RefCounted
## Séries históricas, precisão tributária, grupos de gráficos e integração da central analítica.

static func _find_chart(dashboard: Dictionary, group_id: String, chart_id: String) -> Dictionary:
	for group in dashboard.get("groups", []):
		if String(group.get("id", "")) != group_id:
			continue
		for chart in group.get("charts", []):
			if String(chart.get("id", "")) == chart_id:
				return chart
	return {}

static func run(t) -> void:
	run_daily_snapshots(t)
	run_monthly_tax(t)
	run_dashboard_model(t)
	run_dashboard_ui(t)

static func run_daily_snapshots(t) -> void:
	var st := CompanyState.new()
	st.founded = true
	st.start_year = 2020
	st.money = 50000
	EconomyLedger.ensure_state(st)
	WorkforceSimulation.ensure_state(st)
	st.employees = [{"id":"night_shift","name":"Operadora","role":"Operadora","role_id":"operator","skill":0.8,"salary":3000,"seat":0}]
	WorkforceSimulation.set_work_schedule(st, "night_shift", "4x3", 10)
	WorkforceSimulation.set_shift(st, "night_shift", "night")
	WorkforceSimulation.step_day(st)
	EconomyLedger.post(st, "sales_revenue", 12000, "Vendas do primeiro dia")
	EconomyLedger.post(st, "cogs", 3000, "Custo de produtos vendidos")
	EconomyLedger.post(st, "marketing", 500, "Campanha")
	st.market_products = [{
		"id": "analytics_phone", "name": "Analytics Phone", "price": 800, "unit_cost": 300,
		"capacity": 15, "quality": 84.0, "awareness": 0.5, "active": true,
		"last_produced": 12, "stock_on_hand": 30, "customer_rating": 4.3
	}]
	st.market_report = {"market_share": 0.24, "market_units": 100, "player_units": 24, "lost_demand": 9,
		"by_category": {"smartphone": {"market_share": 0.24, "player_units": 24, "lost_demand": 9}}}
	var first := AnalyticsSimulation.record_day(st)
	t.eq(int(first.revenue), 12000, "snapshot registra receita a partir do livro-caixa")
	t.eq(int(first.revenue_mtd), 12000, "snapshot inclui receita acumulada do mês")
	t.eq(int(first.expenses_mtd), 3500, "snapshot inclui despesas acumuladas do mês")
	t.eq(int(first.cogs), 3000, "snapshot registra custo dos produtos")
	t.eq(int(first.marketing), 500, "snapshot separa investimento em marketing")
	t.eq(int(first.production_units), 12, "snapshot registra unidades produzidas")
	t.eq(int(first.inventory_units), 30, "snapshot registra estoque acabado")
	t.near(float(first.market_share_pct), 24.0, "participação fica em escala percentual")
	t.eq(int(first.hours_worked), 10, "snapshot registra as horas reais da jornada")
	t.eq(int(first.shift_night), 1, "snapshot registra presença na madrugada")
	t.eq(int(first.schedule_4x3), 1, "snapshot registra a escala semanal")
	t.near(float(first.attendance_rate_pct), 100.0, "taxa de presença usa presentes sobre escalados")
	t.near(float(first.cash_above_reserve), float(maxi(0, st.money - FinanceModel.operating_reserve(st))), "snapshot separa caixa excedente da reserva")
	t.eq(AnalyticsSimulation.daily_history(st).size(), 1, "primeiro snapshot diário armazenado")
	AnalyticsSimulation.record_day(st)
	t.eq(AnalyticsSimulation.daily_history(st).size(), 1, "gravar duas vezes no mesmo dia atualiza sem duplicar")
	st.day_index = 1
	EconomyLedger.post(st, "sales_revenue", 5000, "Vendas do segundo dia")
	var second := AnalyticsSimulation.record_day(st)
	t.eq(int(second.revenue), 5000, "snapshot seguinte isola movimentos do novo dia")
	t.eq(AnalyticsSimulation.daily_history(st).size(), 2, "histórico tem dois dias separados")
	var saved := CompanyFounding.to_save(st)
	var loaded := CompanyFounding.state_from_save(JSON.parse_string(JSON.stringify(saved.data)))
	t.ok(loaded != null, "campanha com analytics é carregada")
	t.eq(AnalyticsSimulation.daily_history(loaded).size(), 2, "série histórica persiste no save")

	var refund_state := CompanyState.new()
	refund_state.start_year = 2020
	EconomyLedger.ensure_state(refund_state)
	EconomyLedger.post(refund_state, "research", 1000, "P&D iniciado")
	var first_cost := AnalyticsSimulation.record_day(refund_state)
	t.eq(int(first_cost.research), 1000, "P&D entra como despesa no dia em que foi pago")
	refund_state.day_index = 1
	EconomyLedger.post(refund_state, "research_refund", 400, "Reembolso parcial")
	var refund_day := AnalyticsSimulation.record_day(refund_state)
	t.eq(int(refund_day.research_refund), 400, "snapshot registra o reembolso aplicado")
	t.eq(int(refund_day.research), -400, "reembolso reverte despesa sem virar faturamento")
	t.eq(int(refund_state.economy.month.research), 600, "soma de despesas diárias concilia com o saldo mensal de P&D")

static func run_monthly_tax(t) -> void:
	var st := CompanyState.new()
	st.founded = true
	st.start_year = 2020
	st.money = 100000
	EconomyLedger.ensure_state(st)
	EconomyLedger.post(st, "sales_revenue", 10000, "Receita")
	EconomyLedger.post(st, "cogs", 2000, "CMV")
	EconomyLedger.post(st, "payroll", 1000, "Folha")
	EconomyLedger.post(st, "overhead", 1000, "Operação")
	var closed := EconomySimulation.close_month(st, {"settings": {
		"corporate_tax_rate": 0.18, "employer_contribution_rate": 0.08
	}})
	t.eq(int(closed.employer_contribution_tax), 80, "contribuição patronal separada")
	t.eq(int(closed.corporate_income_tax), 1080, "imposto corporativo separado")
	t.eq(int(closed.taxes), 1160, "impostos totais conciliam com os componentes")
	var history: Array = st.economy.months
	t.eq(int(history.back().employer_contribution_tax), 80, "contribuição patronal fica no histórico mensal")
	t.eq(int(history.back().corporate_income_tax), 1080, "imposto corporativo fica no histórico mensal")
	var point := AnalyticsSimulation.record_day(st)
	t.eq(int(point.tax), 1160, "snapshot diário captura o pagamento de impostos")
	t.eq(int(point.net_profit), 4840, "resultado diário concilia receita e despesas incluindo tributos")

static func run_dashboard_model(t) -> void:
	var st := CompanyState.new()
	st.founded = true
	st.start_year = 2020
	st.money = 100000
	EconomyLedger.ensure_state(st)
	EconomyLedger.post(st, "sales_revenue", 10000, "Receita")
	EconomyLedger.post(st, "cogs", 2000, "CMV")
	EconomyLedger.post(st, "payroll", 1000, "Folha")
	EconomyLedger.post(st, "overhead", 1000, "Operação")
	st.market_report = {"market_share": 0.24, "market_units": 100, "player_units": 24, "lost_demand": 9,
		"by_category": {"smartphone": {"market_share": 0.24, "player_units": 24, "lost_demand": 9}},
		"rival_units_by_id": {"rival_alpha": 40}}
	st.rival_companies = [{"id":"rival_alpha","name":"Alpha Devices"}]
	EconomySimulation.close_month(st, {"settings": {
		"corporate_tax_rate": 0.18, "employer_contribution_rate": 0.08
	}})
	var ipo := StockMarket.open_ipo(st, 0.20)
	t.ok(bool(ipo.ok), "empresa pode abrir IPO dentro dos limites de caixa")
	AnalyticsSimulation.record_day(st)
	var finance := FinanceModel.metrics(st)
	var dashboard := CompanyAnalytics.dashboard(
		AnalyticsSimulation.daily_history(st), st.economy.months,
		{"cash": st.money, "finance": finance}, 90)
	t.eq((dashboard.groups as Array).size(), 5, "painel separa crescimento, finanças, mercado, operações e pessoas")
	var chart_total := 0
	for group in dashboard.groups:
		chart_total += (group.charts as Array).size()
	t.ok(chart_total >= 35, "central oferece pelo menos 35 gráficos independentes")
	var tax_chart := _find_chart(dashboard, "finance", "tax-payments")
	t.ok(not tax_chart.is_empty(), "gráfico de impostos por tipo existe")
	var tax_series: Array = tax_chart.series
	t.eq(int(round(float(tax_series[0].values[0].value))), 1080, "gráfico separa imposto corporativo real")
	t.eq(int(round(float(tax_series[1].values[0].value))), 80, "gráfico separa contribuição patronal real")
	var liquidity := _find_chart(dashboard, "growth", "liquidity-reserve")
	t.ok(not liquidity.is_empty() and liquidity.series.size() == 2, "gráfico de liquidez compara caixa com reserva")
	var category_share := _find_chart(dashboard, "market", "category-market-share")
	t.ok(not category_share.is_empty() and category_share.series.size() == 1, "gráfico de mercado permite detalhar categorias")
	var rival_chart := _find_chart(dashboard, "operations", "rival-landscape")
	t.ok(not rival_chart.is_empty() and rival_chart.series.size() == 1, "gráfico de concorrência acompanha vendas reais dos rivais")
	var work_schedules := _find_chart(dashboard, "people", "work-schedule-mix")
	t.ok(not work_schedules.is_empty() and work_schedules.series.size() == 4, "gráfico de pessoas acompanha as quatro escalas")
	var tax_ratio := _find_chart(dashboard, "finance", "tax-share")
	t.near(float(tax_ratio.series[0].values[0].value), 11.6, "carga tributária usa total de impostos / receita mensal")
	var stock_price := _find_chart(dashboard, "finance", "stock-price")
	var stock_cap := _find_chart(dashboard, "finance", "stock-market-cap")
	t.ok(stock_price.series[0].values.size() == 1, "cotação aparece apenas após a listagem")
	t.ok(float(stock_cap.series[0].values[0].value) > 0.0, "capitalização acompanha ações em circulação")
	var margin := _find_chart(dashboard, "finance", "profit-margin")
	t.near(float(margin.series[0].values[0].value), 48.4, "margem líquida usa lucro líquido / receita mensal")
	t.eq(int(dashboard.taxes_period), 1160, "KPI do período soma pagamentos reais")
	t.eq(int(dashboard.data_points), 1, "dashboard informa a quantidade real de snapshots")
	var empty := CompanyAnalytics.dashboard([], [], {"cash": 0, "finance": {}}, 30)
	t.eq(int(empty.data_points), 0, "dashboard vazio não cria dados históricos fictícios")

	var long_history := CompanyState.new()
	EconomyLedger.ensure_state(long_history)
	for month_index in 40:
		var year := 2020 + int(month_index / 12)
		var month_number := posmod(month_index, 12) + 1
		EconomyLedger.close_month(long_history, "%02d/%d" % [month_number, year], year, month_number, 0)
	t.eq(long_history.economy.months.size(), 36, "histórico financeiro retém três anos completos")
	t.eq(String(long_history.economy.months.back().label), "04/2023", "histórico de 36 meses mantém os fechamentos mais recentes")

static func run_dashboard_ui(t) -> void:
	var session := GameSession.new()
	session.state.founded = true
	session.state.money = 100000
	var dashboard := AnalyticsDashboard.new()
	dashboard.build(session)
	t.ok(dashboard.find_child("IndicadoresPrincipais", true, false) != null, "central constrói cartões de KPI")
	t.ok(dashboard.find_child("Graficos", true, false) != null, "central constrói área de gráficos")
	t.ok(dashboard.find_child("Periodo_30", true, false) != null, "central permite alterar período")
	dashboard.select_group("finance")
	t.eq(dashboard.active_group, "finance", "seletor abre grupo financeiro")
	dashboard.set_period(30)
	t.eq(dashboard.period_days, 30, "seletor altera a janela de análise")
	dashboard.apply_layout(Vector2(440, 900))
	t.ok(dashboard.compact, "central muda para layout compacto no celular")
	dashboard.free()

	# fluxo real pela HUD: Finanças > Relatórios > Central de gráficos
	var hud_session := GameSession.new()
	hud_session.state.founded = true
	hud_session.state.money = 100000
	var hud := HudRoot.new()
	hud.setup(hud_session)
	hud.layout_for(Vector2(1920, 1080))
	hud.rail.selected.emit("financas")
	hud.dept_screen.section_requested.emit(6)
	var open_button := hud.dept_screen.find_child("AbrirAnalise", true, false) as HudButton
	t.ok(open_button != null, "Finanças > Relatórios expõe o acesso à central")
	if open_button != null:
		open_button.pressed.emit()
		t.ok(hud.analytics.visible and hud.studio.visible == false, "central abre como painel do jogo")
		hud.analytics.close_requested.emit()
		t.ok(not hud.analytics.visible and hud.navstate.dept == "financas" and hud.navstate.section == 6,
			"fechar central retorna ao ponto de navegação anterior")
	hud.free()
