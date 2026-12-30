class_name CustomerExperience
extends RefCounted

static func ensure_state(st: CompanyState) -> void:
	EconomyLedger.ensure_state(st)
	if not st.economy.has("customer_experience"):
		st.economy["customer_experience"] = {"reviews": [], "score_by_product": {}, "last_day": -1}

static func record_day(st: CompanyState) -> Array:
	ensure_state(st)
	var cx: Dictionary = st.economy["customer_experience"]
	if int(cx.get("last_day", -1)) == st.day_index:
		return []
	var generated: Array = []
	var scores: Dictionary = cx.get("score_by_product", {})
	for i in st.market_products.size():
		var p: Dictionary = st.market_products[i]
		if not bool(p.get("active", true)) or int(p.get("last_units", 0)) <= 0:
			continue
		var sold := int(p.get("last_units", 0))
		var demand := int(p.get("last_demand", 0))
		var quality := clampf(float(p.get("quality", 50.0)) / 100.0, 0.0, 1.0)
		var price := float(p.get("price", 1))
		var fairness := clampf(1.0 - maxf(0.0, price - price * 0.9) / maxf(1.0, price * 1.35), 0.0, 1.0)
		var fulfilment := float(sold) / float(maxi(1, demand))
		var score := clampf(1.0 + quality * 2.7 + fairness * 0.9 + fulfilment * 0.4, 1.0, 5.0)
		score = float(scores.get(String(p.id), 3.5)) * 0.7 + score * 0.3
		scores[String(p.id)] = score
		p["customer_rating"] = snappedf(score, 0.1)
		p["review_count"] = int(p.get("review_count", 0)) + mini(sold, 25)
		st.market_products[i] = p
		if st.day_index % 7 == 0:
			generated.append({"day": st.day_index + 1, "product_id": String(p.id), "product": String(p.name),
				"rating": snappedf(score, 0.1), "headline": _headline(score), "text": _comment(score, quality, fulfilment),
				"source": "customer", "units_sold": sold})
	var reviews: Array = cx.get("reviews", [])
	reviews.append_array(generated)
	while reviews.size() > 120:
		reviews.pop_front()
	cx["reviews"] = reviews
	cx["score_by_product"] = scores
	cx["last_day"] = st.day_index
	st.economy["customer_experience"] = cx
	return generated

static func _headline(score: float) -> String:
	if score >= 4.4: return "Clientes recomendam"
	if score >= 3.7: return "Boa recepção, com ressalvas"
	if score >= 3.0: return "Opiniões divididas"
	return "Clientes apontam problemas"

static func _comment(score: float, quality: float, fulfilment: float) -> String:
	if fulfilment < 0.7: return "Clientes relatam falta de unidades e dificuldade para encontrar o produto."
	if quality < 0.55: return "Clientes apontam limitações de qualidade e esperam melhorias."
	if score >= 4.4: return "Boa combinação de qualidade, preço e disponibilidade."
	return "Produto competente, mas ainda há pontos de melhoria."

static func add_critic_review(st: CompanyState, product_id: String, rating: float, headline: String, text: String) -> Dictionary:
	ensure_state(st)
	if rating < 1.0 or rating > 10.0 or headline.strip_edges() == "" or text.strip_edges() == "":
		return {"ok": false, "error": "Crítica inválida."}
	var found := false
	for p in st.market_products:
		if String(p.get("id", "")) == product_id:
			found = true
			break
	if not found:
		return {"ok": false, "error": "Produto não encontrado."}
	var cx: Dictionary = st.economy["customer_experience"]
	var reviews: Array = cx.get("reviews", [])
	reviews.append({"day": st.day_index + 1, "product_id": product_id, "rating": snappedf(rating, 0.1),
		"headline": headline.substr(0, 100), "text": text.substr(0, 600), "source": "critic"})
	cx["reviews"] = reviews
	st.economy["customer_experience"] = cx
	st.changed.emit()
	return {"ok": true}

static func reviews(st: CompanyState, product_id: String = "") -> Array:
	ensure_state(st)
	var out: Array = []
	for r in st.economy["customer_experience"].get("reviews", []):
		if product_id == "" or String(r.get("product_id", "")) == product_id:
			out.append(r.duplicate(true))
	return out
