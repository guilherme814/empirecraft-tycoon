extends SceneTree
## Testes headless para os módulos de análise econômica, estratégia e notícias.
## godot --headless --path . --script res://tests/economy_ai_systems.gd

func _initialize() -> void:
	var failures := 0
	failures += check("runway", is_equal_approx(FinanceInsights.cash_runway(900.0, 300.0), 3.0))
	failures += check("runway sem queima é infinito", is_inf(FinanceInsights.cash_runway(900.0, 0.0)))
	failures += check("runway não fica negativo", is_equal_approx(FinanceInsights.cash_runway(-50.0, 10.0), 0.0))
	failures += check("break-even", is_equal_approx(FinanceInsights.break_even_revenue(500.0, 0.5), 1000.0))
	failures += check("break-even sem margem é infinito", is_inf(FinanceInsights.break_even_revenue(500.0, 0.0)))
	var projection := FinanceInsights.project_cash(100.0, -10.0, 2)
	failures += check("cash projection length", projection.size() == 3)
	failures += check("cash projection value", is_equal_approx(float(projection[2].cash), 80.0))
	var health := FinanceInsights.health(1000.0, 500.0, 600.0, 100.0)
	failures += check("health status healthy", str(health.status) == "healthy")
	var critical := FinanceInsights.health(-10.0, 100.0, 150.0, 500.0)
	failures += check("health detects negative cash", str(critical.status) == "critical")
	var scores := {"premium": RivalStrategy.category_score(1000.0, 2, 1.2, 10000.0, 1000.0, 0.7)}
	failures += check("AI scores feasible action", float(scores.premium) > 0.0)
	failures += check("AI rejects unaffordable action", RivalStrategy.category_score(1000.0, 1, 1.0, 10.0, 1000.0, 0.5) == -INF)
	failures += check("AI chooses best action", RivalStrategy.choose_action({"wait": 1.0, "research": 5.0}) == "research")
	failures += check("AI respects minimum score", RivalStrategy.choose_action({"wait": 1.0}, 1.0) == "")
	failures += check("AI preserves operating reserve", is_equal_approx(RivalStrategy.budget_limit(10000.0, 2000.0, 0.3, 2.0, 1000.0), 600.0))
	failures += check("AI clamps R&D ratio", is_equal_approx(RivalStrategy.budget_limit(10000.0, 2000.0, 0.9, 0.0, 1000.0), 1000.0))
	var invalid_ledger := FinanceInsights.validate_ledger({"sales": 100.0, "cost": -20.0})
	failures += check("ledger finite values", bool(invalid_ledger.valid) and is_equal_approx(float(invalid_ledger.net_result), 80.0))
	var campaign_company := Company.new(77)
	campaign_company.money = 100000.0
	failures += check("marketing budget respects reserve", Marketing.affordable_daily_budget(campaign_company, 10, 2.0) >= 0.0)
	var m := Market.new(RandomNumberGenerator.new())
	m.publish("mercado", "Teste de notícia", "Fato de teste.")
	failures += check("news feed", Newsroom.feed(m).size() == 1)
	failures += check("news search", Newsroom.search(m, "teste").size() == 1)
	failures += check("news briefing", int(Newsroom.briefing(m).counts.mercado) == 1)
	m.publish("crise", "Falha de produto rival", "Recall público.", "Rival X", "", -8.0, "bad")
	failures += check("news event changes public perception", is_equal_approx(m.perception_of("Rival X"), 42.0))
	failures += test_tax_engine()
	failures += test_rival_competition_and_stocks()
	failures += test_supply_capacity_and_b2b_accounting()
	print("Economy/AI/Newsroom checks: %d failures" % failures)
	quit(1 if failures > 0 else 0)



