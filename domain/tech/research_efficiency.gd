class_name ResearchEfficiency
extends RefCounted
## Eficiência de pesquisa de 0 a 1: 60% qualidade da equipe de pesquisa + 40% condições de trabalho.
## Quem tem ótimos funcionários e ótimas condições antecipa tecnologias (ver TechAvailability).
## HOJE: a equipe só existe depois do sistema de contratação e as condições de trabalho ainda não existem; a interface
## mostra isso. Cada funcionário passa a contar pelo campo "skill" (0 a 1) quando o RH existir.

const WEIGHT_TEAM := 0.6
const WEIGHT_CONDITIONS := 0.4

static func compute(team: float, conditions: float) -> float:
	return clampf(WEIGHT_TEAM * clampf(team, 0.0, 1.0) + WEIGHT_CONDITIONS * clampf(conditions, 0.0, 1.0), 0.0, 1.0)

## Média do "skill" (0 a 1) dos funcionários. Sem funcionários, 0.
static func team_quality(employees: Array) -> float:
	if employees.is_empty():
		return 0.0
	var sum := 0.0
	for e in employees:
		sum += clampf(float(e.get("skill", 0.0)), 0.0, 1.0)
	return sum / float(employees.size())

## {team, conditions, total} da campanha. `conditions` entra quando existir o sistema de condições de trabalho.
static func from_state(st: CompanyState, conditions: float = 0.0) -> Dictionary:
	var team := team_quality(st.employees)
	return {"team": team, "conditions": conditions, "total": compute(team, conditions)}
