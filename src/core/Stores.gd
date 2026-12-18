class_name Stores
extends RefCounted
## Varejo próprio: lojas têm layout, serviços, equipe, estoque físico e resultado operacional.
## O estoque é transferido do estoque central e vendido pelo canal de lojas.

static func get_store(c: Company, id: int) -> Variant:
	for s in c.stores:
		if int(s.id) == id:
			return s
	return null

static func default_spec(country: String = "br") -> Dictionary:
	var ct := GameData.country(country)
	return {"country": country, "city": str(ct.cities[0]), "size": "kiosk", "facade": "minimal", "layout": "open", "services": [], "featured_product": 0, "display_level": 0, "service_level": 0, "local_marketing": 0, "staff": 1, "name": "", "inventory": {}}

static func count_in(c: Company, country: String) -> int:
	var n := 0
	for s in c.stores:
		if str(s.country) == country:
			n += 1
	return n

static func layout_opt(id: String) -> Dictionary:
	return GameData.store_opt("layouts", id)

static func service_opt(id: String) -> Dictionary:
	return GameData.store_opt("services", id)

static func service_cost(s: Dictionary) -> float:
	var total := 0.0
	for id in s.get("services", []):
		total += float(service_opt(str(id)).get("month", 0.0))
	return total

static func service_multiplier(s: Dictionary, key: String) -> float:
	var total := 1.0
	for id in s.get("services", []):
		total += float(service_opt(str(id)).get(key, 0.0))
	return total

static func experience(s: Dictionary) -> float:
	var size := GameData.store_opt("sizes", str(s.size))
	var e := 0.30 + 0.30 * float(s.staff) / maxf(float(size.max_staff), 1.0)
	e += float(GameData.store_opt("facades", str(s.facade)).get("exp", 0.0)) * 3.0
	e += float(layout_opt(str(s.get("layout", "open"))).get("exp", 0.0))
	for id in s.get("services", []):
		e += float(service_opt(str(id)).get("exp", 0.0))
	e += float(s.get("display_level", 0)) * 0.025
	e += float(s.get("service_level", 0)) * 0.035
	return clampf(e, 0.0, 1.0)

static func open_cost(s: Dictionary) -> float:
	var size := GameData.store_opt("sizes", str(s.size))
	return float(size.open) * float(GameData.country(str(s.country)).open) * float(GameData.store_opt("facades", str(s.facade)).get("cost", 1.0))

static func monthly_cost(s: Dictionary) -> float:
	var size := GameData.store_opt("sizes", str(s.size))
	var ct := GameData.country(str(s.country))
	return float(size.rent) * float(ct.rent) + float(s.staff) * float(GameData.stores().staff_wage) * float(ct.wage) + service_cost(s) + float(s.get("display_level", 0)) * 850.0 + float(s.get("service_level", 0)) * 1250.0 + float(s.get("local_marketing", 0)) * 4200.0

## Motivo pelo qual não dá para abrir (vazio = pode).
static func blocker(c: Company, s: Dictionary) -> String:
	var ct := GameData.country(str(s.country))
	var size := GameData.store_opt("sizes", str(s.size))
	if ct.is_empty() or size.is_empty() or GameData.store_opt("facades", str(s.facade)).is_empty():
		return "Escolha inválida"
	if not (ct.cities as Array).has(str(s.city)):
		return "Cidade inválida"
	if c.reputation < float(ct.rep):
		return "%s exige reputação %d" % [ct.name, int(ct.rep)]
	if c.reputation < float(size.rep):
		return "%s exige reputação %d" % [size.name, int(size.rep)]
	if count_in(c, str(s.country)) >= int(GameData.stores().max_per_country):
		return "Máx. %d lojas por país" % int(GameData.stores().max_per_country)
	if c.stores.size() >= int(GameData.stores().max_total):
		return "Limite de %d lojas" % int(GameData.stores().max_total)
	return ""

