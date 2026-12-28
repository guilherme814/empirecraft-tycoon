class_name Stocks
extends RefCounted
## Bolsa de valores: carteira do jogador, abertura de capital (IPO) e preço das ações da empresa.
## Os preços dos rivais vivem em Market (rivals[].price); aqui fica o lado do jogador.

const FEE := 0.01
const MAX_PUBLIC := 0.49
const IPO_MIN_VALUE := 1500000.0

var holdings: Dictionary = {}     # nome do rival -> {"n": int, "cost": float}
var public_pct: float = 0.0       # fração da empresa em mãos do público
var ipo_day: int = -1
var ipo_price: float = 0.0
var price: float = 0.0            # ação da empresa do jogador
var hist: Array = []
var value: float = 0.0
var dividends_paid: float = 0.0
var dividends_paid_last_month: float = 0.0
var dividends_received: float = 0.0
var dividend_tax_withheld: float = 0.0

func listed() -> bool:
	return public_pct > 0.0

func holding(name: String) -> int:
	return int(holdings.get(name, {}).get("n", 0))

func portfolio_value(market: Market) -> float:
	var t := 0.0
	for name in holdings:
		var i := market.rival_index(name)
		if i >= 0:
			t += float(holdings[name].n) * float(market.rivals[i].price)
	return t

func portfolio_cost() -> float:
	var t := 0.0
	for name in holdings:
		t += float(holdings[name].cost)
	return t

## Valor da empresa do jogador (mesma fórmula dos rivais).
func update_value(c: Company) -> void:
	var annual_profit := 12.0 * (c.last_income - c.last_expense)
	var gross_value := maxf(0.0, c.money) + 10.0 * maxf(0.0, annual_profit) + 2.0 * 12.0 * c.last_income \
		+ portfolio_value(c.market) + Acquisitions.group_value(c) + 1500.0 * c.reputation
	value = maxf(0.0, gross_value - maxf(0.0, c.loan))
	var target := value / Market.SHARES * c.market.macro
	if price <= 0.0:
		price = target
	price += (target - price) * 0.3
	hist.append(price)
	if hist.size() > Market.HIST_LEN:
		hist.pop_front()

func daily(c: Company) -> void:
	if price <= 0.0:
		update_value(c)
	var target := value / Market.SHARES * c.market.macro
	price = maxf(0.05, price + (target - price) * 0.06 + price * c.rng.randf_range(-0.012, 0.012))
	hist.append(price)
	if hist.size() > Market.HIST_LEN:
		hist.pop_front()

func buy(c: Company, name: String, qty: int) -> Dictionary:
	var i := c.market.rival_index(name)
	if i < 0 or qty <= 0:
		return c._fail("Ação inválida")
	if bool(c.market.rivals[i].get("owned", false)):
		return c._fail("%s já é sua subsidiária" % name)
	var rival: Dictionary = c.market.rivals[i]
	var float_shares := int(floor(float(rival.get("shares_outstanding", Market.SHARES)) * clampf(float(rival.get("public_pct", 0.30)), 0.0, 1.0)))
	var available := maxi(0, float_shares - holding(name))
	if qty > available:
		return c._fail("Apenas %d ações estão disponíveis no mercado" % available)
	var unit := float(rival.price) * (1.0 + FEE)
	var total := unit * float(qty)
	if c.money < total:
		return c._fail("Dinheiro insuficiente")
	c._cash_out(total, "stocks")
	var h: Dictionary = holdings.get(name, {"n": 0, "cost": 0.0})
	h.n = int(h.n) + qty
	h.cost = float(h.cost) + total
	holdings[name] = h
	return c._ok("Comprou %d ações de %s" % [qty, name])

func sell(c: Company, name: String, qty: int) -> Dictionary:
	var have := holding(name)
	var i := c.market.rival_index(name)
	if i < 0 or qty <= 0 or have <= 0:
		return c._fail("Você não tem essas ações")
	qty = mini(qty, have)
	var total := float(qty) * float(c.market.rivals[i].price) * (1.0 - FEE)
	c._cash_in(total, "stocks")
	var h: Dictionary = holdings[name]
	var frac := float(qty) / float(have)
	h.cost = float(h.cost) * (1.0 - frac)
	h.n = have - qty
	if int(h.n) <= 0:
		holdings.erase(name)
	return c._ok("Vendeu %d ações de %s por %s" % [qty, name, Fmt.money(total)])

func can_ipo(c: Company) -> String:
	if c.research_level("res_capital") < 1:
		return "Pesquise Mercado de Capitais"
	if not is_finite(value) or value < IPO_MIN_VALUE:
		return "Valor mínimo %s" % Fmt.money(IPO_MIN_VALUE)
	if public_pct >= MAX_PUBLIC - 0.001:
		return "Limite de 49% atingido"
	return ""

func ipo(c: Company, pct: float) -> Dictionary:
	if not is_finite(pct) or pct <= 0.0:
		return c._fail("Percentual de abertura inválido")
	update_value(c)
	var why := can_ipo(c)
	if why != "":
		return c._fail(why)
	var available_pct := maxf(0.0, MAX_PUBLIC - clampf(public_pct, 0.0, MAX_PUBLIC))
	pct = minf(pct, available_pct)
	if pct <= 0.0:
		return c._fail("Não há participação disponível para emissão")
	var raise := pct * value * 0.95
	if not is_finite(raise) or raise <= 0.0:
		return c._fail("Captação inválida")
	c._cash_in(raise, "stocks")
	if public_pct == 0.0:
		ipo_day = c.day
		ipo_price = price
	public_pct = clampf(public_pct + pct, 0.0, MAX_PUBLIC)
	c.add_log("%s vendeu %d%% da empresa na bolsa e captou %s" % [c.company_name, int(pct * 100.0), Fmt.money(raise)], "good", "success")
	return c._ok()

