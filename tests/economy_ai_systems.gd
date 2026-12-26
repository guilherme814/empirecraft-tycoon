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
	print("Economy/AI/Newsroom checks: %d failures" % failures)
	quit(1 if failures > 0 else 0)

func check(label: String, passed: bool) -> int:
	print("%s: %s" % ["PASS" if passed else "FAIL", label])
	return 0 if passed else 1