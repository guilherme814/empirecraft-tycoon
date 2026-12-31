class_name CompanyAnalytics
extends RefCounted
## Projeções puras para painéis. Não executa simulação: converte snapshots e fechamentos contábeis em séries gráficas.

const PERIODS := [
	{"id": 30, "label": "30 dias"},
	{"id": 90, "label": "90 dias"},
	{"id": 365, "label": "12 meses"},
	{"id": 1095, "label": "Tudo"},
]

static func _date_label(point: Dictionary) -> String:
	return String(point.get("date_label", "%02d/%04d" % [
		int(point.get("month", 1)), int(point.get("year", 0))]))

static func _series(points: Array, key: String, label: String) -> Dictionary:
	var values: Array[Dictionary] = []
	for point in points:
		values.append({"label": _date_label(point), "value": float(point.get(key, 0.0))})
	return {"label": label, "values": values}

static func _monthly_series(points: Array, key: String, label: String) -> Dictionary:
	var values: Array[Dictionary] = []
	for point in points:
		var month_label := String(point.get("label", "%02d/%d" % [
			int(point.get("month_number", point.get("month", 1))), int(point.get("year", 0))]))
		values.append({"label": month_label, "value": float(point.get(key, 0.0))})
	return {"label": label, "values": values}

static func _monthly_ratio(points: Array, numerator: String, denominator: String, label: String) -> Dictionary:
	var values: Array[Dictionary] = []
	for point in points:
		var month_label := String(point.get("label", "%02d/%d" % [
			int(point.get("month_number", point.get("month", 1))), int(point.get("year", 0))]))
		var base := float(point.get(denominator, 0.0))
		var value := float(point.get(numerator, 0.0)) / base * 100.0 if base > 0.0 else 0.0
		values.append({"label": month_label, "value": value})
	return {"label": label, "values": values}

static func _cumulative_series(points: Array, key: String, label: String) -> Dictionary:
	var values: Array[Dictionary] = []
	var running_total := 0.0
	for point in points:
		running_total += float(point.get(key, 0.0))
		values.append({"label": _date_label(point), "value": running_total})
	return {"label": label, "values": values}

static func _category_series(points: Array, category_id: String, value_key: String, label: String) -> Dictionary:
	var values: Array[Dictionary] = []
	for point in points:
		var by_category: Dictionary = point.get(value_key, {})
		values.append({"label": _date_label(point), "value": float(by_category.get(category_id, 0.0))})
	return {"label": label, "values": values}

static func _chart(id: String, title: String, subtitle: String, kind: String, value_format: String, series: Array) -> Dictionary:
	return {"id": id, "title": title, "subtitle": subtitle, "kind": kind, "format": value_format, "series": series}

static func _slice(history: Array, days: int) -> Array:
	var out: Array = []
	var start := maxi(0, history.size() - days)
	for i in range(start, history.size()):
		out.append((history[i] as Dictionary).duplicate(true))
	return out

static func _sum_key(points: Array, key: String) -> int:
	var total := 0
	for point in points:
		total += int(point.get(key, 0))
	return total

static func _latest_value(points: Array, key: String) -> float:
	return float(points.back().get(key, 0.0)) if not points.is_empty() else 0.0

static func _previous_delta(points: Array, key: String) -> float:
	if points.size() < 2:
		return 0.0
	return float(points.back().get(key, 0.0)) - float(points[points.size() - 2].get(key, 0.0))

static func _category_chart_series(daily: Array) -> Array:
	var ids := {}
	for point in daily:
		var shares: Dictionary = point.get("category_market_share_pct", {})
		for category_id in shares:
			ids[String(category_id)] = true
	var ordered: Array = ids.keys()
	ordered.sort()
	var series: Array = []
	for category_id in ordered:
		series.append(_category_series(daily, String(category_id), "category_market_share_pct", String(category_id)))
	return series

static func _rival_chart_series(daily: Array) -> Array:
	var names := {}
	for point in daily:
		var rival_names: Dictionary = point.get("rival_names_by_id", {})
		for rival_id in rival_names:
			names[String(rival_id)] = String(rival_names[rival_id])
	var ordered: Array = names.keys()
	ordered.sort()
	var series: Array = []
	for rival_id in ordered:
		series.append(_category_series(daily, String(rival_id), "rival_units_by_id", String(names[rival_id])))
	return series

static func _listed_series(daily: Array, value_key: String, label: String) -> Dictionary:
	var values: Array[Dictionary] = []
	for point in daily:
		if not bool(point.get("stock_listed", false)):
			continue
		values.append({"label": _date_label(point), "value": float(point.get(value_key, 0.0))})
	return {"label": label, "values": values}