func test_tax_engine() -> int:
	var failures := 0
	var sale := Taxation.split_gross_sale(117.0, "br")
	failures += check("gross price split into net sales and Brazilian consumption tax",
		is_equal_approx(float(sale.net_revenue), 100.0) and is_equal_approx(float(sale.consumption_tax), 17.0))
	failures += check("input tax credit excludes ineligible share",
		is_equal_approx(Taxation.input_tax_credit(117.0, "br"), 12.75))
	var assessment := Taxation.corporate_assessment(1000.0, 300.0, "br")
	failures += check("corporate tax offsets prior losses",
		is_equal_approx(float(assessment.taxable_profit), 700.0) and is_equal_approx(float(assessment.tax), 238.0))
	var loss := Taxation.corporate_assessment(-200.0, 0.0, "br")
	failures += check("tax loss is carried forward", is_equal_approx(float(loss.loss_carryforward), 200.0))
	var recovery := Taxation.corporate_assessment(100.0, float(loss.loss_carryforward), "br")
	failures += check("carried losses offset later positive profit",
		is_equal_approx(float(recovery.tax), 0.0) and is_equal_approx(float(recovery.loss_carryforward), 100.0))
	var company := Company.new(991)
	company.origin = "br"
	company.money = 10000.0
	company.income_month = 1000.0
	company.expense_month = 200.0
	company.vat_due_month = 17.0
	company.vat_input_credit_month = 5.0
	var report := Taxation.settle_company(company, 100.0)
	failures += check("monthly tax settlement deducts input VAT credit",
		is_equal_approx(float(report.consumption_tax_remitted), 12.0))
	failures += check("monthly tax settlement charges employer levy",
		is_equal_approx(float(report.employer_payroll_tax), 20.0))
	failures += check("monthly tax settlement assesses corporate profit",
		is_equal_approx(float(report.corporate_tax), 265.2))
	failures += check("monthly report reconciles total remittance",
		is_equal_approx(float(report.total_remitted), 297.2))
	failures += check("input tax carryforward persists after settlement",
		is_equal_approx(company.vat_credit_carryforward, 0.0))
	var government_report := company.market.tax_revenue_summary("br")
	failures += check("government tax revenue is recorded by country and type",
		is_equal_approx(float(government_report.total), 297.2)
		and is_equal_approx(float(government_report.consumption), 12.0)
		and is_equal_approx(float(government_report.employer_payroll), 20.0)
		and is_equal_approx(float(government_report.corporate), 265.2))
	company.last_income = 1000.0
	var fiscal_ui := FinanceInsights.tax_summary(company)
	failures += check("tax dashboard exposes remitted, effective and pending metrics",
		is_equal_approx(float(fiscal_ui.total_remitted), 297.2)
		and fiscal_ui.has("effective_corporate_rate") and fiscal_ui.has("pending_consumption_tax"))
	var restored := Company.from_dict(company.to_dict())
	var restored_government := restored.market.tax_revenue_summary("br")
	failures += check("government tax revenue survives save/load",
		is_equal_approx(float(restored_government.total), 297.2))
	failures += check("tax liabilities and losses survive save/load",
		restored != null and is_equal_approx(restored.tax_loss_carryforward, company.tax_loss_carryforward)
		and is_equal_approx(restored.vat_credit_carryforward, company.vat_credit_carryforward)
		and is_equal_approx(float(restored.tax_report_last.total_remitted), 297.2))
	return failures


