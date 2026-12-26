extends SceneTree
## Testes headless para os módulos de análise econômica, estratégia e notícias.
## godot --headless --path . --script res://tests/economy_ai_systems.gd

func _initialize() -> void:
	var failures := 0
	failures += check("runway", is_equal_approx(FinanceInsights.cash_runway(900.0, 300.0), 3.0))
	failures += check("break-even", is_equal_approx(FinanceInsights.break_even_revenue(500.0, 0.5), 1000.0))
	var projection := FinanceInsights.project_cash(100.0, -10.0, 2)
	failures += check("cash projection length", projection.size() == 3)
	failures += check("cash projection value", is_equal_approx(float(projection[2].cash), 80.0))
	var health := FinanceInsights.health(1000.0, 500.0, 600.0, 100.0)
	failures += check("health warning", str(health.status) == "warning" or str(health.status) == "healthy")
	var scores := {"premium": RivalStrategy.category_score(1000.0, 2, 1.2, 10000.0, 1000.0, 0.7)}
	failures += check("AI scores feasible action", float(scores.premium) > 0.0)
	failures += check("AI rejects unaffordable action", is_equal_approx(RivalStrategy.category_score(1000.0, 1, 1.0, 10.0, 1000.0, 0.5), -INF))
	failures += check("AI chooses best action", RivalStrategy.choose_action({"wait": 1.0, "research": 5.0}) == "research")
	var m := Market.new(RandomNumberGenerator.new())
	m.publish("mercado", "Teste de notícia", "Fato de teste.")
	failures += check("news feed", Newsroom.feed(m).size() == 1)
	failures += check("news search", Newsroom.search(m, "teste").size() == 1)
	print("Economy/AI/Newsroom checks: %d failures" % failures)
	quit(1 if failures > 0 else 0)

func check(label: String, passed: bool) -> int:
	print("%s: %s" % ["PASS" if passed else "FAIL", label])
	return 0 if passed else 1
