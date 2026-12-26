class_name RivalStrategy
extends RefCounted
## Avaliação determinística de oportunidades para a IA rival.
## A pontuação compara oportunidades; não concede dinheiro, tecnologia ou capacidade.

static func category_score(market_size: float, competitor_count: int, quality_gap: float, cash: float, cost: float, risk_tolerance: float) -> float:
	if cost <= 0.0 or cash < cost:
		return -INF
	var crowd_factor := 1.0 / (1.0 + maxf(0.0, float(competitor_count)) * 0.18)
	var gap_factor := clampf(quality_gap, 0.5, 1.8)
	var affordability := clampf(cash / maxf(cost * 2.0, 1.0), 0.0, 1.0)
	var risk := clampf(risk_tolerance, 0.0, 1.0)
	return maxf(0.0, market_size) * crowd_factor * gap_factor * (0.75 + 0.25 * affordability) * (0.85 + 0.3 * risk)

static func choose_action(scores: Dictionary, minimum_score: float = 0.0) -> String:
	var chosen := ""
	var best := minimum_score
	for action in scores:
		var value := float(scores[action])
		if value > best:
			best = value
			chosen = str(action)
	return chosen

static func budget_limit(cash: float, monthly_revenue: float, rd_ratio: float, reserve_months: float, monthly_fixed_costs: float) -> float:
	var reserve := maxf(0.0, reserve_months) * maxf(0.0, monthly_fixed_costs)
	var available := maxf(0.0, cash - reserve)
	var target := maxf(0.0, monthly_revenue) * clampf(rd_ratio, 0.0, 0.5)
	return minf(available, target)