static func _clean(c: Company, spec: Dictionary) -> Dictionary:
	var s := spec.duplicate(true)
	var size := GameData.store_opt("sizes", str(s.get("size", "kiosk")))
	s["staff"] = clampi(int(s.get("staff", 1)), 1, int(size.get("max_staff", 1)))
	if layout_opt(str(s.get("layout", "open"))).is_empty():
		s["layout"] = "open"
	var valid_services: Array = []
	for service_id in s.get("services", []):
		if not service_opt(str(service_id)).is_empty() and not valid_services.has(str(service_id)):
			valid_services.append(str(service_id))
	s["services"] = valid_services
	s["inventory"] = (s.get("inventory", {}) as Dictionary).duplicate()
	s["inventory_cost"] = (s.get("inventory_cost", {}) as Dictionary).duplicate()
	s["featured_product"] = int(s.get("featured_product", 0))
	s["display_level"] = clampi(int(s.get("display_level", 0)), 0, 3)
	s["service_level"] = clampi(int(s.get("service_level", 0)), 0, 3)
	s["local_marketing"] = clampi(int(s.get("local_marketing", 0)), 0, 3)
	s["revenue_month"] = float(s.get("revenue_month", 0.0))
	s["cogs_month"] = float(s.get("cogs_month", 0.0))
	s["commission_month"] = float(s.get("commission_month", 0.0))
	s["units_month"] = int(s.get("units_month", 0))
	s["last_units"] = int(s.get("last_units", 0))
	s["last_month_day"] = int(s.get("last_month_day", 0))
	s["last_net"] = float(s.get("last_net", 0.0))
	s["last_revenue"] = float(s.get("last_revenue", 0.0))
	if str(s.get("name", "")).strip_edges() == "":
		s["name"] = "%s %s" % [c.company_name, str(s.get("city", ""))]
	return s

static func open(c: Company, spec: Dictionary) -> Dictionary:
	var s := _clean(c, spec)
	var why := blocker(c, s)
	if why != "":
		return c._fail(why)
	var cost := open_cost(s)
	if c.money < cost + monthly_cost(s):
		return c._fail("Caixa insuficiente: abertura %s + 1º mês %s" % [Fmt.money(cost), Fmt.money(monthly_cost(s))])
	c._cash_out(cost, "capex")
	s["id"] = c._new_id()
	s["open_day"] = c.day
	s["units"] = 0
	s["revenue"] = 0.0
	s["revenue_month"] = 0.0
	s["cogs_month"] = 0.0
	s["commission_month"] = 0.0
	s["units_month"] = 0
	s["last_units"] = 0
	s["last_month_day"] = 0
	s["last_net"] = 0.0
	s["last_revenue"] = 0.0
	s["carry"] = {}
	s["inventory"] = {}
	s["inventory_cost"] = {}
	c.stores.append(s)
	c.add_log("Nova loja: %s (%s)" % [s.name, GameData.country(str(s.country)).name], "good", "success")
	return c._ok("Loja aberta: %s" % s.name)

## Muda fachada e equipe (reforma cobra uma taxa); país, cidade e tamanho não mudam.
static func update(c: Company, id: int, facade: String, staff: int, layout: String = "", services: Variant = null, featured_product: int = -1) -> Dictionary:
	var store: Variant = get_store(c, id)
	if store == null:
		return c._fail("Loja não encontrada")
	var size := GameData.store_opt("sizes", str(store.size))
	staff = clampi(staff, 1, int(size.max_staff))
	if not layout.is_empty() and layout_opt(layout).is_empty():
		return c._fail("Layout inválido")
	var clean_services: Array = store.get("services", []).duplicate()
	if services != null:
		clean_services.clear()
		for service_id in services:
			if service_opt(str(service_id)).is_empty():
				return c._fail("Serviço inválido")
			if not clean_services.has(str(service_id)):
				clean_services.append(str(service_id))
	if featured_product >= 0 and featured_product > 0 and c.get_product(featured_product) == null:
		return c._fail("Produto em destaque não encontrado")
	var new_layout := str(store.get("layout", "open")) if layout.is_empty() else layout
	var fee := 0.0
	if facade != str(store.facade) or new_layout != str(store.get("layout", "open")):
		fee = float(GameData.stores().redecor_fee) * float(GameData.country(str(store.country)).open)
	if c.money < fee:
		return c._fail("Reforma custa %s" % Fmt.money(fee))
	if fee > 0.0:
		c._cash_out(fee, "capex")
	store.facade = facade
	store.staff = staff
	store.layout = new_layout
	store.services = clean_services
	if featured_product >= 0:
		store.featured_product = featured_product
	return c._ok("Loja atualizada")
