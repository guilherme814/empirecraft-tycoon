class_name DevPlan
extends RefCounted
## Etapas de desenvolvimento de um smartphone e o prazo estimado de cada uma. Domínio puro e determinístico.
## Os dias-base e os fatores são regras de jogo PROVISÓRIAS. O prazo cresce com a complexidade do projeto (custo dos
## componentes) e com a tecnologia antecipada; equipe, laboratório e aceleração entram quando existirem (fator `team`).

const STAGES := [
	["concept", "Conceito", 2],
	["design", "Projeto", 12],
	["prototype", "Protótipo", 25],
	["tests", "Testes", 40],
	["adjust", "Ajustes", 18],
	["production", "Produção", 30],
	["launch", "Lançamento", 0],
]
const COST_FLOOR := 90.0       # custo de componentes de um aparelho simples
const COST_SPAN := 320.0       # de um aparelho simples a um topo de linha
const EARLY_PER_YEAR := 0.15   # cada ano de tecnologia antecipada alonga o prazo em 15%

## 0 (simples) a 1 (topo de linha), a partir do custo dos componentes.
static func complexity(ev: Dictionary) -> float:
	return clampf((float(ev.cost.components) - COST_FLOOR) / COST_SPAN, 0.0, 1.0)

## {stages: [{id, label, days}], total: int, factor: float}. `ev` vem de SmartphoneEval; sem avaliação válida, sem plano.
static func estimate(ev: Dictionary, team_factor: float = 1.0) -> Dictionary:
	if not bool(ev.get("complete", false)):
		return {"stages": [], "total": 0, "factor": 1.0}
	var factor := (0.8 + 0.7 * complexity(ev)) * (1.0 + EARLY_PER_YEAR * float(ev.dev.max_early_years)) * clampf(team_factor, 0.25, 4.0)
	var stages: Array = []
	var total := 0
	for st in STAGES:
		var days := maxi(1, int(round(float(st[2]) * factor))) if int(st[2]) > 0 else 0
		stages.append({"id": st[0], "label": st[1], "days": days})
		total += days
	return {"stages": stages, "total": total, "factor": factor}
