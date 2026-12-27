class_name TechAvailability
extends RefCounted
## Quando uma tecnologia pode ser pesquisada. Regra do jogo:
##  - Até o ano de referência da tecnologia, ela já está DISPONÍVEL ("available").
##  - Antes disso ela está TRAVADA ("locked"), a menos que a eficiência de pesquisa (equipe + condições de trabalho)
##    permita ANTECIPAR: cada 20% de eficiência libera 1 ano de antecipação, até 5 anos ("early").
##  - Antecipar custa mais: cada ano adiantado soma 35% ao custo e ao tempo da pesquisa.
## Domínio puro. A eficiência vem de ResearchEfficiency.

const MAX_EARLY_YEARS := 5
const EARLY_PENALTY_PER_YEAR := 0.35

## Quantos anos à frente a eficiência alcança (0 a MAX_EARLY_YEARS).
static func early_reach(efficiency: float) -> int:
	return clampi(int(floor(clampf(efficiency, 0.0, 1.0) * MAX_EARLY_YEARS + 0.000001)), 0, MAX_EARLY_YEARS)

## Eficiência mínima para antecipar essa quantidade de anos.
static func required_efficiency(years_early: int) -> float:
	return clampf(float(years_early) / float(MAX_EARLY_YEARS), 0.0, 1.0)

static func years_early(tech_year: int, current_year: int) -> int:
	return maxi(0, tech_year - current_year)

static func status(tech_year: int, current_year: int, efficiency: float) -> String:
	var y := years_early(tech_year, current_year)
	if y == 0:
		return "available"
	return "early" if y <= early_reach(efficiency) else "locked"

## Multiplicador de custo e de tempo da pesquisa antecipada (1.0 quando não é antecipada).
static func early_cost_factor(tech_year: int, current_year: int) -> float:
	return 1.0 + EARLY_PENALTY_PER_YEAR * float(years_early(tech_year, current_year))
