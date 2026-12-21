class_name Media
extends RefCounted
## Mídia dinâmica: toda notícia nasce de um fato real da simulação (lançamento, avanço tecnológico,
## contrato, crise, escassez). Notícia não dá dinheiro nem vendas: ela muda a PERCEPÇÃO pública da marca
## (0–100, neutra em 50), e a percepção entra na atratividade dos produtos como um fator pequeno
## (±15% no máximo). A do jogador é a própria reputação.

const KINDS := {
	"lancamento": {"name": "Lançamentos", "color": Color("5aa9ff")},
	"tecnologia": {"name": "Tecnologia", "color": Color("b78cff")},
	"mercado": {"name": "Mercado", "color": Color("ffb454")},
	"negocio": {"name": "Negociações", "color": Color("4cd18a")},
	"crise": {"name": "Crises", "color": Color("ff6b6b")}}
const MAX_HEADLINES := 80

## Nota (0–10) que a crítica dá a um produto: qualidade contra a expectativa do mercado, com desconto
## quando o preço passa muito do justo.
static func score(m: Market, quality: float, price: float, cat_id: String, day: int) -> float:
	var fair := float(GameData.category(cat_id).fair_price) * (0.5 + quality / 100.0)
	var ratio := maxf(quality / maxf(m.expectation(day), 1.0), 0.05)
	var s := 5.5 + 3.0 * log(ratio) / log(2.0) - 2.5 * maxf(0.0, price / maxf(fair, 1.0) - 1.15)
	return clampf(s, 1.0, 9.8)

## Mudança de percepção por uma nota: acima de 6,5 ajuda, abaixo prejudica.
static func score_delta(score_v: float) -> float:
	return clampf((score_v - 6.0) * 1.6, -6.0, 6.0)

static func headlines(m: Market, kind: String = "") -> Array:
	var out: Array = []
	for i in range(m.headlines.size() - 1, -1, -1):
		var h: Dictionary = m.headlines[i]
		if kind == "" or str(h.kind) == kind:
			out.append(h)
	return out

## Marcas mais admiradas: [{name, perception, mine}] (a do jogador usa a reputação).
static func brand_ranking(m: Market, c: Company) -> Array:
	var out: Array = []
	for r in m.rivals:
		out.append({"name": str(r.name), "perception": m.perception_of(str(r.name)), "mine": false, "value": float(r.value)})
	out.append({"name": c.company_name, "perception": c.reputation, "mine": true, "value": 0.0})
	out.sort_custom(func(a, b): return float(a.perception) > float(b.perception))
	return out

## Melhores produtos da categoria por nota da crítica: [{name, company, score, price, mine}].
static func top_products(m: Market, c: Company, cat_id: String, limit: int = 5) -> Array:
	var out: Array = []
	for cp in m.comp_products:
		if str(cp.cat) != cat_id:
			continue
		var sc := float(cp.get("score", score(m, float(cp.quality), float(cp.price), cat_id, c.day)))
		out.append({"name": str(cp.get("pname", "%s (linha atual)" % str(cp.company))), "company": str(cp.company), "score": sc, "price": float(cp.price), "mine": false})
	for p in c.released_products():
		if p.category != cat_id:
			continue
		var q := c.effective_quality(p)
		out.append({"name": p.pname, "company": c.company_name, "score": clampf(float(p.critic) / 10.0 if p.critic > 0.0 else score(m, q, p.price, cat_id, c.day), 1.0, 9.9), "price": p.price, "mine": true})
	out.sort_custom(func(a, b): return float(a.score) > float(b.score))
	return out.slice(0, limit)

## Fatos do mercado em geral (escassez, crise, aquecimento, Black Friday), uma vez por episódio.
static func monthly(m: Market, day: int) -> void:
	var f: Dictionary = m.media_flags
	if m.supply_chain < 0.85 and not bool(f.get("scarcity", false)):
		f["scarcity"] = true
		m.publish("mercado", "Escassez de componentes ameaça fabricantes",
			"Fornecedores enfrentam dificuldades de produção e analistas preveem alta nos custos de hardware.",
			"", "", 0.0, "bad", "Impacto: custo de produção +%d%% para todos os fabricantes" % int(round((m.cost_pressure() - 1.0) * 100.0)))
	elif m.supply_chain > 0.97 and bool(f.get("scarcity", false)):
		f["scarcity"] = false
		m.publish("mercado", "Cadeia de suprimentos se normaliza", "A oferta de componentes voltou ao ritmo normal e os custos recuam.", "", "", 0.0, "good", "Impacto: custos industriais voltam ao normal")
	if m.macro < 0.8 and not bool(f.get("crisis", false)):
		f["crisis"] = true
		m.publish("crise", "Crise econômica reduz o consumo de eletrônicos",
			"Famílias adiam compras e o varejo reporta queda nas vendas de aparelhos.", "", "", 0.0, "bad",
			"Impacto: demanda geral %d%%" % int(round((m.economy_factor() - 1.0) * 100.0)))
	elif m.macro > 0.95 and bool(f.get("crisis", false)):
		f["crisis"] = false
		m.publish("mercado", "Economia dá sinais de recuperação", "O consumo de eletrônicos volta a crescer.", "", "", 0.0, "good", "Impacto: demanda geral em recuperação")
	if m.macro > 1.25 and not bool(f.get("boom", false)):
		f["boom"] = true
		m.publish("mercado", "Economia aquecida impulsiona o consumo", "Confiança do consumidor em alta e renda crescendo.", "", "", 0.0, "good",
			"Impacto: demanda geral +%d%%" % int(round((m.economy_factor() - 1.0) * 100.0)))
	elif m.macro < 1.1 and bool(f.get("boom", false)):
		f["boom"] = false
	var month := floori(float(day % Rules.DAYS_IN_YEAR) / float(Rules.DAYS_IN_MONTH))
	if month == 10 and not bool(f.get("bf", false)):
		f["bf"] = true
		m.publish("mercado", "Black Friday: lojas esperam recorde de vendas", "Descontos e vitrines especiais puxam a procura por aparelhos.", "", "", 0.0, "info", "Impacto: demanda +28% neste mês")
	elif month != 10:
		f["bf"] = false
