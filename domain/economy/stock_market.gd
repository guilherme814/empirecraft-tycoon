class_name StockMarket
extends RefCounted
## Mercado acionário interno. IPO e operações financeiras são limitados por caixa e reserva operacional.

const MAX_FLOAT := 0.49
const MAX_PAYOUT_RATIO := 0.60
const DEFAULT_SHARES := 1000000

static func _stock(st: CompanyState) -> Dictionary:
	EconomyLedger.ensure_state(st)
	var stock: Dictionary = st.economy.get("stock", {})
	if stock.is_empty():
		stock = {"listed": false, "shares_outstanding": 0, "shares_float": 0, "treasury_shares": 0,
			"price": 0.0, "last_price": 0.0, "monthly_dividend": 0, "last_dividend": 0}
		st.economy["stock"] = stock
	return stock

static func market_cap(st: CompanyState) -> float:
	var s := _stock(st)
	return float(s.shares_outstanding) * float(s.price)

static func free_float_cap(st: CompanyState) -> float:
	var s := _stock(st)
	return float(s.shares_float) * float(s.price)

static func valuation(st: CompanyState) -> int:
	var m := FinanceModel.metrics(st)
	return maxi(100000, maxi(0, st.money) + maxi(0, int(m.net_profit_mtd)) * 18)

static func open_ipo(st: CompanyState, float_pct: float = 0.20, total_shares: int = DEFAULT_SHARES) -> Dictionary:
	var s := _stock(st)
	if bool(s.get("listed", false)):
		return {"ok": false, "error": "A empresa já está listada."}
	if not is_finite(float_pct) or float_pct < 0.001 or float_pct > MAX_FLOAT:
		return {"ok": false, "error": "O free float deve ficar entre 0,1% e 49%."}
	if total_shares < 10000 or total_shares > 1000000000:
		return {"ok": false, "error": "Quantidade de ações inválida."}
	var floating := clampi(int(round(float(total_shares) * float_pct)), 1, int(floor(float(total_shares) * MAX_FLOAT)))
	var price := maxf(0.01, float(valuation(st)) / float(total_shares))
	var proceeds := int(floor(float(floating) * price))
	s["listed"] = true
	s["shares_outstanding"] = total_shares
	s["shares_float"] = floating
	s["treasury_shares"] = 0
	s["last_price"] = price
	s["price"] = price
	s["ipo_day"] = st.day_index + 1
	st.economy["stock"] = s
	st.stock_price = price
	st.stock_change_pct = 0.0
	EconomyLedger.post(st, "equity_issue", proceeds, "Oferta pública inicial")
	return {"ok": true, "price": price, "shares": floating, "proceeds": proceeds, "market_cap": market_cap(st)}

static func buyback(st: CompanyState, requested_shares: int) -> Dictionary:
	var s := _stock(st)
	if not bool(s.get("listed", false)) or requested_shares <= 0:
		return {"ok": false, "error": "Ações não listadas ou quantidade inválida."}
	var available := int(FinanceModel.metrics(st).cash_above_reserve)
	var price := maxf(0.01, float(s.price))
	var max_shares := int(floor(float(available) / price))
	var count := mini(requested_shares, mini(int(s.shares_float), max_shares))
	if count <= 0:
		return {"ok": false, "error": "Não há caixa excedente suficiente após a reserva operacional."}
	var cost := int(ceil(float(count) * price))
	s["shares_float"] = int(s.shares_float) - count
	s["shares_outstanding"] = maxi(0, int(s.shares_outstanding) - count)
	s["treasury_shares"] = int(s.treasury_shares) + count
	st.economy["stock"] = s
	EconomyLedger.post(st, "buyback", cost, "Recompra de ações para tesouraria")
	return {"ok": true, "shares": count, "cost": cost}

static func pay_dividend(st: CompanyState, requested_amount: int) -> Dictionary:
	var s := _stock(st)
	if not bool(s.get("listed", false)) or requested_amount <= 0:
		return {"ok": false, "error": "A empresa não está listada ou o valor é inválido."}
	var reserve_cash := int(FinanceModel.metrics(st).cash_above_reserve)
	var retained := maxi(0, int(st.economy.get("retained_earnings", 0)))
	var allowance := maxi(0, int(st.economy.get("dividend_allowance", 0)))
	var amount := mini(requested_amount, mini(reserve_cash, mini(retained, allowance)))
	if amount <= 0:
		return {"ok": false, "error": "Distribuição limitada pelo lucro retido, teto de payout ou reserva operacional."}
	EconomyLedger.post(st, "dividend", amount, "Distribuição de dividendos")
	st.economy["retained_earnings"] = retained - amount
	st.economy["dividend_allowance"] = allowance - amount
	s["last_dividend"] = amount
	s["monthly_dividend"] = amount
	st.economy["stock"] = s
	return {"ok": true, "amount": amount}

static func revalue_monthly(st: CompanyState, net_profit: int, market_share: float) -> void:
	var s := _stock(st)
	if not bool(s.get("listed", false)):
		return
	var old_price := maxf(0.01, float(s.price))
	var earnings_signal := clampf(float(net_profit) / maxf(10000.0, float(valuation(st)) / 18.0), -0.12, 0.12)
	var share_signal := clampf(market_share - 0.10, -0.05, 0.05) * 0.35
	var change := clampf(earnings_signal * 0.45 + share_signal, -0.08, 0.08)
	var new_price := maxf(0.01, old_price * (1.0 + change))
	s["last_price"] = old_price
	s["price"] = new_price
	st.economy["stock"] = s
	st.stock_price = new_price
	st.stock_change_pct = (new_price / old_price - 1.0) * 100.0

static func snapshot(st: CompanyState) -> Dictionary:
	var s := _stock(st)
	var cap := free_float_cap(st)
	var yield_rate := float(int(s.monthly_dividend) * 12) / cap if cap > 0.0 else 0.0
	var last_profit := maxi(0, int(st.economy.get("last_month_profit", 0)))
	var payout := float(int(s.last_dividend)) / float(last_profit) if last_profit > 0 else 0.0
	return {"listed": bool(s.listed), "price": float(s.price), "shares_outstanding": int(s.shares_outstanding),
		"shares_float": int(s.shares_float), "market_cap": market_cap(st), "free_float_cap": cap,
		"dividend_monthly": int(s.monthly_dividend), "dividend_yield_annualized": yield_rate,
		"payout_ratio": payout}
