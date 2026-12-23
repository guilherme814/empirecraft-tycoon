class_name Stores
extends RefCounted
## Lojas próprias (versão enxuta): o jogador escolhe país, cidade, tamanho, fachada e equipe.
## Cada loja vende localmente os produtos lançados (demanda extra do país) e custa aluguel + salários.

static func get_store(c: Company, id: int) -> Variant:
	for s in c.stores:
		if int(s.id) == id:
			return s
	return null

# ───────────── prateleiras ─────────────
# Cada loja tem espaços de prateleira (4 por módulo). Só produtos LANÇADOS por você entram. Produto fora da
# prateleira vende pouco (o cliente precisa pedir ao vendedor). Com a reposição automática ligada, os mais
# novos ocupam os espaços vazios; ao mexer à mão, a reposição automática desliga.

const SLOTS_PER_SHELF := 4
const SHELVES := {"kiosk": 1, "store": 2, "flagship": 3}
const OFF_SHELF_MULT := 0.3

static func capacity(s: Dictionary) -> int:
	return int(SHELVES.get(str(s.get("size", "kiosk")), 1)) * SLOTS_PER_SHELF

## Prateleira normalizada (sem alterar a loja): lista com `capacity` ids (0 = vazio).
static func view_shelf(c: Company, s: Dictionary) -> Array:
	var cap := capacity(s)
	var saved: Array = s.get("shelf", [])
	var out: Array = []
	var seen := {}
	for i in cap:
		var pid := int(saved[i]) if i < saved.size() else 0
		var p: Product = c.get_product(pid) if pid != 0 else null
		if p != null and p.state == Product.STATE_RELEASED and not seen.has(pid):
			out.append(pid)
			seen[pid] = true
		else:
			out.append(0)
	if bool(s.get("auto", true)):
		var fresh: Array = c.released_products()
		fresh.sort_custom(func(a, b): return int(a.release_day) > int(b.release_day) or (int(a.release_day) == int(b.release_day) and int(a.id) > int(b.id)))
		var k := 0
		for i in cap:
			if int(out[i]) != 0:
				continue
			while k < fresh.size() and seen.has(int(fresh[k].id)):
				k += 1
			if k >= fresh.size():
				break
			out[i] = int(fresh[k].id)
			seen[int(fresh[k].id)] = true
	return out

## Grava a prateleira normalizada na loja (limpa produtos retirados do mercado e repõe).
static func sync(c: Company, s: Dictionary) -> void:
	s["shelf"] = view_shelf(c, s)
	if not s.has("auto"):
		s["auto"] = true

static func on_shelf(c: Company, s: Dictionary, pid: int) -> bool:
	return view_shelf(c, s).has(pid)

## Produtos lançados que NÃO estão na prateleira (estoque da loja).
static func in_stock(c: Company, s: Dictionary) -> Array:
	var on := view_shelf(c, s)
	return c.released_products().filter(func(p): return not on.has(int(p.id)))

static func place(c: Company, id: int, slot: int, pid: int) -> Dictionary:
	var s: Variant = get_store(c, id)
	if s == null:
		return c._fail("Loja não encontrada")
	var p: Product = c.get_product(pid)
	if p == null or p.state != Product.STATE_RELEASED:
		return c._fail("Só produtos à venda vão para a prateleira")
	if slot < 0 or slot >= capacity(s):
		return c._fail("Espaço inválido")
	sync(c, s)
	var sh: Array = s.shelf
	var old := sh.find(pid)
	if old != -1:
		sh[old] = 0
	sh[slot] = pid
	s["auto"] = false
	return c._ok("%s na prateleira" % p.pname)

static func remove(c: Company, id: int, slot: int) -> Dictionary:
	var s: Variant = get_store(c, id)
	if s == null:
		return c._fail("Loja não encontrada")
	if slot < 0 or slot >= capacity(s):
		return c._fail("Espaço inválido")
	sync(c, s)
	var pid := int((s.shelf as Array)[slot])
	if pid == 0:
		return c._fail("Espaço já está vazio")
	(s.shelf as Array)[slot] = 0
	s["auto"] = false
	var p: Product = c.get_product(pid)
	return c._ok("%s saiu da prateleira" % (p.pname if p != null else "Produto"))

## Revestimento da parede de fundo: "" mantém a cor da fachada. É só visual e grátis.
const WALLS := [
	{"id": "", "name": "Padrão"},
	{"id": "marble", "name": "Mármore"},
	{"id": "wood", "name": "Madeira"},
	{"id": "concrete", "name": "Concreto"},
	{"id": "panel", "name": "Painel"},
	{"id": "slats", "name": "Ripado"},
]