static func dashboard(daily_history: Array, monthly_history: Array, current: Dictionary, period_days: int = 90) -> Dictionary:
	var days := clampi(period_days, 1, 1095)
	var daily := _slice(daily_history, days)
	var monthly := _slice(monthly_history, maxi(1, int(round(float(days) / 30.4167))))
	var finance: Dictionary = current.get("finance", {})
	var latest: Dictionary = daily.back() if not daily.is_empty() else {}
	var revenue := int(finance.get("revenue_mtd", 0))
	var expenses := int(finance.get("expenses_mtd", 0))
	var net_profit := int(finance.get("net_profit_mtd", revenue - expenses))
	var taxes_period := _sum_key(daily, "tax")
	var taxes_revenue := 0
	for item in daily:
		taxes_revenue += int(item.get("revenue", 0))
	var tax_rate := float(taxes_period) / float(taxes_revenue) * 100.0 if taxes_revenue > 0 else 0.0
	var share := _latest_value(daily, "market_share") * 100.0
	var period_start := String(daily.front().get("date_label", "—")) if not daily.is_empty() else "—"
	var period_end := String(daily.back().get("date_label", "—")) if not daily.is_empty() else "—"
	var kpis := [
		{"id": "cash", "label": "Caixa disponível", "value": int(current.get("cash", 0)), "format": "money", "delta": _previous_delta(daily, "cash")},
		{"id": "valuation", "label": "Valor estimado da empresa", "value": _latest_value(daily, "company_valuation"), "format": "money", "delta": _previous_delta(daily, "company_valuation")},
		{"id": "revenue", "label": "Receita do mês", "value": revenue, "format": "money", "delta": _previous_delta(daily, "revenue_mtd")},
		{"id": "net_profit", "label": "Resultado do mês", "value": net_profit, "format": "money", "delta": _previous_delta(daily, "net_profit_mtd")},
		{"id": "taxes", "label": "Impostos no período", "value": taxes_period, "format": "money", "delta": _previous_delta(daily, "tax")},
		{"id": "market_share", "label": "Participação de mercado", "value": share, "format": "percent", "delta": _previous_delta(daily, "market_share") * 100.0},
		{"id": "employees", "label": "Funcionários", "value": int(latest.get("employees", 0)), "format": "integer", "delta": _previous_delta(daily, "employees")},
		{"id": "inventory", "label": "Estoque acabado", "value": int(latest.get("inventory_units", 0)), "format": "integer", "delta": _previous_delta(daily, "inventory_units")},
		{"id": "efficiency", "label": "Eficiência produtiva", "value": float(latest.get("production_efficiency_pct", 0.0)), "format": "percent", "delta": _previous_delta(daily, "production_efficiency_pct")},
		{"id": "tax_burden", "label": "Carga tributária", "value": tax_rate, "format": "percent", "delta": 0.0},
		{"id": "gross_margin", "label": "Margem bruta", "value": float(finance.get("gross_margin", 0.0)) * 100.0, "format": "percent", "delta": 0.0},
		{"id": "monthly_burn", "label": "Queima mensal", "value": int(finance.get("burn_per_month", 0)), "format": "money", "delta": 0.0},
		{"id": "runway", "label": "Autonomia de caixa", "value": float(finance.get("runway_days", -1.0)), "format": "runway", "delta": 0.0}
	]
	var groups: Array[Dictionary] = []

	var growth: Array[Dictionary] = [
		_chart("cash-balance", "Caixa e liquidez", "Saldo em caixa ao final de cada dia.", "area", "money", [_series(daily, "cash", "Caixa")]),
		_chart("income-statement", "Receita, despesas e resultado", "Fluxo diário reconhecido pelo livro-caixa.", "line", "money", [
			_series(daily, "revenue", "Receita"), _series(daily, "expenses", "Despesas"), _series(daily, "net_profit", "Resultado")]),
		_chart("monthly-growth", "Crescimento mensal", "Receita e lucro líquido por fechamento contábil.", "bar", "money", [
			_monthly_series(monthly, "revenue", "Receita"), _monthly_series(monthly, "net_profit", "Lucro líquido")]),
		_chart("cashflow", "Entradas e saídas de caixa", "Movimentação de caixa, incluindo operações e capital.", "bar", "money", [
			_series(daily, "cash_in", "Entradas"), _series(daily, "cash_out", "Saídas")]),
		_chart("products-growth", "Portfólio ativo", "Quantidade de SKUs próprios publicados e disponíveis.", "line", "integer", [
			_series(daily, "active_products", "Produtos ativos")]),
		_chart("liquidity-reserve", "Liquidez e reserva operacional", "Compara o caixa disponível à reserva financeira mínima.", "area", "money", [
			_series(daily, "cash", "Caixa"), _series(daily, "operating_reserve", "Reserva operacional")]),
		_chart("cumulative-performance", "Receita e resultado acumulados", "Acúmulo diário dos movimentos registrados nesta janela.", "line", "money", [
			_cumulative_series(daily, "revenue", "Receita acumulada"), _cumulative_series(daily, "net_profit", "Resultado acumulado")])
	]
	groups.append({"id": "growth", "label": "Crescimento", "charts": growth})

	var finance_charts: Array[Dictionary] = [
		_chart("tax-payments", "Impostos e contribuições", "Valores efetivamente contabilizados nos fechamentos mensais.", "bar", "money", [
			_monthly_series(monthly, "corporate_income_tax", "Imposto corporativo"),
			_monthly_series(monthly, "employer_contribution_tax", "Contribuição patronal")]),
		_chart("tax-share", "Carga tributária efetiva", "Impostos pagos divididos pela receita de cada mês.", "line", "percent", [
			_monthly_ratio(monthly, "taxes", "revenue", "Impostos / receita")]),
		_chart("expense-mix", "Composição das despesas", "Custos de venda, folha, operação, marketing, P&D e tributos.", "bar", "money", [
			_monthly_series(monthly, "cogs", "Custo de produtos"), _monthly_series(monthly, "payroll", "Folha"),
			_monthly_series(monthly, "overhead", "Operação"), _monthly_series(monthly, "marketing", "Marketing"),
			_monthly_series(monthly, "research", "P&D"), _monthly_series(monthly, "tax", "Impostos"), _monthly_series(monthly, "other_expenses", "Outras despesas")]),
		_chart("payroll-trend", "Folha mensal", "Custo efetivamente pago em salários no fechamento de cada mês.", "bar", "money", [
			_monthly_series(monthly, "payroll", "Folha")]),
		_chart("profit-margin", "Margem líquida", "Resultado líquido dividido pela receita de cada mês.", "line", "percent", [
			_monthly_ratio(monthly, "net_profit", "revenue", "Margem líquida")]),
		_chart("employer-cost-rate", "Contribuição patronal sobre a folha", "Contribuição patronal dividida pelos salários registrados no mês.", "line", "percent", [
			_monthly_ratio(monthly, "employer_contribution_tax", "payroll", "Contribuição / folha")]),
		_chart("cash-buffer", "Caixa acima da reserva", "Margem financeira disponível depois de preservar a reserva operacional.", "area", "money", [
			_series(daily, "cash_above_reserve", "Caixa excedente")]),
		_chart("company-valuation", "Valor estimado da empresa", "Estimativa interna: caixa mais lucro líquido mensal positivo capitalizado.", "line", "money", [
			_series(daily, "company_valuation", "Valuation")]),
		_chart("stock-price", "Cotação por ação", "Série disponível apenas a partir do IPO.", "line", "money", [
			_listed_series(daily, "stock_price", "Preço da ação")]),
		_chart("stock-market-cap", "Capitalização de mercado", "Ações em circulação multiplicadas pela cotação.", "area", "money", [
			_listed_series(daily, "stock_market_cap", "Market cap")]),
		_chart("dividend-yield", "Dividend yield anualizado", "Rendimento anualizado baseado no último dividendo e free float.", "line", "percent", [
			_listed_series(daily, "stock_dividend_yield_pct", "Dividend yield")])
	]
	groups.append({"id": "finance", "label": "Finanças e impostos", "charts": finance_charts})

	var market_charts: Array[Dictionary] = [
		_chart("market-share", "Participação de mercado", "Fatia das unidades efetivamente vendidas pelo jogador.", "area", "percent", [
			_series(daily, "market_share_pct", "Participação")]),
		_chart("market-volume", "Vendas e demanda não atendida", "Unidades vendidas, demanda perdida e fabricação diária.", "line", "integer", [
			_series(daily, "player_units", "Vendidas"), _series(daily, "lost_demand", "Demanda perdida"),
			_series(daily, "production_units", "Produzidas")]),
		_chart("average-price", "Preço médio do portfólio", "Média simples dos preços dos SKUs ativos.", "line", "money", [
			_series(daily, "average_price", "Preço médio")]),
		_chart("average-quality", "Qualidade média do portfólio", "Pontuação média dos SKUs ativos.", "line", "decimal", [
			_series(daily, "average_quality", "Qualidade média")]),
		_chart("customer-rating", "Experiência do cliente", "Média das avaliações dos produtos com feedback disponível.", "line", "rating", [
			_series(daily, "average_customer_rating", "Avaliação média")]),
		_chart("brand-awareness", "Conhecimento de marca", "Média de awareness de produtos ativos.", "area", "percent", [
			_series(daily, "average_awareness_pct", "Brand awareness")]),
		_chart("marketing-investment", "Investimento em marketing", "Despesas diárias efetivamente pagas em campanhas.", "bar", "money", [
			_series(daily, "marketing", "Marketing")]),
		_chart("category-market-share", "Participação por categoria", "A participação do jogador em cada mercado de produtos.", "line", "percent", _category_chart_series(daily))
	]
	groups.append({"id": "market", "label": "Mercado e produtos", "charts": market_charts})

	var operations_charts: Array[Dictionary] = [
		_chart("inventory-production", "Produção e estoque acabado", "Fluxo de unidades fabricadas e unidades em estoque.", "line", "integer", [
			_series(daily, "production_units", "Produzidas"), _series(daily, "inventory_units", "Em estoque")]),
		_chart("production-efficiency", "Eficiência produtiva", "Fator aplicado à capacidade nominal de cada SKU.", "area", "percent", [
			_series(daily, "production_efficiency_pct", "Eficiência")]),
		_chart("research-progress", "Pesquisa e desenvolvimento", "Progresso diário do projeto tecnológico ativo.", "line", "percent", [
			_series(daily, "research_progress_pct", "P&D")]),
		_chart("rival-landscape", "Vendas por concorrente", "Unidades efetivamente entregues por cada empresa rival no mercado.", "line", "integer", _rival_chart_series(daily)),
		_chart("product-development-progress", "Desenvolvimento do produto", "Progresso diário do projeto de produto ativo.", "area", "percent", [
			_series(daily, "product_development_progress_pct", "Desenvolvimento")]),
		_chart("product-development-cost", "Investimento pendente de P&D", "Saldo de investimento ainda necessário para concluir o projeto ativo.", "line", "money", [
			_series(daily, "product_development_cost_remaining", "P&D restante")])
	]
	groups.append({"id": "operations", "label": "Operações", "charts": operations_charts})

	var people_charts: Array[Dictionary] = [
		_chart("headcount-attendance", "Equipe e presença", "Pessoas contratadas, escaladas e presentes por dia.", "line", "integer", [
			_series(daily, "employees", "Contratados"), _series(daily, "scheduled_today", "Escalados"),
			_series(daily, "attendance_today", "Presentes")]),
		_chart("work-hours", "Carga horária realizada", "Horas reais registradas em todos os turnos.", "area", "integer", [
			_series(daily, "hours_worked", "Horas trabalhadas")]),
		_chart("wellbeing", "Satisfação e fadiga", "Indicadores médios da equipe após a jornada diária.", "line", "percent", [
			_series(daily, "satisfaction_pct", "Satisfação"), _series(daily, "fatigue_pct", "Fadiga")]),
		_chart("shift-coverage", "Cobertura dos turnos", "Funcionários presentes no turno do dia, tarde/noite e madrugada.", "bar", "integer", [
			_series(daily, "shift_day", "Dia"), _series(daily, "shift_evening", "Tarde/noite"),
			_series(daily, "shift_night", "Madrugada")]),
		_chart("attendance-rate", "Taxa de presença", "Funcionários presentes em relação aos escalados no dia.", "line", "percent", [
			_series(daily, "attendance_rate_pct", "Presença")]),
		_chart("work-schedule-mix", "Distribuição de escalas", "Equipe dividida por 4×3, 5×2, 6×1 e 7×0.", "area", "integer", [
			_series(daily, "schedule_4x3", "4×3"), _series(daily, "schedule_5x2", "5×2"),
			_series(daily, "schedule_6x1", "6×1"), _series(daily, "schedule_7x0", "7×0")])
	]
	groups.append({"id": "people", "label": "Pessoas e jornadas", "charts": people_charts})

	return {"period_days": days, "period_start": period_start, "period_end": period_end,
		"data_points": daily.size(), "monthly_points": monthly.size(), "kpis": kpis, "groups": groups,
		"tax_rate_period_pct": tax_rate, "revenue_period": taxes_revenue, "taxes_period": taxes_period}