## Investimentos específicos por loja: exposição, atendimento e marketing local.
static func upgrade(c: Company, id: int, kind: String) -> Dictionary:
	var store: Variant = get_store(c, id)
	if store == null:
		return c._fail("Loja não encontrada")
	var field := ""
	var capex := 0.0
	match kind:
		"display":
			field = "display_level"
			capex = 65000.0
		"service":
			field = "service_level"
			capex = 52000.0
		"marketing":
			field = "local_marketing"
			capex = 38000.0
		_:
			return c._fail("Investimento inválido")
	var level := int(store.get(field, 0))
	if level >= 3:
		return c._fail("Esta melhoria já está no nível máximo")
	var cost := capex * pow(float(level + 1), 1.55) * float(GameData.country(str(store.country)).open)
	if c.money < cost:
		return c._fail("Investimento exige %s" % Fmt.money(cost))
	c._cash_out(cost, "capex")
	store[field] = level + 1
	c.add_log("Loja %s: melhoria %s nível %d" % [store.name, kind, level + 1], "good", "success")
	return c._ok("Melhoria instalada", {"level": level + 1, "cost": cost})

static func close(c: Company, id: int) -> Dictionary:
	var s: Variant = get_store(c, id)
	if s == null:
		return c._fail("Loja não encontrada")
	return_inventory(c, id)
	c._cash_in(open_cost(s) * 0.3, "capex")
	c.stores.erase(s)
	c.add_log("Loja %s fechada" % s.name, "info")
	return c._ok("Loja fechada")

## Vendas/dia estimadas (un.) com os produtos atuais.
static func forecast(c: Company, s: Dictionary) -> float:
	var total := 0.0
	for cat_id in c.market_stats:
		var stats: Dictionary = c.market_stats[cat_id]
		var attr: Dictionary = stats.get("attr", {})
		var denom := maxf(float(stats.get("denom", 1.0)), 0.001)
		var local := _local(c, str(cat_id), s)
		for pid in attr:
			var p: Product = c.get_product(int(pid))
			if p != null and p.state == Product.STATE_RELEASED:
				total += local * float(attr[pid]) / denom
	return total

static func _local(c: Company, cat_id: String, s: Dictionary) -> float:
	var size := GameData.store_opt("sizes", str(s.size))
	var ct := GameData.country(str(s.country))
	var layout := layout_opt(str(s.get("layout", "open")))
	var flow := float(layout.get("flow", 1.0))
	return c.market.market_size(cat_id, c.day) * float(ct.w) * float(size.reach) * (0.6 + 0.8 * experience(s)) * flow * service_multiplier(s, "sales") * (1.0 + 0.04 * float(s.get("display_level", 0))) * (1.0 + 0.035 * float(s.get("local_marketing", 0))) * (1.0 + 0.4 * float(c.buzz.get(str(s.country), 0.0)))

## Estoque físico: transfere unidades do estoque central para cada loja antes da venda.
static func inventory_total(c: Company, product_id: int) -> int:
	var total := 0
	for store in c.stores:
		total += int((store.get("inventory", {}) as Dictionary).get(str(product_id), 0))
	return total

static func store_inventory_total(c: Company, store_id: int) -> int:
	var store: Variant = get_store(c, store_id)
	if store == null:
		return 0
	var total := 0
	for qty in (store.get("inventory", {}) as Dictionary).values():
		total += maxi(0, int(qty))
	return total

