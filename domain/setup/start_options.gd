class_name StartOptions
extends RefCounted
## Opções de partida da campanha: capital inicial e dificuldade. Domínio puro.
## O capital é uma ESCOLHA DE JOGO (não uma estatística do mundo real). A dificuldade fica registrada na campanha e
## será lida pelo sistema de economia quando ele existir: hoje ela ainda não altera nenhum cálculo.

const CAPITALS := [
	{"id": "starter", "name": "Iniciante", "amount": 100000, "desc": "Maior desafio e menor margem."},
	{"id": "balanced", "name": "Equilibrado", "amount": 200000, "desc": "Risco e crescimento balanceados."},
	{"id": "advanced", "name": "Avançado", "amount": 500000, "desc": "Mais liberdade para expandir rapidamente."},
]

const DIFFICULTIES := [
	{"id": "casual", "name": "Casual", "desc": "Mais tolerante com erros. Ideal para aprender o jogo."},
	{"id": "normal", "name": "Normal", "desc": "A experiência recomendada, com desafio moderado."},
	{"id": "realistic", "name": "Realista", "desc": "Custos e riscos mais próximos de uma empresa de verdade."},
	{"id": "expert", "name": "Expert", "desc": "Pouca margem para erro. Para quem já domina o jogo."},
]

## Época inicial: o ano em que a campanha começa. As tecnologias disponíveis dependem do ano (ver TechAvailability).
const ERAS := [
	{"id": "y2013", "year": 2013, "name": "2013", "tag": "Era do smartphone",
		"desc": "Smartphones em plena expansão: processadores de 28 nm, 4G chegando e telas LCD e AMOLED. Começa mais simples e há muito a conquistar."},
	{"id": "y2020", "year": 2020, "name": "2020", "tag": "Era do 5G e da IA",
		"desc": "Mercado maduro: processadores de 5 nm, 5G, câmeras de 48 MP e IA no aparelho. Mais tecnologia desde o início e mais concorrência."},
]
const DEFAULT_ERA := "y2020"

const DEFAULT_CAPITAL := "balanced"
const DEFAULT_DIFFICULTY := "normal"

static func era(id: String) -> Dictionary:
	for e in ERAS:
		if String(e.id) == id:
			return e
	return {}

static func era_year(id: String) -> int:
	return int(era(id).get("year", int(era(DEFAULT_ERA).year)))

static func capital(id: String) -> Dictionary:
	for c in CAPITALS:
		if String(c.id) == id:
			return c
	return {}

static func difficulty(id: String) -> Dictionary:
	for d in DIFFICULTIES:
		if String(d.id) == id:
			return d
	return {}

static func capital_amount(id: String) -> int:
	return int(capital(id).get("amount", 0))
