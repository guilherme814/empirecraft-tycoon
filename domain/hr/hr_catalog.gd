class_name HrCatalog
extends RefCounted
## Papéis de trabalho e dados para gerar candidatos. Domínio puro.
## Os salários-base e os pesos de pesquisa são REGRAS DE JOGO provisórias (a economia pode reajustar depois).

## base_salary = salário mensal em US$ de quem tem habilidade média; research = peso do papel na eficiência de pesquisa.
const ROLES := [
	{"id": "researcher", "name": "Pesquisador", "base_salary": 3600, "research": 1.0},
	{"id": "hw_engineer", "name": "Engenheiro de hardware", "base_salary": 4300, "research": 0.8},
	{"id": "developer", "name": "Desenvolvedor de software", "base_salary": 4000, "research": 0.5},
	{"id": "designer", "name": "Designer de produto", "base_salary": 3300, "research": 0.3},
	{"id": "operator", "name": "Operador de produção", "base_salary": 2200, "research": 0.0},
	{"id": "sales", "name": "Vendedor", "base_salary": 2000, "research": 0.0},
]

const FEMALE_NAMES := ["Ana", "Marina", "Julia", "Camila", "Beatriz", "Sofia", "Laura", "Helena", "Aiko", "Mei", "Priya", "Emma", "Chloé", "Isabela", "Nina", "Carla"]
const MALE_NAMES := ["Pedro", "Rafael", "Carlos", "Lucas", "Mateus", "Gabriel", "Thiago", "Diego", "Kenji", "Wei", "Arjun", "Noah", "Louis", "Felipe", "Daniel", "Bruno"]
const SURNAMES := ["Silva", "Santos", "Oliveira", "Souza", "Costa", "Pereira", "Rocha", "Lima", "Tanaka", "Chen", "Sharma", "Miller", "Martin", "Alves", "Ferreira", "Ribeiro", "Nakamura", "Park", "Novak", "Rossi"]

const SKINS := ["F0C6A5", "E8B796", "E3AE8B", "C68E6B", "A9744F", "8D5A3C", "6B4430"]
const HAIRS := ["0A0707", "120C0A", "1C1410", "3B2314", "5A3A1E", "7A4B22", "A5622E", "B8A07A"]
const HAIR_STYLES_F := ["long", "bun", "short"]
const HAIR_STYLES_M := ["short", "short", "long"]
## Roupas na paleta da ficha dos personagens (preto, azul-marinho, cinza claro, oliva, vinho, bege, branco, roxo).
const TOPS := ["15171C", "1F2A44", "E4E6EA", "5A6B3A", "5A1F28", "D8C7B0", "F2F2F0", "5B3F73"]
const PANTS := ["15171C", "1F2A44", "2B2F36", "3A3F4B", "4A2E22"]

static func role(id: String) -> Dictionary:
	for r in ROLES:
		if String(r.id) == id:
			return r
	return {}

static func has_role(id: String) -> bool:
	return not role(id).is_empty()

static func role_name(id: String) -> String:
	return String(role(id).get("name", "Funcionário"))

## Peso do papel na pesquisa. Papel desconhecido (funcionário antigo) conta como 1.
static func research_weight(id: String) -> float:
	var r := role(id)
	return float(r.research) if not r.is_empty() else 1.0
