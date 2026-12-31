class_name EconomyLedger
extends RefCounted
## Livro-caixa auditável. Movimentos de capital não se confundem com receita ou despesa operacional.

const SCHEMA := 1
const MAX_TRANSACTIONS := 180
const MAX_MONTHS := 36
const CASH_IN := ["sales_revenue", "other_income", "equity_issue", "research_refund"]
const CASH_OUT := ["cogs", "payroll", "overhead", "marketing", "research", "tax", "hiring_fee", "severance", "dividend", "buyback", "interest"]
const REVENUES := ["sales_revenue", "other_income"]
const PNL_EXPENSES := ["cogs", "payroll", "overhead", "marketing", "research", "tax", "hiring_fee", "severance", "interest"]

static func ensure_state(st) -> void:
	if typeof(st.economy) != TYPE_DICTIONARY:
		st.economy = {}
	if int(st.economy.get("schema", 0)) != SCHEMA:
		st.economy = {"schema": SCHEMA, "transactions": [], "months": [], "month": _empty_month(),
			"retained_earnings": 0, "dividend_allowance": 0, "last_month_profit": 0,
			"operating_cost_per_day": 220, "marketing_daily_budget": 0, "last_daily_net": 0, "stock": {}}
	if typeof(st.economy.get("transactions")) != TYPE_ARRAY:
		st.economy["transactions"] = []
	if typeof(st.economy.get("months")) != TYPE_ARRAY:
		st.economy["months"] = []
	if typeof(st.economy.get("month")) != TYPE_DICTIONARY:
		st.economy["month"] = _empty_month()
	if typeof(st.economy.get("stock")) != TYPE_DICTIONARY:
		st.economy["stock"] = {}

static func _empty_month() -> Dictionary:
	return {"revenue": 0, "expenses": 0, "cogs": 0, "payroll": 0, "overhead": 0,
		"marketing": 0, "research": 0, "tax": 0, "other_expenses": 0, "units_sold": 0}

## Registra e aplica o movimento de caixa uma única vez. IPO/dividendos/recompra não afetam lucro operacional.
static func post(st, kind: String, amount: int, description: String, apply_cash: bool = true) -> int:
	ensure_state(st)
	var value := maxi(0, amount)
	if value == 0:
		return 0
	var delta := value if kind in CASH_IN else (-value if kind in CASH_OUT else 0)
	if apply_cash:
		st.money += delta
	var month: Dictionary = st.economy["month"]
	if kind in REVENUES:
		month["revenue"] = int(month.get("revenue", 0)) + value
	elif kind in PNL_EXPENSES:
		month["expenses"] = int(month.get("expenses", 0)) + value
		var field := kind if month.has(kind) else "other_expenses"
		month[field] = int(month.get(field, 0)) + value
	elif kind == "research_refund":
		var reduction := mini(value, int(month.get("research", 0)))
		month["research"] = int(month.get("research", 0)) - reduction
		month["expenses"] = maxi(0, int(month.get("expenses", 0)) - reduction)
	var rows: Array = st.economy["transactions"]
	var date: Vector3i = st.date_today()
	rows.append({"day": st.day_index + 1, "year": date.x, "month": date.y, "kind": kind,
		"amount": value, "cash_delta": delta if apply_cash else 0, "description": description.substr(0, 120)})
	while rows.size() > MAX_TRANSACTIONS:
		rows.pop_front()
	st.economy["transactions"] = rows
	st.economy["month"] = month
	return delta if apply_cash else 0

static func record_units(st, units: int) -> void:
	ensure_state(st)
	var month: Dictionary = st.economy["month"]
	month["units_sold"] = int(month.get("units_sold", 0)) + maxi(0, units)
	st.economy["month"] = month

static func close_month(st, label: String, year: int, month_number: int, net_profit: int) -> Dictionary:
	ensure_state(st)
	var row: Dictionary = st.economy["month"].duplicate(true)
	row["label"] = label
	row["year"] = year
	row["month_number"] = month_number
	row["net_profit"] = net_profit
	row["closing_cash"] = st.money
	var history: Array = st.economy["months"]
	history.append(row)
	while history.size() > MAX_MONTHS:
		history.pop_front()
	st.economy["months"] = history
	st.economy["month"] = _empty_month()
	return row

static func latest_month(st) -> Dictionary:
	ensure_state(st)
	var rows: Array = st.economy["months"]
	return rows.back() if not rows.is_empty() else {}