## Recompra só usa o caixa livre depois de preservar dois meses de folha e aluguel.
func buyback(c: Company, pct: float) -> Dictionary:
	if not is_finite(pct) or pct <= 0.0 or public_pct <= 0.0:
		return c._fail("Percentual de recompra inválido")
	pct = minf(pct, clampf(public_pct, 0.0, MAX_PUBLIC))
	var cost := pct * value * 1.05
	var operating_reserve := 2.0 * (c.monthly_payroll() + c.monthly_rent())
	var available_cash := maxf(0.0, c.money - operating_reserve)
	if not is_finite(cost) or cost <= 0.0:
		return c._fail("Custo de recompra inválido")
	if available_cash < cost:
		return c._fail("Caixa livre insuficiente: preserve %s de reserva" % Fmt.money(operating_reserve))
	c._cash_out(cost, "stocks")
	public_pct = clampf(public_pct - pct, 0.0, MAX_PUBLIC)
	return c._ok("Recomprou %d%% das ações" % int(pct * 100.0))

func month_end(c: Company) -> void:
	update_value(c)
	dividends_paid_last_month = 0.0
	# Dividendos de rivais são creditados líquidos do imposto retido na fonte.
	for name in holdings.keys():
		var i := c.market.rival_index(str(name))
		if i < 0:
			continue
		var r: Dictionary = c.market.rivals[i]
		var gross_dividend := float(holdings[name].n) * maxf(0.0, float(r.get("dividend_per_share", 0.0)))
		if gross_dividend <= 0.0:
			continue
		var withholding := gross_dividend * float(Taxation.profile(str(r.get("country", "us"))).dividend_withholding)
		var net_dividend := maxf(0.0, gross_dividend - withholding)
		if withholding > 0.0:
			c.market.record_tax_revenue(str(r.get("country", "us")), "dividend_withholding", withholding)
			dividend_tax_withheld += withholding
		if net_dividend > 0.0:
			c._cash_in(net_dividend, "stock_dividends")
			dividends_received += net_dividend
	if listed():
		var profit := c.last_income - c.last_expense
		if profit > 0.0:
			var operating_reserve := 2.0 * (c.monthly_payroll() + c.monthly_rent())
			var free_cash := maxf(0.0, c.money - operating_reserve)
			var requested_dividend := clampf(public_pct, 0.0, MAX_PUBLIC) * profit * 0.25
			var div := minf(requested_dividend, free_cash)
			var withholding_rate := float(Taxation.profile(c.origin).dividend_withholding)
			var withholding := div * withholding_rate
			# A empresa desembolsa dividendo bruto, sem invadir sua reserva operacional.
			if div > 0.0:
				c._cash_out(div, "dividends")
				if withholding > 0.0:
					c.market.record_tax_revenue(c.origin, "dividend_withholding", withholding)
					dividend_tax_withheld += withholding
				dividends_paid += div
				dividends_paid_last_month = div
		elif profit < 0.0:
			c.reputation = maxf(0.0, c.reputation - 0.5)
			c.add_log("Acionistas insatisfeitos com o prejuízo", "bad")

func metrics(c: Company) -> Dictionary:
	var annual_profit := 12.0 * (c.last_income - c.last_expense)
	var eps := annual_profit / Market.SHARES
	var public_shares := int(round(clampf(public_pct, 0.0, MAX_PUBLIC) * Market.SHARES))
	var market_cap := maxf(0.0, price) * Market.SHARES
	var public_market_cap := maxf(0.0, price) * float(public_shares)
	return {
		"market_cap": market_cap,
		"estimated_company_value": value,
		"share_price": price,
		"shares_outstanding": Market.SHARES,
		"public_float_pct": public_pct,
		"public_shares": public_shares,
		"public_market_cap": public_market_cap,
		"earnings_per_share": eps,
		"price_to_earnings": price / eps if eps > 0.0 else INF,
		"dividend_yield": (dividends_paid_last_month * 12.0) / maxf(public_market_cap, 1.0) if listed() else 0.0,
		"debt": c.loan,
		"debt_to_equity": c.loan / maxf(market_cap, 1.0),
		"dividends_paid": dividends_paid,
		"dividends_received": dividends_received,
		"dividend_tax_withheld": dividend_tax_withheld,
		"dividend_payout_ratio": dividends_paid_last_month / maxf(c.last_income - c.last_expense, 1.0)
	}
func to_dict() -> Dictionary:
	return {"holdings": holdings, "public": public_pct, "ipo_day": ipo_day, "ipo_price": ipo_price,
		"price": price, "hist": hist, "value": value, "div": dividends_paid,
		"div_received": dividends_received, "div_tax": dividend_tax_withheld, "div_last": dividends_paid_last_month}

func load_dict(d: Dictionary) -> void:
	holdings = {}
	var h: Dictionary = d.get("holdings", {})
	for k in h:
		holdings[k] = {"n": int(h[k].n), "cost": float(h[k].cost)}
	public_pct = float(d.get("public", 0.0))
	ipo_day = int(d.get("ipo_day", -1))
	ipo_price = float(d.get("ipo_price", 0.0))
	price = float(d.get("price", 0.0))
	hist = d.get("hist", []).duplicate()
	value = float(d.get("value", 0.0))
	dividends_paid = float(d.get("div", 0.0))
	dividends_received = float(d.get("div_received", 0.0))
	dividend_tax_withheld = float(d.get("div_tax", 0.0))
	dividends_paid_last_month = float(d.get("div_last", 0.0))
