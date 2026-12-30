class_name NewsSimulation
extends RefCounted

static func ensure_state(st: CompanyState) -> void:
	EconomyLedger.ensure_state(st)
	if not st.economy.has("news"):
		st.economy["news"] = {"items": [], "last_week": -1}

static func step_week(st: CompanyState) -> Array:
	ensure_state(st)
	var news: Dictionary = st.economy["news"]
	var week := int(floor(float(st.day_index) / 7.0))
	if int(news.get("last_week", -1)) == week:
		return []
	var generated: Array = []
	var metrics := FinanceModel.metrics(st)
	var share := float(st.market_report.get("market_share", 0.0))
	if int(metrics.get("net_profit_mtd", 0)) < 0:
		generated.append(_item(st, "finances", "Pressão sobre o caixa", "%s registrou resultado acumulado negativo. O mercado observa custos e liquidez." % st.company_name, "negative"))
	elif int(metrics.get("net_profit_mtd", 0)) > 0:
		generated.append(_item(st, "finances", "Resultado positivo", "%s mantém resultado acumulado positivo; investidores observam a sustentabilidade do crescimento." % st.company_name, "positive"))
	if share >= 0.2:
		generated.append(_item(st, "market", "Ganho de participação", "%s alcançou %.1f%% de participação nas categorias em que compete." % [st.company_name, share * 100.0], "positive"))
	for action in st.economy.get("last_rival_actions", []):
		generated.append(_item(st, "competition", "Concorrente muda de estratégia", "%s: %s." % [String(action.get("rival", "Concorrente")), String(action.get("action", "ajustou a estratégia"))], "neutral"))
	if generated.is_empty():
		generated.append(_item(st, "industry", "Semana de mercado", "O setor segue em disputa por preço, qualidade e capacidade de entrega.", "neutral"))
	var items: Array = news.get("items", [])
	items.append_array(generated)
	while items.size() > 100:
		items.pop_front()
	news["items"] = items
	news["last_week"] = week
	st.economy["news"] = news
	for item in generated:
		st.notify(String(item.title), String(item.summary))
	return generated

static func _item(st: CompanyState, category: String, title: String, summary: String, sentiment: String) -> Dictionary:
	return {"day": st.day_index + 1, "category": category, "title": title, "summary": summary, "sentiment": sentiment}

static func feed(st: CompanyState) -> Array:
	ensure_state(st)
	return (st.economy["news"].get("items", []) as Array).duplicate(true)