static func inventory_value(c: Company) -> float:
	var total := 0.0
	for store in c.stores:
		var inventory: Dictionary = store.get("inventory", {})
		var costs: Dictionary = store.get("inventory_cost", {})
		for pid in inventory:
			var unit_cost := float(costs.get(str(pid), 0.0))
			if unit_cost <= 0.0:
				var p: Product = c.get_product(int(pid))
				if p != null:
					unit_cost = p.avg_cost
			total += float(inventory[pid]) * unit_cost
	return total

static func return_inventory(c: Company, store_id: int, product_id: int = -1) -> int:
	var store: Variant = get_store(c, store_id)
	if store == null:
		return 0
	var inventory: Dictionary = store.get("inventory", {})
	var costs: Dictionary = store.get("inventory_cost", {})
	var returned := 0
	for key in inventory.keys():
		if product_id >= 0 and int(key) != product_id:
			continue
		var p: Product = c.get_product(int(key))
		if p != null:
			var qty := maxi(0, int(inventory[key]))
			var store_cost := float(costs.get(str(key), p.avg_cost))
			var total_qty := p.stock + qty
			if total_qty > 0:
				p.avg_cost = (float(p.stock) * p.avg_cost + float(qty) * store_cost) / float(total_qty)
			p.stock = total_qty
			returned += qty
		inventory.erase(key)
		costs.erase(str(key))
	store.inventory = inventory
	store.inventory_cost = costs
	return returned

static func daily(c: Company) -> void:
	for store in c.stores:
		var inventory: Dictionary = store.get("inventory", {})
		var carry: Dictionary = store.get("carry", {})
		for cat_id in c.market_stats:
			var stats: Dictionary = c.market_stats[cat_id]
			var attr: Dictionary = stats.get("attr", {})
			var denom := maxf(float(stats.get("denom", 1.0)), 0.001)
			var local := _local(c, str(cat_id), store)
			for pid in attr:
				var p: Product = c.get_product(int(pid))
				if p == null or p.state != Product.STATE_RELEASED:
					continue
				var expected := local * float(attr[pid]) / denom
				var target := maxi(0, int(ceil(expected * 7.0)))
				var key := str(pid)
				var current := maxi(0, int(inventory.get(key, 0)))
				var transfer := mini(maxi(0, target - current), p.stock)
				if transfer > 0:
					var old_cost := float(store.get("inventory_cost", {}).get(key, p.avg_cost))
					var new_qty := current + transfer
					store.inventory_cost[key] = (float(current) * old_cost + float(transfer) * p.avg_cost) / float(maxi(1, new_qty))
					p.stock -= transfer
					inventory[key] = new_qty
				var fractional := expected * c.rng.randf_range(0.85, 1.15) + float(carry.get(key, 0.0))
				var wanted := int(floor(fractional))
				carry[key] = fractional - float(wanted)
				var sold := mini(wanted, maxi(0, int(inventory.get(key, 0))))
				var remaining := maxi(0, int(inventory.get(key, 0)) - sold)
				inventory[key] = remaining
				var store_unit_cost := float(store.get("inventory_cost", {}).get(key, p.avg_cost))
				if remaining <= 0:
					store.inventory_cost.erase(key)
				p.lost_ema = p.lost_ema * 0.9 + float(wanted - sold) * 0.1 / 3.0
				if sold > 0:
					c._book_sale(p, sold, str(cat_id), true, store_unit_cost)
					var cost := float(sold) * store_unit_cost
					store.units = int(store.get("units", 0)) + sold
					store.units_month = int(store.get("units_month", 0)) + sold
					store.revenue = float(store.get("revenue", 0.0)) + float(sold) * p.price
					store.revenue_month = float(store.get("revenue_month", 0.0)) + float(sold) * p.price
					store.cogs_month = float(store.get("cogs_month", 0.0)) + cost
					stats["retail_units"] = int(stats.get("retail_units", 0)) + sold
					stats["retail_revenue"] = float(stats.get("retail_revenue", 0.0)) + float(sold) * p.price
					c.market_stats[cat_id] = stats
					store.commission_month = float(store.get("commission_month", 0.0)) + float(sold) * p.price * c.deal_commission(str(cat_id))
					p.store_ema = p.store_ema * 0.95 + float(sold) * 0.05
		store.inventory = inventory
		store.carry = carry


