class_name Newsroom
extends RefCounted
## Camada de consulta editorial sobre fatos já publicados pelo Market/Media.

static func feed(market: Market, kind: String = "", limit: int = 30) -> Array:
	var out: Array = []
	if market == null:
		return out
	for i in range(market.headlines.size() - 1, -1, -1):
		var item: Dictionary = market.headlines[i]
		if kind != "" and str(item.get("kind", "")) != kind:
			continue
		out.append(item.duplicate(true))
		if out.size() >= maxi(1, limit):
			break
	return out

static func latest(market: Market) -> Dictionary:
	var items := feed(market, "", 1)
	return items[0] if not items.is_empty() else {}

static func briefing(market: Market) -> Dictionary:
	if market == null:
		return {}
	var items := feed(market, "", 12)
	var counts := {"lancamento": 0, "tecnologia": 0, "mercado": 0, "negocio": 0, "crise": 0}
	for item in items:
		var kind := str(item.get("kind", ""))
		if counts.has(kind):
			counts[kind] = int(counts[kind]) + 1
	return {
		"day": market._today,
		"macro": market.macro,
		"sentiment": market.sentiment,
		"inflation": market.inflation,
		"supply_chain": market.supply_chain,
		"headlines": items,
		"counts": counts
	}

static func search(market: Market, query: String, limit: int = 30) -> Array:
	var needle := query.strip_edges().to_lower()
	if needle == "":
		return feed(market, "", limit)
	var out: Array = []
	for item in feed(market, "", 80):
		var haystack := (str(item.get("title", "")) + " " + str(item.get("body", "")) + " " + str(item.get("who", ""))).to_lower()
		if haystack.contains(needle):
			out.append(item)
			if out.size() >= maxi(1, limit):
				break
	return out
