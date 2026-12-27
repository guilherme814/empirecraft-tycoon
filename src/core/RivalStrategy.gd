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


## Pontua oportunidades conforme o objetivo de negócio e a participação atual.
static func strategic_score(market_size: float, current_share: float, target_share: float,
		quality_gap: float, unit_margin: float, affordability: float,
		risk_tolerance: float, goal: String) -> float:
	var size := maxf(0.0, market_size)
	var share := clampf(current_share, 0.0, 1.0)
	var target := clampf(target_share, 0.05, 0.80)
	var gap := clampf(quality_gap, 0.5, 1.8)
	var margin := clampf(unit_margin, 0.0, 0.95)
	var funds := clampf(affordability, 0.0, 1.0)
	var risk := clampf(risk_tolerance, 0.0, 1.0)
	var share_gap := maxf(0.0, target - share)
	var score := 0.0
	match goal:
		"market_dominance":
			score = size * (0.15 + share_gap * 3.0) * gap * (0.65 + funds * 0.35)
		"innovation":
			score = size * gap * (0.55 + risk * 0.8) * (0.55 + margin * 0.45) * (0.65 + funds * 0.35)
		"cash_preservation":
			score = size * (0.25 + margin) * (0.55 + funds * 0.45) * (1.0 - risk * 0.25)
		"ecosystem":
			score = size * (0.35 + share_gap * 1.8) * (0.8 + gap * 0.2) * (0.7 + funds * 0.3)
		_:
			score = size * (0.35 + margin * 1.25) * (0.65 + share * 0.7) * (0.65 + funds * 0.35)
	return maxf(0.0, score)

## Caixa que pode ser comprometido sem invadir a reserva operacional.
static func available_after_reserve(cash: float, reserve_months: float, monthly_fixed_costs: float) -> float:
	var reserve := maxf(0.0, reserve_months) * maxf(0.0, monthly_fixed_costs)
	return maxf(0.0, cash - reserve)

static func budget_limit(cash: float, monthly_revenue: float, rd_ratio: float, reserve_months: float, monthly_fixed_costs: float) -> float:
	var reserve := maxf(0.0, reserve_months) * maxf(0.0, monthly_fixed_costs)
	var available := maxf(0.0, cash - reserve)
	var target := maxf(0.0, monthly_revenue) * clampf(rd_ratio, 0.0, 0.5)
	return minf(available, target)