func test_rival_competition_and_stocks() -> int:
	var failures := 0
	var market := Market.new(RandomNumberGenerator.new())
	market.seed_rivals()
	var apple_index := market.rival_index("Apple")
	if apple_index < 0:
		return failures + check("seeded rival exists for finance tests", false)
	var apple: Dictionary = market.rivals[apple_index]
	apple["country"] = "br"
	market.add_rival_revenue(apple_index, 117.0)
	failures += check("rival sales use net revenue after indirect tax",
		is_equal_approx(float(apple.rev_month), 100.0))
	failures += check("rival sales accrue consumption tax separately",
		is_equal_approx(float(apple.vat_due_month), 17.0))
	failures += check("rival ledger estimates eligible input tax credit",
		float(apple.vat_input_credit_month) > 0.0 and float(apple.vat_input_credit_month) < 17.0)
	market.comp_products.append({"company":"Apple", "rival":apple_index, "cat":"phone",
		"quality":100.0, "price":500.0, "born":0})
	market.player_attr_by_cat["phone"] = 0.5
	var share := market.rival_market_share("Apple", "phone", 0)
	failures += check("rival market share includes player and outside option", share > 0.0 and share < 1.0)
	var leader_list := market.market_leaders("phone", 0)
	failures += check("market leader ranking is populated and ordered", leader_list.size() == market.rivals.size())
	var high_gap_score := RivalStrategy.strategic_score(1000.0, 0.05, 0.30, 1.2, 0.60, 0.8, 0.7, "market_dominance")
	var satisfied_score := RivalStrategy.strategic_score(1000.0, 0.35, 0.30, 1.2, 0.60, 0.8, 0.7, "market_dominance")
	failures += check("market-dominance AI prioritizes missing target share", high_gap_score > satisfied_score)
	var conservative_budget := RivalStrategy.available_after_reserve(10000.0, 3.0, 2000.0)
	failures += check("rival reserve is protected from discretionary spending", is_equal_approx(conservative_budget, 4000.0))
	var company := Company.new(992)
	var rival_index := company.market.rival_index("Apple")
	var rival: Dictionary = company.market.rivals[rival_index]
	rival["country"] = "us"
	rival["price"] = 10.0
	rival["public_pct"] = 0.01
	rival["shares_outstanding"] = 100000.0
	failures += check("stock purchase cannot exceed available public float",
		not company.stocks.buy(company, "Apple", 1001).ok)
	var cash_before := company.money
	failures += check("stock purchase within public float succeeds",
		company.stocks.buy(company, "Apple", 100).ok and company.money < cash_before)
	rival["dividend_per_share"] = 1.25
	var cash_after_buy := company.money
	company.stocks.month_end(company)
	failures += check("rival shareholding pays after withholding tax",
		is_equal_approx(company.money - cash_after_buy, 106.25))
	failures += check("stock portfolio tracks net dividends received",
		is_equal_approx(company.stocks.dividends_received, 106.25))
	var metrics := company.stocks.metrics(company)
	failures += check("stock market exposes valuation metrics",
		metrics.has("market_cap") and metrics.has("earnings_per_share") and metrics.has("public_float_pct"))
	# Financiamento rival: crédito protege a reserva operacional.
	var finance_market := Market.new(RandomNumberGenerator.new())
	var finance_rival: Dictionary = finance_market.rivals[finance_market.rival_index("Apple")]
	finance_market._ensure_rival(finance_rival)
	finance_rival["staff"] = 4
	finance_rival["cash"] = 0.0
	finance_rival["value"] = 5000000.0
	finance_rival["rev_year"] = 1200000.0
	finance_rival["debt"] = 0.0
	finance_rival["goal"] = "market_dominance"
	finance_rival["reserve_months"] = 2.0
	RivalAI._finance(finance_market, finance_rival)
	var reserve_target := RivalAI.monthly_fixed_costs(finance_rival) * 2.0
	failures += check("rival credit line protects operating reserve",
		float(finance_rival.cash) >= reserve_target - 1.0 and float(finance_rival.debt) > 0.0)
	# Sem crédito livre, a empresa em crescimento capta equity e dilui as ações existentes.
	var old_shares := float(finance_rival.shares_outstanding)
	var old_public := float(finance_rival.public_pct)
	finance_rival["cash"] = 0.0
	finance_rival["debt"] = float(finance_rival.credit_limit)
	RivalAI._finance(finance_market, finance_rival)
	failures += check("rival equity issuance increases shares and free float",
		float(finance_rival.shares_outstanding) > old_shares and float(finance_rival.public_pct) > old_public)
	failures += check("rival equity issuance raises operating cash",
		float(finance_rival.cash) > 0.0)
	# Dividendos da própria companhia saem do caixa, não da DRE operacional.
	var listed_company := Company.new(993)
	listed_company.money = 100000.0
	listed_company.last_income = 10000.0
	listed_company.last_expense = 5000.0
	listed_company.stocks.public_pct = 0.20
	var expense_before := listed_company.expense_month
	var own_cash_before := listed_company.money
	listed_company.stocks.month_end(listed_company)
	failures += check("own-company dividends do not reduce operating profit",
		is_equal_approx(listed_company.expense_month, expense_before))
	failures += check("own-company dividends are recorded as financing cash outflow",
		listed_company.money < own_cash_before and float(listed_company.cash_items.get("dividends", 0.0)) < 0.0)
	var listed_metrics := listed_company.stocks.metrics(listed_company)
	failures += check("dividend yield uses latest monthly payout and public float market cap",
		is_equal_approx(float(listed_metrics.dividend_yield),
			listed_company.stocks.dividends_paid_last_month * 12.0 /
			maxf(listed_company.stocks.price * float(listed_metrics.public_shares), 1.0)))
	failures += check("market capitalization reconciles to traded share price",
		is_equal_approx(float(listed_metrics.market_cap),
			listed_company.stocks.price * float(listed_metrics.shares_outstanding)))
	failures += check("stock dashboard exposes payout ratio",
		listed_metrics.has("dividend_payout_ratio"))
	# IPO and buyback reject non-finite/negative percentages without mutating capital.
	var guarded_company := Company.new(994)
	guarded_company.money = 2500000.0
	guarded_company.research_levels["res_capital"] = 1
	guarded_company.stocks.update_value(guarded_company)
	var ipo_cash_before := guarded_company.money
	failures += check("IPO rejects negative public float percentage",
		not guarded_company.stocks.ipo(guarded_company, -0.10).ok
		and is_equal_approx(guarded_company.money, ipo_cash_before)
		and is_equal_approx(guarded_company.stocks.public_pct, 0.0))
	guarded_company.stocks.public_pct = 0.20
	var buyback_cash_before := guarded_company.money
	failures += check("buyback rejects negative percentage",
		not guarded_company.stocks.buyback(guarded_company, -0.10).ok
		and is_equal_approx(guarded_company.money, buyback_cash_before)
		and is_equal_approx(guarded_company.stocks.public_pct, 0.20))
	# Dividends can use only cash above two months of payroll + rent.
	var reserve_company := Company.new(995)
	reserve_company.last_income = 50000.0
	reserve_company.last_expense = 0.0
	reserve_company.stocks.public_pct = 0.20
	var reserve_floor := 2.0 * (reserve_company.monthly_payroll() + reserve_company.monthly_rent())
	reserve_company.money = reserve_floor + 100.0
	reserve_company.stocks.month_end(reserve_company)
	failures += check("dividends preserve two months of operating costs",
		reserve_company.money >= reserve_floor - 0.001
		and reserve_company.stocks.dividends_paid_last_month <= 100.001)
	# Recompra também não consome a reserva operacional.
	reserve_company.stocks.value = 1000000.0
	var reserve_cash_before_buyback := reserve_company.money
	failures += check("buyback cannot invade operating reserve",
		not reserve_company.stocks.buyback(reserve_company, 0.10).ok
		and is_equal_approx(reserve_company.money, reserve_cash_before_buyback))
	return failures