static func wall_ok(id: String) -> bool:
	for w in WALLS:
		if str(w.id) == id:
			return true
	return false

static func set_wall(c: Company, id: int, wall: String) -> Dictionary:
	var s: Variant = get_store(c, id)
	if s == null:
		return c._fail("Loja não encontrada")
	if not wall_ok(wall):
		return c._fail("Revestimento desconhecido")
	s["wall"] = wall
	return c._ok("Parede atualizada")

static func set_auto(c: Company, id: int, on: bool) -> Dictionary:
	var s: Variant = get_store(c, id)
	if s == null:
		return c._fail("Loja não encontrada")
	s["auto"] = on
	if on:
		sync(c, s)
	return c._ok("Reposição automática %s" % ("ligada" if on else "desligada"))

## Fração das vendas locais mantida por produto: 1.0 na prateleira, OFF_SHELF_MULT fora dela.
## Rascunhos de loja (sem id) contam como abastecidos.
static func shelf_mult(c: Company, s: Dictionary, pid: int, on: Array = []) -> float:
	if not s.has("id"):
		return 1.0
	var sh := on if not on.is_empty() else view_shelf(c, s)
	return 1.0 if sh.has(pid) else OFF_SHELF_MULT

static func default_spec(country: String = "br") -> Dictionary:
	var ct := GameData.country(country)
	return {"country": country, "city": str(ct.cities[0]), "size": "kiosk", "facade": "minimal", "staff": 1, "name": ""}

static func count_in(c: Company, country: String) -> int:
	var n := 0
	for s in c.stores:
		if str(s.country) == country:
			n += 1
	return n

static func experience(s: Dictionary) -> float:
	var size := GameData.store_opt("sizes", str(s.size))
	var e := 0.30 + 0.30 * float(s.staff) / maxf(float(size.max_staff), 1.0)
	e += float(GameData.store_opt("facades", str(s.facade)).get("exp", 0.0)) * 3.0
	return clampf(e, 0.0, 1.0)

static func open_cost(s: Dictionary) -> float:
	var size := GameData.store_opt("sizes", str(s.size))
	return float(size.open) * float(GameData.country(str(s.country)).open) * float(GameData.store_opt("facades", str(s.facade)).get("cost", 1.0))

static func monthly_cost(s: Dictionary) -> float:
	var size := GameData.store_opt("sizes", str(s.size))
	var ct := GameData.country(str(s.country))
	return float(size.rent) * float(ct.rent) + float(s.staff) * float(GameData.stores().staff_wage) * float(ct.wage)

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
	return ""

static func _clean(c: Company, spec: Dictionary) -> Dictionary:
	var s := spec.duplicate(true)
	var size := GameData.store_opt("sizes", str(s.get("size", "kiosk")))
	s["staff"] = clampi(int(s.get("staff", 1)), 1, int(size.get("max_staff", 1)))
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
	s["carry"] = {}
	s["auto"] = true
	c.stores.append(s)
	sync(c, s)
	c.add_log("Nova loja: %s (%s)" % [s.name, GameData.country(str(s.country)).name], "good", "success")
	return c._ok("Loja aberta: %s" % s.name)

## Muda fachada e equipe (reforma cobra uma taxa); país, cidade e tamanho não mudam.
static func update(c: Company, id: int, facade: String, staff: int) -> Dictionary:
	var s: Variant = get_store(c, id)
	if s == null:
		return c._fail("Loja não encontrada")
	var size := GameData.store_opt("sizes", str(s.size))
	if size.is_empty() or GameData.store_opt("facades", facade).is_empty():
		return c._fail("Fachada ou tamanho de loja inválido")
	staff = clampi(staff, 1, int(size.max_staff))
	var fee := 0.0
	if facade != str(s.facade):
		fee = float(GameData.stores().redecor_fee) * float(GameData.country(str(s.country)).open)
	if c.money < fee:
		return c._fail("Reforma custa %s" % Fmt.money(fee))
	if fee > 0.0:
		c._cash_out(fee, "capex")
	s.facade = facade
	s.staff = staff
	return c._ok("Loja atualizada")

static func close(c: Company, id: int) -> Dictionary:
	var s: Variant = get_store(c, id)
	if s == null:
		return c._fail("Loja não encontrada")
	c._cash_in(open_cost(s) * 0.3, "capex")
	c.stores.erase(s)
	c.add_log("Loja %s fechada" % s.name, "info")
	return c._ok("Loja fechada")

