class_name CandidatePool
extends RefCounted
## Candidatos a contratação. A lista de cada mês é GERADA de forma determinística a partir da semente da campanha
## e do mês (nada é guardado no save: a mesma campanha mostra os mesmos candidatos). Domínio puro.

const PER_MONTH := 8
const SALARY_MIN_FACTOR := 0.7     # habilidade 0 paga 70% do salário-base
const SALARY_SPAN := 0.9           # habilidade 1 paga 160%

static func month_key(date: Vector3i) -> int:
	return date.x * 12 + (date.y - 1)

static func salary_for(role_id: String, skill: float) -> int:
	var base := float(HrCatalog.role(role_id).get("base_salary", 2500))
	return int(round(base * (SALARY_MIN_FACTOR + SALARY_SPAN * clampf(skill, 0.0, 1.0)) / 10.0)) * 10

static func generate(seed_value: int, key: int, count: int = PER_MONTH) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/%d" % [seed_value, key])
	var out: Array = []
	for i in count:
		var role: Dictionary = HrCatalog.ROLES[rng.randi() % HrCatalog.ROLES.size()]
		var female := rng.randf() < 0.5
		var first: String = (HrCatalog.FEMALE_NAMES if female else HrCatalog.MALE_NAMES)[rng.randi() % 16]
		var last: String = HrCatalog.SURNAMES[rng.randi() % HrCatalog.SURNAMES.size()]
		# habilidade média 0,55, com poucos candidatos excelentes (soma de dois sorteios)
		var skill := clampf(0.15 + 0.4 * rng.randf() + 0.4 * rng.randf(), 0.1, 0.98)
		skill = snappedf(skill, 0.01)
		var styles: Array = HrCatalog.HAIR_STYLES_F if female else HrCatalog.HAIR_STYLES_M
		var look := {"female": female, "skin": HrCatalog.SKINS[rng.randi() % HrCatalog.SKINS.size()],
			"hair": HrCatalog.HAIRS[rng.randi() % HrCatalog.HAIRS.size()], "hair_style": styles[rng.randi() % styles.size()],
			"top": HrCatalog.TOPS[rng.randi() % HrCatalog.TOPS.size()], "pants": HrCatalog.PANTS[rng.randi() % HrCatalog.PANTS.size()],
			"glasses": rng.randf() < 0.3, "beard": (not female) and rng.randf() < 0.25, "height": snappedf(0.95 + 0.1 * rng.randf(), 0.01)}
		out.append({"id": "c%d_%d" % [key, i], "name": "%s %s" % [first, last], "role_id": String(role.id),
			"role": String(role.name), "skill": skill, "salary": salary_for(String(role.id), skill), "look": look})
	return out
