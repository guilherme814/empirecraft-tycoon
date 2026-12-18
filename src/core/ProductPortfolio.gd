class_name ProductPortfolio
extends RefCounted
## Operações de portfólio sem dependência de UI: linhagem e comparação A/B.
## Os valores são recalculados com o estado atual da empresa; nada é persistido em cache.

static func lineage(c: Company, product_id: int) -> Array:
	var product: Product = c.get_product(product_id)
	if product == null:
		return []
	var root := product
	var visited: Dictionary = {}
	while root.base_product_id > 0 and not visited.has(root.id):
		visited[root.id] = true
		var parent: Product = c.get_product(root.base_product_id)
		if parent == null:
			break
		root = parent
	var out: Array = [root]
	var frontier: Array = [root.id]
	var seen: Dictionary = {root.id: true}
	while not frontier.is_empty():
		var parent_id := int(frontier.pop_front())
		var children: Array = []
		for candidate in c.products:
			if candidate.base_product_id == parent_id and not seen.has(candidate.id):
				children.append(candidate)
		children.sort_custom(func(a, b): return a.id < b.id)
		for child in children:
			seen[child.id] = true
			out.append(child)
			frontier.append(child.id)
	return out

static func _snapshot(c: Company, p: Product) -> Dictionary:
	var quality := c.effective_quality(p) if p.quality > 0.0 else c.estimate_final_quality(p.category, p.specs, p.design, p.os_id, p.mfr)
	var unit_cost := c.current_unit_cost(p)
	var fair := c.fair_price(p.category, quality)
	var engineering := Components.analysis(c, p.category, p.specs, p.design)
	return {
		"id": p.id,
		"name": p.pname,
		"generation": p.generation,
		"variant_label": p.variant_label,
		"state": p.state,
		"price": p.price,
		"quality": quality,
		"unit_cost": unit_cost,
		"fair_price": fair,
		"margin": (p.price - unit_cost) / maxf(p.price, 1.0),
		"weight_g": float(engineering.get("weight_g", 0.0)),
		"temperature_c": float(engineering.get("temperature_c", 0.0)),
		"autonomy": float(engineering.get("autonomy", 1.0)),
		"thermal_load": float(engineering.get("thermal_load", 0.0)),
	}

## Compara dois produtos da mesma categoria usando qualidade, custo, preço e engenharia.
## O delta é sempre B - A; valores positivos não significam necessariamente algo melhor.
static func compare(c: Company, product_a_id: int, product_b_id: int) -> Dictionary:
	var a: Product = c.get_product(product_a_id)
	var b: Product = c.get_product(product_b_id)
	if a == null or b == null:
		return {"ok": false, "msg": "Produto não encontrado"}
	if a.id == b.id:
		return {"ok": false, "msg": "Selecione dois produtos diferentes"}
	if a.category != b.category:
		return {"ok": false, "msg": "A comparação A/B exige produtos da mesma categoria"}
	var sa := _snapshot(c, a)
	var sb := _snapshot(c, b)
	var delta := {}
	for key in ["quality", "unit_cost", "fair_price", "margin", "weight_g", "temperature_c", "autonomy", "thermal_load"]:
		delta[key] = float(sb[key]) - float(sa[key])
	return {"ok": true, "category": a.category, "a": sa, "b": sb, "delta": delta}
