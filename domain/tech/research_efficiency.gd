class_name ResearchEfficiency
extends RefCounted
## Eficiência de pesquisa de 0 a 1: 60% qualidade da equipe de pesquisa + 40% condições de trabalho.
## Quem tem ótimos funcionários e ótimas condições antecipa tecnologias (ver TechAvailability).
## A equipe vem do RH (habilidade de cada funcionário x peso do papel x tamanho da equipe). As condições de trabalho ainda
## não têm sistema: valem 0 e a interface diz isso.

const WEIGHT_TEAM := 0.6
const WEIGHT_CONDITIONS := 0.4

static func compute(team: float, conditions: float) -> float:
	return clampf(WEIGHT_TEAM * clampf(team, 0.0, 1.0) + WEIGHT_CONDITIONS * clampf(conditions, 0.0, 1.0), 0.0, 1.0)

## Quantos pontos de "pesquisador equivalente" a equipe precisa somar para a pesquisa render ao máximo.
const TEAM_TARGET := 6.0

## Média do "skill" (0 a 1) ponderada pelo peso de pesquisa de cada papel. Sem funcionários, 0.
static func team_quality(employees: Array) -> float:
	var sum := 0.0
	var wsum := 0.0
	for e in employees:
		var w := HrCatalog.research_weight(String(e.get("role_id", "")))
		sum += clampf(float(e.get("skill", 0.0)), 0.0, 1.0) * w
		wsum += w
	return sum / wsum if wsum > 0.0 else 0.0

## 0 a 1: o tamanho da equipe de pesquisa (somando os pesos dos papéis) em relação à meta.
static func coverage(employees: Array) -> float:
	var wsum := 0.0
	for e in employees:
		wsum += HrCatalog.research_weight(String(e.get("role_id", "")))
	return clampf(wsum / TEAM_TARGET, 0.0, 1.0)

## {team, conditions, total} da campanha. team = qualidade x tamanho da equipe. `conditions` entra quando existir o
## sistema de condições de trabalho.
static func from_state(st: CompanyState, conditions: float = 0.0) -> Dictionary:
	var team := team_quality(st.employees) * coverage(st.employees)
	return {"team": team, "conditions": conditions, "total": compute(team, conditions)}
