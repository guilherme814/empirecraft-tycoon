class_name Objectives
extends RefCounted
## Objetivos da empresa. O progresso é sempre derivado do estado do jogo (nada é salvo aqui);
## a 1C acrescenta recompensas e o registro de objetivos já resgatados.

static func all(c: Company) -> Array:
	var released := c.released_products().size()
	var profit := 0.0
	for p in c.released_products():
		profit += (p as Product).profit_total()
	var os_v := int(c.own_os.get("version", 0)) if c.own_os is Dictionary else 0
	var lic := (c.own_os.get("licensees", []) as Array).size() if c.own_os is Dictionary else 0
	return [
		_o("launch1", "Lançar o primeiro produto", released, 1, "%d/%d"),
		_o("team5", "Montar uma equipe de 5 pessoas", c.staff.size(), 5, "%d/%d"),
		_o("store1", "Abrir a primeira loja", c.stores.size(), 1, "%d/%d"),
		_o("rep40", "Chegar a 40 de reputação", int(c.reputation), 40, "%d/%d"),
		_o("products3", "Ter 3 produtos no mercado", released, 3, "%d/%d"),
		_o("chip1", "Projetar o primeiro processador", c.chips.size(), 1, "%d/%d"),
		_o("profit100k", "Lucrar R$ 100 mil com produtos", int(profit), 100000, "money"),
		_o("os2", "Lançar a versão 2 do seu sistema", os_v, 2, "v%d/v%d"),
		_o("stores5", "Ter 5 lojas", c.stores.size(), 5, "%d/%d"),
		_o("team15", "Chegar a 15 funcionários", c.staff.size(), 15, "%d/%d"),
		_o("rep70", "Chegar a 70 de reputação", int(c.reputation), 70, "%d/%d"),
		_o("lic3", "Licenciar seu sistema para 3 marcas", lic, 3, "%d/%d"),
		_o("profit5m", "Lucrar R$ 5 mi com produtos", int(profit), 5000000, "money"),
	]

static func _o(id: String, title: String, value: int, goal: int, fmt: String) -> Dictionary:
	var text := ""
	if fmt == "money":
		text = "%s / %s" % [Fmt.money(float(value)), Fmt.money(float(goal))]
	elif fmt.count("%") == 2 and fmt.begins_with("v"):
		text = fmt % [value, goal]
	else:
		text = fmt % [value, goal]
	return {"id": id, "title": title, "value": value, "goal": goal,
		"progress": clampf(float(value) / float(maxi(goal, 1)), 0.0, 1.0), "done": value >= goal, "text": text}

## Os próximos objetivos ainda não cumpridos, na ordem da lista.
static func active(c: Company, limit: int = 3) -> Array:
	var out: Array = []
	for o in all(c):
		if not bool(o.done):
			out.append(o)
			if out.size() >= limit:
				break
	return out

static func done_count(c: Company) -> int:
	var n := 0
	for o in all(c):
		if bool(o.done):
			n += 1
	return n

## Nota de reputação para o HUD.
static func grade(rep: float) -> String:
	if rep >= 90.0: return "A+"
	if rep >= 80.0: return "A"
	if rep >= 70.0: return "B+"
	if rep >= 60.0: return "B"
	if rep >= 45.0: return "C"
	if rep >= 25.0: return "D"
	return "E"

## Título de reputação mostrado no perfil do HUD.
static func rep_title(rep: float) -> String:
	if rep >= 90.0: return "Líder mundial"
	if rep >= 75.0: return "Referência do setor"
	if rep >= 60.0: return "Marca respeitada"
	if rep >= 40.0: return "Em crescimento"
	if rep >= 20.0: return "Emergente"
	return "Iniciante"

## Posição da sua empresa entre todas as marcas (por valor da empresa). 1 = a maior.
static func rank(c: Company) -> int:
	var mine := c.company_value()
	var n := 1
	for r in c.market.rivals:
		if float(r.get("value", 0.0)) > mine:
			n += 1
	return n

## Soma dos clientes que já compraram produtos seus e a média de novos por semana.
static func customers(c: Company) -> Dictionary:
	var total := 0
	var weekly := 0.0
	for p in c.released_products():
		total += (p as Product).units_total
		weekly += ((p as Product).ema_units + (p as Product).store_ema) * 7.0
	return {"total": total, "weekly": int(round(weekly))}

## Receita média por dia (mês passado; ou o mês atual enquanto não houve fechamento).
static func daily_revenue(c: Company) -> float:
	if c.last_income > 0.0:
		return c.last_income / 30.0
	return c.income_month / float((c.day % 30) + 1)

## Compacta números grandes: 1.234 -> "1,2 mil", 12.400.000 -> "12,4 mi".
static func short(n: float) -> String:
	if n >= 1.0e9: return "%s bi" % Fmt.dec(n / 1.0e9, 1)
	if n >= 1.0e6: return "%s mi" % Fmt.dec(n / 1.0e6, 1)
	if n >= 1.0e4: return "%s mil" % Fmt.dec(n / 1.0e3, 1)
	return Fmt.thousands(int(n))