static func monthly(c: Company) -> void:
	for store in c.stores:
		var operating_cost := monthly_cost(store)
		c._expense(operating_cost, "rent")
		var d := (experience(store) - 0.5) * 0.6
		if absf(d) > 0.01:
			Loyalty.change(c, d, "Loja %s" % store.name)
		for service_id in store.get("services", []):
			var service := service_opt(str(service_id))
			var loyalty_gain := float(service.get("loyalty", 0.0))
			if loyalty_gain > 0.0:
				Loyalty.change(c, loyalty_gain, "%s: %s" % [store.name, service.name])
			var awareness_gain := float(service.get("aware", 0.0))
			var featured: Product = c.get_product(int(store.get("featured_product", 0)))
			if awareness_gain > 0.0 and featured != null and featured.state == Product.STATE_RELEASED:
				featured.awareness = clampf(featured.awareness + awareness_gain, 0.0, 1.0)
		store.last_revenue = float(store.get("revenue_month", 0.0))
		store.last_net = float(store.get("revenue_month", 0.0)) - float(store.get("cogs_month", 0.0)) - float(store.get("commission_month", 0.0)) - operating_cost
		store.last_units = int(store.get("units_month", 0))
		store.last_month_day = c.day
		store.revenue_month = 0.0
		store.cogs_month = 0.0
		store.commission_month = 0.0
		store.units_month = 0

static func total_monthly(c: Company) -> float:
	var t := 0.0
	for s in c.stores:
		t += monthly_cost(s)
	return t

## Receita mensal estimada (30 dias) de uma loja com os produtos atuais.
static func est_revenue(c: Company, s: Dictionary) -> float:
	var total := 0.0
	for cat_id in c.market_stats:
		var stats: Dictionary = c.market_stats[cat_id]
		var attr: Dictionary = stats.get("attr", {})
		var denom := maxf(float(stats.get("denom", 1.0)), 0.001)
		var local := _local(c, str(cat_id), s)
		for pid in attr:
			var p: Product = c.get_product(int(pid))
			if p != null and p.state == Product.STATE_RELEASED:
				total += local * float(attr[pid]) / denom * p.price
	return total * float(Rules.DAYS_IN_MONTH)

static func est_net(c: Company, s: Dictionary) -> float:
	var contribution := 0.0
	for cat_id in c.market_stats:
		var stats: Dictionary = c.market_stats[cat_id]
		var attr: Dictionary = stats.get("attr", {})
		var denom := maxf(float(stats.get("denom", 1.0)), 0.001)
		var local := _local(c, str(cat_id), s)
		for pid in attr:
			var p: Product = c.get_product(int(pid))
			if p == null or p.state != Product.STATE_RELEASED:
				continue
			var units_day := local * float(attr[pid]) / denom
			var unit_cost := p.avg_cost if p.avg_cost > 0.0 else c.current_unit_cost(p)
			contribution += units_day * maxf(0.0, p.price - unit_cost - p.price * c.deal_commission(str(cat_id)))
	return contribution * float(Rules.DAYS_IN_MONTH) - monthly_cost(s)

## Resumo por país: [{id, name, color, count, units, revenue, net}] só dos países com loja.
static func country_summary(c: Company) -> Array:
	var by := {}
	for s in c.stores:
		var k := str(s.country)
		if not by.has(k):
			var ct := GameData.country(k)
			by[k] = {"id": k, "name": str(ct.name), "color": str(ct.color), "count": 0, "units": 0, "revenue": 0.0, "net": 0.0}
		var e: Dictionary = by[k]
		e.count = int(e.count) + 1
		e.units = int(e.units) + int(s.units)
		e.revenue = float(e.revenue) + float(s.revenue)
		var net := est_net(c, s)
		if int(s.get("last_month_day", 0)) > 0:
			net = float(s.get("last_net", net))
		e.net = float(e.net) + net
	var res: Array = by.values()
	res.sort_custom(func(a, b): return float(a.net) > float(b.net))
	return res
