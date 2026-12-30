class_name MarketSimulation
extends RefCounted
## Aloca demanda diária por categoria entre produtos reais. Vendas limitadas à capacidade.

static func _score(p: Dictionary, cfg: Dictionary) -> float:
	var quality := clampf(float(p.get("quality", 50.0)), 0.0, 100.0) / 100.0
	var price := maxf(0.01, float(p.get("price", cfg.get("reference_price", 1))))
	var reference := maxf(0.01, float(cfg.get("reference_price", 1)))
	var elasticity := clampf(float(cfg.get("elasticity", 1.2)), 0.2, 3.0)
	var price_index := pow(reference / price, elasticity)
	var brand := clampf(float(p.get("awareness", 0.25)), 0.0, 1.0)
	var campaign := clampf(float(p.get("marketing", 0.0)), 0.0, 1.0)
	return maxf(0.001, (0.30 + quality * 0.70) * price_index * (0.75 + brand * 0.35 + campaign * 0.25))

static func run_day(st: CompanyState, categories: Array, player_production_factor: float = 1.0) -> Dictionary:
	var player_factor := clampf(player_production_factor, 0.0, 1.0)
	for pi in st.market_products.size():
		st.market_products[pi] = InventorySimulation.produce(st.market_products[pi], player_factor)
	for ri in st.rival_companies.size():
		var rival_for_stock: Dictionary = st.rival_companies[ri]
		var rival_stock_products: Array = rival_for_stock.get("products", [])
		for pi in rival_stock_products.size():
			rival_stock_products[pi] = InventorySimulation.produce(rival_stock_products[pi])
		rival_for_stock["products"] = rival_stock_products
		st.rival_companies[ri] = rival_for_stock
	var market_units := 0
	var player_units := 0
	var lost_units := 0
	var player_revenue := 0
	var player_cogs := 0
	var rival_units_by_id := {}
	var by_category := {}
	for category_cfg in categories:
		var cat_id := String(category_cfg.get("id", ""))
		var offers: Array = []
		for pi in st.market_products.size():
			var p: Dictionary = st.market_products[pi]
			if bool(p.get("active", true)) and String(p.get("category", "")) == cat_id:
				offers.append({"owner": "player", "product_index": pi, "product": p, "weight": _score(p, category_cfg), "fraction": 0.0, "desired": 0})
		for ri in st.rival_companies.size():
			var rival: Dictionary = st.rival_companies[ri]
			if int(rival.get("cash", 0)) < 0:
				continue
			var rival_products: Array = rival.get("products", [])
			for pi in rival_products.size():
				var p: Dictionary = rival_products[pi]
				if bool(p.get("active", true)) and String(p.get("category", "")) == cat_id:
					offers.append({"owner": "rival", "rival_index": ri, "product_index": pi, "product": p,
						"weight": _score(p, category_cfg), "fraction": 0.0, "desired": 0})
		var demand := maxi(0, int(category_cfg.get("daily_demand", 0)))
		var weight_sum := 0.0
		for offer in offers:
			weight_sum += float(offer.weight)
		var allocated := 0
		if weight_sum > 0.0:
			for i in offers.size():
				var offer: Dictionary = offers[i]
				var exact := float(demand) * float(offer.weight) / weight_sum
				offer["desired"] = int(floor(exact))
				offer["fraction"] = exact - floor(exact)
				allocated += int(offer.desired)
				offers[i] = offer
			var order: Array = []
			for i in offers.size():
				order.append(i)
			order.sort_custom(func(a: int, b: int) -> bool:
				if is_equal_approx(float(offers[a].fraction), float(offers[b].fraction)):
					return String(offers[a].product.id) < String(offers[b].product.id)
				return float(offers[a].fraction) > float(offers[b].fraction))
			var leftovers := demand - allocated
			for k in mini(leftovers, order.size()):
				var idx: int = order[k]
				offers[idx]["desired"] = int(offers[idx].desired) + 1
		var cat_units := 0
		var cat_player := 0
		var cat_lost := 0
		for offer in offers:
			var product: Dictionary = offer.product
			var desired := int(offer.desired)
			var sale := InventorySimulation.sell(product, desired)
			product = sale.product
			var sold := int(sale.sold)
			cat_units += sold
			cat_lost += int(sale.lost)
			product["last_units"] = sold
			product["lifetime_units"] = int(product.get("lifetime_units", 0)) + sold
			product["last_demand"] = desired
			if String(offer.owner) == "player":
				cat_player += sold
				player_revenue += sold * maxi(0, int(product.get("price", 0)))
				player_cogs += sold * maxi(0, int(product.get("unit_cost", 0)))
				st.market_products[int(offer.product_index)] = product
			else:
				var ri := int(offer.rival_index)
				var rival: Dictionary = st.rival_companies[ri]
				var rival_products: Array = rival.get("products", [])
				rival_products[int(offer.product_index)] = product
				rival["products"] = rival_products
				var revenue := sold * maxi(0, int(product.get("price", 0)))
				var costs := sold * maxi(0, int(product.get("unit_cost", 0)))
				rival["cash"] = int(rival.get("cash", 0)) + revenue - costs
				rival["monthly_revenue"] = int(rival.get("monthly_revenue", 0)) + revenue
				rival["monthly_profit"] = int(rival.get("monthly_profit", 0)) + revenue - costs
				var rival_id := String(rival.get("id", ""))
				rival_units_by_id[rival_id] = int(rival_units_by_id.get(rival_id, 0)) + sold
				st.rival_companies[ri] = rival
		market_units += cat_units
		player_units += cat_player
		lost_units += cat_lost
		by_category[cat_id] = {"units": cat_units, "player_units": cat_player, "lost_demand": cat_lost,
			"market_share": float(cat_player) / float(cat_units) if cat_units > 0 else 0.0}
	if player_revenue > 0:
		EconomyLedger.post(st, "sales_revenue", player_revenue, "Vendas do mercado")
	if player_cogs > 0:
		EconomyLedger.post(st, "cogs", player_cogs, "Custo dos produtos vendidos")
	if player_units > 0:
		EconomyLedger.record_units(st, player_units)
	var share := float(player_units) / float(market_units) if market_units > 0 else 0.0
	var report := {"day": st.day_index + 1, "market_units": market_units, "player_units": player_units,
		"player_revenue": player_revenue, "player_cogs": player_cogs, "lost_demand": lost_units,
		"market_share": share, "rival_units_by_id": rival_units_by_id, "by_category": by_category}
	st.market_report = report
	return report