func test_supply_capacity_and_b2b_accounting() -> int:
	var failures := 0
	var market := Market.new(RandomNumberGenerator.new())
	market.rng.seed = 441
	market.seed_rivals()
	var apple_index := market.rival_index("Apple")
	var capacity := market.rival_product_daily_capacity(apple_index, "phone")
	var supply := market.fulfill_rival_demand(apple_index, "phone", capacity * 3.0, 100.0)
	failures += check("rival deliveries never exceed daily production capacity",
		float(supply.sold) <= capacity + 0.001 and is_equal_approx(float(supply.sold), capacity))
	failures += check("unserved rival demand is recorded as lost sales",
		float(supply.lost) > 0.0 and is_equal_approx(float(supply.requested),
			float(supply.sold) + float(supply.lost)))
	var apple: Dictionary = market.rivals[apple_index]
	failures += check("capacity-limited sales create revenue only for delivered units",
		is_equal_approx(float(apple.rev_month), float(supply.sold) * 100.0 / 1.08))
	market.player_units_sold_last_month["phone"] = 75.0
	apple["units_sold_last_month"] = {"phone": 25.0}
	failures += check("realized rival market share is based on delivered units",
		is_equal_approx(market.rival_sales_share("Apple", "phone"), 0.25))
	var share_company := Company.new(996)
	var share_apple := share_company.market.rival_index("Apple")
	share_company.market.player_units_sold_last_month["phone"] = 75.0
	share_company.market.rivals[share_apple]["units_sold_last_month"] = {"phone": 25.0}
	var category_ranking := share_company.category_shares("phone")
	var apple_row: Dictionary = category_ranking.filter(func(row): return str(row.name) == "Apple")[0]
	failures += check("market UI data uses measured delivered-unit share",
		bool(apple_row.get("realized", false)) and is_equal_approx(float(apple_row.share), 0.25))
	# Contrato B2B é recebido no caixa no momento do pagamento e tributado uma vez no fechamento.
	var b2b_market := Market.new(RandomNumberGenerator.new())
	b2b_market.rng.seed = 442
	b2b_market.seed_rivals()
	var provider_index := b2b_market.rival_index("Intel")
	var provider: Dictionary = b2b_market.rivals[provider_index]
	provider["owned"] = true
	provider["cash"] = 1000.0
	provider["contract_income_month"] = 1000.0
	b2b_market.month_end()
	failures += check("B2B royalties and contracts are included in taxable revenue",
		is_equal_approx(float(provider.get("rev_last", 0.0)), 1000.0)
		and is_equal_approx(float(provider.get("profit_last", 0.0)), 750.0))
	failures += check("B2B cash receipt is not counted twice at month close",
		is_equal_approx(float(provider.cash), 750.0))
	failures += check("contract income resets after monthly settlement",
		is_equal_approx(float(provider.get("contract_income_month", -1.0)), 0.0))
	return failures


func check(label: String, passed: bool) -> int:
	print("%s: %s" % ["PASS" if passed else "FAIL", label])
	return 0 if passed else 1