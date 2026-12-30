class_name InventorySimulation
extends RefCounted

static func initialize_product(product: Dictionary) -> Dictionary:
	var p := product.duplicate(true)
	if not p.has("stock_on_hand"):
		p["stock_on_hand"] = maxi(0, int(p.get("initial_stock", 0)))
	if not p.has("units_produced"):
		p["units_produced"] = 0
	if not p.has("units_sold_total"):
		p["units_sold_total"] = int(p.get("lifetime_units", 0))
	if not p.has("units_lost_total"):
		p["units_lost_total"] = 0
	return p

static func production_capacity(product: Dictionary) -> int:
	return maxi(0, int(product.get("capacity", product.get("daily_capacity", 0))))

static func produce(product: Dictionary, capacity_factor: float = 1.0) -> Dictionary:
	var p := initialize_product(product)
	if not bool(p.get("active", true)):
		p["last_produced"] = 0
		return p
	var base_capacity := production_capacity(p)
	var factor := clampf(capacity_factor, 0.0, 1.0)
	var cap := int(floor(float(base_capacity) * factor))
	p["last_production_factor"] = factor
	p["last_production_capacity"] = cap
	var max_stock := maxi(cap * 30, int(p.get("warehouse_capacity", cap * 30)))
	var produced := mini(cap, maxi(0, max_stock - int(p.stock_on_hand)))
	p["stock_on_hand"] = int(p.stock_on_hand) + produced
	p["units_produced"] = int(p.units_produced) + produced
	p["last_produced"] = produced
	return p

static func sell(product: Dictionary, requested: int) -> Dictionary:
	var p := initialize_product(product)
	var sold := mini(maxi(0, requested), int(p.stock_on_hand))
	p["stock_on_hand"] = int(p.stock_on_hand) - sold
	p["units_sold_total"] = int(p.units_sold_total) + sold
	p["units_lost_total"] = int(p.get("units_lost_total", 0)) + maxi(0, requested - sold)
	p["last_units"] = sold
	p["last_demand"] = requested
	return {"product": p, "sold": sold, "lost": maxi(0, requested - sold)}