## Vendas/dia estimadas (un.) com os produtos atuais.
static func forecast(c: Company, s: Dictionary) -> float:
	var total := 0.0
	var on := view_shelf(c, s) if s.has("id") else []
	for cat_id in c.market_stats:
		var st: Dictionary = c.market_stats[cat_id]
		var f := 1.0
		if s.has("id"):
			var attr: Dictionary = st.get("attr", {})
			var sum_all := 0.0
			var sum_on := 0.0
			for pid in attr:
				sum_all += float(attr[pid])
				if on.has(int(pid)):
					sum_on += float(attr[pid])
			if sum_all > 0.0:
				var frac := sum_on / sum_all
				f = frac + (1.0 - frac) * OFF_SHELF_MULT
		total += _local(c, str(cat_id), s) * float(st.get("share", 0.0)) * f
	return total

## Lojas além das 3 primeiras de um país dividem a mesma clientela: cada nova loja rende menos
## (a rede continua crescendo, mas o aluguel e a equipe passam a pesar mais que a venda extra).
const SAT_FREE := 3
const SAT_RATE := 0.2

static func saturation(c: Company, country: String, is_new: bool) -> float:
	var n := count_in(c, country) + (1 if is_new else 0)
	return 1.0 / (1.0 + SAT_RATE * float(maxi(n - SAT_FREE, 0)))

static func _local(c: Company, cat_id: String, s: Dictionary) -> float:
	var size := GameData.store_opt("sizes", str(s.size))
	var ct := GameData.country(str(s.country))
	return c.market.market_size(cat_id, c.day) * float(ct.w) * float(size.reach) * (0.6 + 0.8 * experience(s)) * (1.0 + 0.4 * float(c.buzz.get(str(s.country), 0.0))) * saturation(c, str(s.country), not s.has("id"))

static func daily(c: Company) -> void:
	for s in c.stores:
		var carry: Dictionary = s.carry
		sync(c, s)
		var on: Array = s.shelf
		for cat_id in c.market_stats:
			var st: Dictionary = c.market_stats[cat_id]
			var attr: Dictionary = st.get("attr", {})
			var denom := float(st.get("denom", 1.0))
			var local := _local(c, str(cat_id), s)
			for pid in attr:
				var p: Product = c.get_product(int(pid))
				if p == null or p.state != Product.STATE_RELEASED:
					continue
				var f := local * float(attr[pid]) / maxf(denom, 0.001) * shelf_mult(c, s, int(pid), on) * c.rng.randf_range(0.85, 1.15) + float(carry.get(str(pid), 0.0))
				var n := int(floor(f))
				carry[str(pid)] = f - float(n)
				if n > 0:
					var sold: int = c._book_sale(p, n, str(cat_id))
					p.lost_ema = p.lost_ema * 0.9 + float(n - sold) * 0.1 / 3.0
					s.units = int(s.units) + sold
					s.revenue = float(s.revenue) + float(sold) * p.price
					p.store_ema = p.store_ema * 0.95 + float(sold) * 0.05

static func monthly(c: Company) -> void:
	for s in c.stores:
		c._expense(monthly_cost(s), "rent")
		var d := (experience(s) - 0.5) * 0.6
		if absf(d) > 0.01:
			Loyalty.change(c, d, "Loja %s" % s.name)

static func total_monthly(c: Company) -> float:
	var t := 0.0
	for s in c.stores:
		t += monthly_cost(s)
	return t

## Receita mensal estimada (30 dias) de uma loja com os produtos atuais.
static func est_revenue(c: Company, s: Dictionary) -> float:
	var total := 0.0
	var on := view_shelf(c, s) if s.has("id") else []
	for cat_id in c.market_stats:
		var st: Dictionary = c.market_stats[cat_id]
		var attr: Dictionary = st.get("attr", {})
		var denom := maxf(float(st.get("denom", 1.0)), 0.001)
		var local := _local(c, str(cat_id), s)
		for pid in attr:
			var p: Product = c.get_product(int(pid))
			if p != null and p.state == Product.STATE_RELEASED:
				total += local * float(attr[pid]) / denom * p.price * shelf_mult(c, s, int(pid), on)
	return total * float(Rules.DAYS_IN_MONTH)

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
		e.net = float(e.net) + est_revenue(c, s) - monthly_cost(s)
	var res: Array = by.values()
	res.sort_custom(func(a, b): return float(a.net) > float(b.net))
	return res
