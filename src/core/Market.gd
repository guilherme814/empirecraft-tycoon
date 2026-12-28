class_name Market
extends RefCounted
## Mercado: expectativa de qualidade crescente, tamanho por categoria, tendências e concorrentes.


var rng: RandomNumberGenerator
var comp_products: Array = []   # {id, company, cat, quality, born}
var trends: Array = []          # {cat, mult, until}
var rivals: Array = []          # empresas concorrentes (ver seed_rivals)
var macro: float = 1.0          # humor geral da economia (1.0 = neutro)
var sentiment: float = 1.0      # confiança do consumidor
var inflation: float = 0.025    # inflação anual esperada
var supply_chain: float = 1.0   # saúde da cadeia de suprimentos (menor = escassez)
var fashion: Dictionary = {}    # cor da moda: {color, until}
var news: Array = []            # notícias dos rivais a publicar: {text, kind}
var headlines: Array = []       # jornal: {day, kind, title, body, impact, who, cat, tone}
var perception: Dictionary = {} # percepção pública de cada marca (0–100, neutra em 50)
var player_attr_by_cat: Dictionary = {} # atratividade agregada do jogador para calcular market share potencial
var player_units_sold_month: Dictionary = {}
var player_units_sold_last_month: Dictionary = {}
var media_flags: Dictionary = {}
var tax_revenue_total: float = 0.0 # arrecadação pública cumulativa, não é caixa da empresa
var tax_revenue_by_country: Dictionary = {}
var tax_revenue_by_type: Dictionary = {}
var tax_history: Array = []
var _next_id: int = 1
var _today: int = 0

func _init(p_rng: RandomNumberGenerator) -> void:
	rng = p_rng

## Concorrentes iniciais: o jogador nunca começa sozinho no mercado.
func seed_competitors(day: int) -> void:
	seed_rivals()
	for cat in GameData.categories():
		for i in 2:
			var c := launch_competitor(cat.id, day)
			c.quality = expectation(day) * rng.randf_range(0.9, 1.2)

func perception_of(brand: String) -> float:
	return float(perception.get(brand, 50.0))

## Fator pequeno na atratividade: percepção 80 = +15%, 20 = −15%.
func perception_factor(brand: String) -> float:
	return 1.0 + (perception_of(brand) - 50.0) / 200.0

## Publica uma notícia ligada a um fato. Se `who` for uma marca rival e `delta` != 0, a percepção dela muda
## e o efeito aparece na própria notícia. Também entra no registro do jogo.
func publish(kind: String, title: String, body: String = "", who: String = "", cat: String = "", delta: float = 0.0, tone: String = "info", impact: String = "") -> void:
	if who != "" and delta != 0.0:
		var before := perception_of(who)
		perception[who] = clampf(before + delta, 5.0, 95.0)
		impact = "Percepção de %s %s%.1f (agora %d)" % [who, "+" if delta > 0.0 else "−", absf(delta), int(round(perception_of(who)))]
	headlines.append({"day": _today, "kind": kind, "title": title, "body": body, "impact": impact, "who": who, "cat": cat, "tone": tone})
	while headlines.size() > Media.MAX_HEADLINES:
		headlines.pop_front()
	news.append({"text": title, "kind": tone})

## Qualidade que o mercado considera "normal" neste dia: sobe com o tempo.
func expectation(day: int) -> float:
	return minf(Rules.EXPECTATION_MAX, Rules.EXPECTATION_START + Rules.EXPECTATION_PER_DAY * float(day))

## Efeito da economia na demanda: confiança do consumidor e ciclo macro (neutro = 1.0).
func economy_factor() -> float:
	var s := clampf(1.0 + (sentiment - 1.0) * 0.6, 0.7, 1.3)
	var m := clampf(1.0 + (macro - 1.0) * 0.8, 0.7, 1.3)
	return s * m

## Pressão de custos: escassez de componentes encarece a produção (1.0 = neutro).
func cost_pressure() -> float:
	return clampf(1.0 + (1.0 - supply_chain) * 0.5, 0.9, 1.3)

func apply_macro_shift(delta_macro: float, delta_sentiment: float = 0.0, delta_supply: float = 0.0, delta_inflation: float = 0.0) -> void:
	macro = clampf(macro + delta_macro, 0.55, 1.6)
	sentiment = clampf(sentiment + delta_sentiment, 0.6, 1.5)
	supply_chain = clampf(supply_chain + delta_supply, 0.65, 1.5)
	inflation = clampf(inflation + delta_inflation + maxf(0.0, delta_macro) * 0.04, 0.01, 0.15)

func trend_mult(cat_id: String, day: int) -> float:
	var m := 1.0
	for t in trends:
		if day < int(t.until) and (t.cat == "all" or t.cat == cat_id):
			m *= float(t.mult)
	return m

func market_size(cat_id: String, day: int) -> float:
	var cat: Dictionary = GameData.category(cat_id)
	if cat.is_empty():
		return 0.0
	var growth := 1.0 + Rules.MARKET_GROWTH_PER_DAY * float(day)
	var month := floori(float(day % Rules.DAYS_IN_YEAR) / float(Rules.DAYS_IN_MONTH))
	var season := 1.28 if month == 10 else 1.0    # "Black Friday"
	return float(cat.base_demand) * growth * season * trend_mult(cat_id, day) * economy_factor()

static func decay(age: int, lifetime: float) -> float:
	return maxf(0.08, exp(-float(age) / lifetime))

func competitor_attractiveness(cat_id: String, day: int) -> float:
	var cat: Dictionary = GameData.category(cat_id)
	var exp_q := expectation(day)
	var total := 0.0
	for c in comp_products:
		if c.cat != cat_id:
			continue
		var qf := pow(clampf(float(c.quality) / exp_q, 0.0, 3.0), 3.0)
		total += qf * decay(day - int(c.born), float(cat.lifetime))
	return total

func best_quality(cat_id: String) -> float:
	var best := 0.0
	for c in comp_products:
		if c.cat == cat_id:
			best = maxf(best, float(c.quality))
	return best

func competitor_count(cat_id: String) -> int:
	var n := 0
	for c in comp_products:
		if c.cat == cat_id:
			n += 1
	return n

func add_trend(cat_id: String, mult: float, days: int, day: int) -> void:
	trends.append({"cat": cat_id, "mult": mult, "until": day + days})

func launch_competitor(cat_id: String, day: int) -> Dictionary:
	if rivals.is_empty():
		seed_rivals()
	var ri := _pick_rival(cat_id)
	if ri < 0:
		return {}
	return launch_rival_product(ri, cat_id, day)

## Lança diretamente pela empresa indicada. Reações competitivas usam esta entrada para
## nunca atribuir um produto à marca errada nem atualizar o histórico de outro concorrente.
func launch_rival_product(ri: int, cat_id: String, day: int,
		quality_floor: float = -1.0, price_ceiling: float = -1.0) -> Dictionary:
	if ri < 0 or ri >= rivals.size():
		return {}
	var cat: Dictionary = GameData.category(cat_id)
	if cat.is_empty():
		return {}
	var r: Dictionary = rivals[ri]
	_ensure_rival(r)
	if bool(r.get("owned", false)):
		return {}
	var q := expectation(day) * rng.randf_range(0.8, 1.3) * float(r.tech) * float(r.get("q_mult", 1.0)) * (1.0 + RivalAI.partner_bonus(r))
	if quality_floor > 0.0:
		q = maxf(q, quality_floor)
	var price := float(cat.fair_price) * (0.5 + q / 100.0) * rng.randf_range(0.9, 1.1) * float(r.get("price_mult", 1.0))
	if price_ceiling > 0.0:
		price = minf(price, price_ceiling)
	var product := {"id": _next_id, "company": r.name, "rival": ri, "cat": cat_id, "quality": q, "price": price, "born": day}
	_next_id += 1
	r.products_made = int(r.products_made) + 1
	product["pname"] = "%s %s%d" % [r.name, str(RivalAI.PREFIX.get(cat_id, "X")), 100 + int(r.products_made)]
	comp_products.append(product)
	_record_launch(ri, product)
	return product

## Guarda o lançamento no histórico do rival e atualiza o produto-estrela (melhor qualidade).
func _record_launch(ri: int, c: Dictionary) -> void:
	var r: Dictionary = rivals[ri]
	_ensure_rival(r)
	var rec := {"day": int(c.born), "cat": str(c.cat), "quality": float(c.quality), "price": float(c.price)}
	var h: Array = r.launches
	h.append(rec)
	if h.size() > 8:
		h.pop_front()
	if r.star.is_empty() or float(c.quality) >= float(r.star.quality) or int(c.born) - int(r.star.day) > 720:
		r.star = rec.duplicate()

# ───────── empresas rivais e bolsa ─────────

const SHARES := 1000000.0
const HIST_LEN := 120

func seed_rivals() -> void:
	rivals.clear()
	for d in GameData.rivals():
		rivals.append(_make_rival(d))

func _make_rival(d: Dictionary) -> Dictionary:
	var value: float = float(d.get("value", rng.randf_range(4.0e6, 11.0e6))) * rng.randf_range(0.9, 1.1)
	return {"name": d.name, "kind": str(d.get("kind", "popular")), "aggr": float(d.aggr), "focus": d.focus, "strategy": d.get("strategy", ""),
		"primary_focus": str(d.get("primary_focus", "")), "goal": str(d.get("goal", "profitability")),
		"target_share": float(d.get("target_share", 0.20)), "risk_tolerance": float(d.get("risk_tolerance", 0.55)),
		"reserve_months": float(d.get("reserve_months", 3.0)), "rd_ratio": float(d.get("rd_ratio", 0.12)),
		"marketing_ratio": float(d.get("marketing_ratio", 0.04)), "country": str(d.get("country", "us")),
		"price_mult": float(d.get("price_mult", 1.0)), "q_mult": float(d.get("q_mult", 1.0)), "desc": d.get("desc", ""),
		"tech": float(d.get("tech", 1.0)), "cash": value * 0.25,
		"value": value, "rev_year": value / 6.0, "rev_month": 0.0, "shock": 0.0,
		"price": value / SHARES, "hist": [value / SHARES],
		"launches": [], "star": {}, "rivalry": 0.0, "war_until": 0,
		"cogs_month": 0.0, "payroll_month": 0.0, "overhead_month": 0.0,
		"rd_month": 0.0, "marketing_month": 0.0, "contract_month": 0.0,
		"interest_month": 0.0, "debt": 0.0, "credit_limit": 0.0, "payroll_arrears": 0.0,
		"vat_due_month": 0.0, "vat_input_credit_month": 0.0, "vat_credit_carryforward": 0.0,
		"tax_loss_carryforward": 0.0, "tax_last": {},
		"profit_last": 0.0, "market_share": 0.0, "share_by_cat": {},
		"shares_outstanding": 1000000.0, "public_pct": 0.30,
		"shares_held_by_player": 0, "dividend_per_share": 0.0, "distress_months": 0,
		"units_sold_month": {}, "units_lost_month": {}, "units_sold_last_month": {}, "units_lost_last_month": {},
		"contract_income_month": 0.0, "contract_income_last": 0.0}

## Garante os campos novos em rivais de saves antigos.
func _ensure_rival(r: Dictionary) -> void:
	if not r.has("launches"):
		r["launches"] = []
	if not r.has("star"):
		r["star"] = {}
	if not r.has("rivalry"):
		r["rivalry"] = 0.0
	if not r.has("war_until"):
		r["war_until"] = 0
	if not r.has("kind"):
		var kd := "popular"
		for d in GameData.rivals():
			if str(d.name) == str(r.name):
				kd = str(d.get("kind", "popular"))
		r["kind"] = kd
	if not r.has("staff"):
		r["staff"] = 3 + int(float(r.value) / 5.0e6)
		r["pipeline"] = {}
		r["since_launch"] = rng.randi_range(0, int(RivalAI.kind_of(r).get("cadence", 8)))
		r["os_ver"] = 1 if str(r.kind) in ["software", "integrated"] else 0
		r["os_months"] = rng.randi_range(0, 8)
		r["os_provider"] = ""
		r["os_bonus"] = 0.0
		r["licensees"] = []
		r["chip_supplier"] = ""
		r["products_made"] = 0
		r["rd_total"] = 0.0
		r["plan"] = ""
		r["log"] = []
	var defaults := {
		"primary_focus": "", "goal": "profitability", "target_share": 0.20,
		"risk_tolerance": 0.55, "reserve_months": 3.0, "rd_ratio": 0.12,
		"marketing_ratio": 0.04, "country": "us", "cogs_month": 0.0,
		"payroll_month": 0.0, "overhead_month": 0.0, "rd_month": 0.0,
		"marketing_month": 0.0, "contract_month": 0.0, "interest_month": 0.0,
		"debt": 0.0, "credit_limit": 0.0, "payroll_arrears": 0.0, "vat_due_month": 0.0,
		"vat_input_credit_month": 0.0, "vat_credit_carryforward": 0.0, "tax_loss_carryforward": 0.0, "tax_last": {}, "profit_last": 0.0,
		"market_share": 0.0, "share_by_cat": {}, "shares_outstanding": 1000000.0,
		"public_pct": 0.30, "shares_held_by_player": 0, "dividend_per_share": 0.0,
		"distress_months": 0, "units_sold_month": {}, "units_lost_month": {},
		"units_sold_last_month": {}, "units_lost_last_month": {},
		"contract_income_month": 0.0, "contract_income_last": 0.0
	}
	for key in defaults:
		if not r.has(key):
			r[key] = defaults[key]

## Rivais novos do catálogo entram em saves antigos (sempre no fim: os índices não mudam).
func sync_rivals() -> void:
	for d in GameData.rivals():
		if rival_index(str(d.name)) < 0:
			rivals.append(_make_rival(d))
	for r in rivals:
		_ensure_rival(r)

## Aceita foco antigo (texto) e novo (lista de categorias).
static func focus_has(r: Dictionary, cat_id: String) -> bool:
	var f: Variant = r.get("focus", "")
	if f is Array:
		return (f as Array).has(cat_id)
	return str(f) == cat_id

func _pick_rival(cat_id: String) -> int:
	if rivals.is_empty():
		seed_rivals()
	var best := -1
	var best_w := -1.0
	for i in rivals.size():
		if bool(rivals[i].get("owned", false)):
			continue
		var w: float = rng.randf() * float(rivals[i].aggr) * (2.0 if focus_has(rivals[i], cat_id) else 0.35)
		if w > best_w:
			best_w = w
			best = i
	return best

func rival_index(name: String) -> int:
	for i in rivals.size():
		if rivals[i].name == name:
			return i
	return -1

## Atratividade de cada produto rival (mesma fórmula, preço incluído).
func comp_attr(c: Dictionary, day: int) -> float:
	var cat: Dictionary = GameData.category(c.cat)
	var qf := pow(clampf(float(c.quality) / expectation(day), 0.0, 3.0), 3.0)
	var fair := float(cat.fair_price) * (0.5 + float(c.quality) / 100.0)
	var pf := clampf(pow(fair / maxf(float(c.get("price", fair)), 1.0), 2.2), 0.0, 4.0)
	return qf * pf * decay(day - int(c.born), float(cat.lifetime)) * perception_factor(str(c.get("company", "")))

func add_rival_revenue(ri: int, gross_revenue: float) -> void:
	if ri < 0 or ri >= rivals.size() or gross_revenue <= 0.0:
		return
	var r: Dictionary = rivals[ri]
	var split := Taxation.split_gross_sale(gross_revenue, str(r.get("country", "us")))
	var net_revenue := float(split.net_revenue)
	r.rev_month = float(r.rev_month) + net_revenue
	r.vat_due_month = float(r.get("vat_due_month", 0.0)) + float(split.consumption_tax)
	var cogs := net_revenue * RivalAI.cogs_rate(r)
	r.cogs_month = float(r.get("cogs_month", 0.0)) + cogs
	r.vat_input_credit_month = float(r.get("vat_input_credit_month", 0.0)) + Taxation.input_tax_credit(cogs, str(r.get("country", "us")))

## Capacidade diária por produto; marcas com linhas amplas dividem equipe e estrutura entre elas.
## O limite impede que atratividade teórica seja convertida em vendas ilimitadas.
func rival_product_daily_capacity(ri: int, cat_id: String) -> float:
	if ri < 0 or ri >= rivals.size():
		return 0.0
	var r: Dictionary = rivals[ri]
	_ensure_rival(r)
	var cat := GameData.category(cat_id)
	if cat.is_empty():
		return 0.0
	var product_lines := 0
	for product in comp_products:
		if int(product.get("rival", -1)) == ri and str(product.get("cat", "")) == cat_id:
			product_lines += 1
	var active_categories := {}
	for product in comp_products:
		if int(product.get("rival", -1)) == ri:
			active_categories[str(product.get("cat", ""))] = true
	var line_count := maxi(1, active_categories.size())
	var kind_factor := 1.0
	match str(r.get("kind", "popular")):
		"integrated": kind_factor = 1.25
		"hardware": kind_factor = 1.15
		"premium": kind_factor = 1.05
		"software": kind_factor = 0.85
		_: kind_factor = 0.95
	var scale := sqrt(maxf(0.0, float(r.get("value", 0.0))) / 1000000.0)
	var complexity := sqrt(maxf(0.5, float(cat.get("complexity", 1.0))))
	var company_capacity := (float(r.get("staff", 3)) + scale * 2.5) * kind_factor
	return maxf(1.0, company_capacity / float(line_count) / float(maxi(1, product_lines)) / complexity)

## Registra unidades entregues e procura perdida por capacidade insuficiente.
func fulfill_rival_demand(ri: int, cat_id: String, requested_units: float, unit_price: float) -> Dictionary:
	if ri < 0 or ri >= rivals.size() or requested_units <= 0.0 or unit_price <= 0.0:
		return {"requested": maxf(0.0, requested_units), "sold": 0.0, "lost": maxf(0.0, requested_units), "capacity": 0.0}
	var r: Dictionary = rivals[ri]
	var capacity := rival_product_daily_capacity(ri, cat_id)
	var sold := minf(maxf(0.0, requested_units), capacity)
	var lost := maxf(0.0, requested_units - sold)
	if sold > 0.0:
		add_rival_revenue(ri, sold * unit_price)
	var sold_map: Dictionary = r.get("units_sold_month", {})
	var lost_map: Dictionary = r.get("units_lost_month", {})
	sold_map[cat_id] = float(sold_map.get(cat_id, 0.0)) + sold
	lost_map[cat_id] = float(lost_map.get(cat_id, 0.0)) + lost
	r["units_sold_month"] = sold_map
	r["units_lost_month"] = lost_map
	return {"requested": requested_units, "sold": sold, "lost": lost, "capacity": capacity}

func record_player_sale(cat_id: String, units: float) -> void:
	if units <= 0.0:
		return
	player_units_sold_month[cat_id] = float(player_units_sold_month.get(cat_id, 0.0)) + units

## Participação baseada em unidades efetivamente entregues no último mês, não só em atratividade.
func rival_sales_share(company_name: String, cat_id: String) -> float:
	var total := float(player_units_sold_last_month.get(cat_id, 0.0))
	var own := 0.0
	for r in rivals:
		var units: Dictionary = r.get("units_sold_last_month", {})
		var value := float(units.get(cat_id, 0.0))
		total += value
		if str(r.get("name", "")) == company_name:
			own = value
	return own / total if total > 0.0 else 0.0

## Fim de mês: lucro, caixa, tecnologia e valor de cada rival.
func month_end() -> void:
	# Congela unidades efetivamente entregues para a IA decidir com base no último mês fechado.
	player_units_sold_last_month = player_units_sold_month.duplicate(true)
	player_units_sold_month.clear()
	for rival in rivals:
		rival["units_sold_last_month"] = (rival.get("units_sold_month", {}) as Dictionary).duplicate(true)
		rival["units_lost_last_month"] = (rival.get("units_lost_month", {}) as Dictionary).duplicate(true)
		rival["units_sold_month"] = {}
		rival["units_lost_month"] = {}
	var total_units_by_category: Dictionary = player_units_sold_last_month.duplicate(true)
	for rival in rivals:
		var sold: Dictionary = rival.get("units_sold_last_month", {})
		for cat_id in sold:
			total_units_by_category[cat_id] = float(total_units_by_category.get(cat_id, 0.0)) + float(sold[cat_id])
	macro = clampf(macro + (1.0 - macro) * 0.12 + rng.randf_range(-0.09, 0.09), 0.65, 1.45)
	sentiment = clampf(sentiment + (1.0 - sentiment) * 0.10 + rng.randf_range(-0.07, 0.07), 0.7, 1.4)
	inflation = clampf(inflation + (0.025 - inflation) * 0.08 + (macro - 1.0) * 0.01 + rng.randf_range(-0.004, 0.006), 0.01, 0.12)
	supply_chain = clampf(supply_chain + (1.0 - supply_chain) * 0.15 + rng.randf_range(-0.05, 0.05), 0.7, 1.35)
	for r in rivals:
		_ensure_rival(r) # migra campos de saves antigos antes de fechar a contabilidade
		var sales_revenue := float(r.get("rev_month", 0.0))
		var contract_income := maxf(0.0, float(r.get("contract_income_month", 0.0)))
		var rev := sales_revenue + contract_income
		var vat_due := maxf(0.0, float(r.get("vat_due_month", 0.0)))
		var vat_input_credit := maxf(0.0, float(r.get("vat_input_credit_month", 0.0)))
		var available_vat_credit := vat_input_credit + maxf(0.0, float(r.get("vat_credit_carryforward", 0.0)))
		var vat_credit_used := minf(vat_due, available_vat_credit)
		var vat_payable := maxf(0.0, vat_due - vat_credit_used)
		var vat_credit_carryforward := maxf(0.0, available_vat_credit - vat_credit_used)
		var cogs := maxf(0.0, float(r.get("cogs_month", 0.0)))
		var payroll := maxf(0.0, float(r.get("payroll_month", 0.0)))
		var overhead := maxf(0.0, float(r.get("overhead_month", 0.0)))
		var interest := maxf(0.0, float(r.get("interest_month", 0.0)))
		var rd := maxf(0.0, float(r.get("rd_month", 0.0)))
		var marketing := maxf(0.0, float(r.get("marketing_month", 0.0)))
		var contracts := maxf(0.0, float(r.get("contract_month", 0.0)))
		var payroll_tax := Taxation.employer_payroll_tax(payroll, str(r.get("country", "us")))
		var profit_before_tax := rev - cogs - payroll - overhead - rd - marketing - contracts - payroll_tax - interest
		var assessment := Taxation.corporate_assessment(
			profit_before_tax, float(r.get("tax_loss_carryforward", 0.0)), str(r.get("country", "us")))
		var corporate_tax := float(assessment.tax)
		var profit := profit_before_tax - corporate_tax
		# Recebe o preço bruto, paga COGS, encargos patronais, imposto corporativo e repassa VAT.
		r.cash = float(r.cash) + sales_revenue + vat_due - cogs - overhead - payroll_tax - corporate_tax - vat_payable
		r["rev_last"] = rev
		r["sales_revenue_last"] = sales_revenue
		r["profit_last"] = profit
		r["tax_loss_carryforward"] = float(assessment.loss_carryforward)
		r["tax_last"] = {"vat_collected": vat_due, "vat_input_credit": vat_credit_used,
			"vat": vat_payable, "payroll": payroll_tax, "corporate": corporate_tax,
			"total": vat_payable + payroll_tax + corporate_tax}
		record_tax_revenue(str(r.get("country", "us")), "consumption", vat_payable)
		record_tax_revenue(str(r.get("country", "us")), "employer_payroll", payroll_tax)
		record_tax_revenue(str(r.get("country", "us")), "corporate", corporate_tax)
		r["vat_credit_carryforward"] = vat_credit_carryforward
		r.rev_year = lerpf(float(r.rev_year), rev * 12.0, 0.25)
		var shares_by_cat: Dictionary = {}
		var weighted_share := 0.0
		var total_served := 0.0
		var sold_last: Dictionary = r.get("units_sold_last_month", {})
		for cat_data in GameData.categories():
			var cat_id := str(cat_data.id)
			var served := float(total_units_by_category.get(cat_id, 0.0))
			var share := float(sold_last.get(cat_id, 0.0)) / served if served > 0.0 else 0.0
			shares_by_cat[cat_id] = share
			weighted_share += share * served
			total_served += served
		r["share_by_cat"] = shares_by_cat
		r["market_share"] = weighted_share / total_served if total_served > 0.0 else 0.0
		r["contract_income_last"] = contract_income
		if profit < 0.0 or float(r.cash) < payroll * 1.0:
			r["distress_months"] = int(r.get("distress_months", 0)) + 1
		else:
			r["distress_months"] = maxi(0, int(r.get("distress_months", 0)) - 1)
		var enterprise_value := maxf(100000.0, maxf(0.0, float(r.cash)) + 8.0 * maxf(0.0, profit * 12.0)
			+ 1.5 * maxf(0.0, float(r.rev_year)) + 1200.0 * perception_of(str(r.name)))
		var target := maxf(50000.0, enterprise_value - maxf(0.0, float(r.get("debt", 0.0))))
		r.value = lerpf(maxf(100000.0, float(r.value)), target, 0.20)
		r.tech = maxf(0.25, float(r.tech) + 0.003 * float(r.aggr) + (0.002 if profit > 0.0 else 0.0))
		var payout_ratio := RivalAI.dividend_payout(r)
		var reserve := RivalAI.operating_reserve(r)
		if float(r.get("debt", 0.0)) > 0.0 or float(r.get("payroll_arrears", 0.0)) > 0.0:
			payout_ratio = 0.0
		var dividend_total := minf(maxf(0.0, profit) * payout_ratio, maxf(0.0, float(r.cash) - reserve) * 0.20)
		var outstanding := maxf(1.0, float(r.get("shares_outstanding", SHARES)))
		r["dividend_per_share"] = dividend_total / outstanding
		r.cash = float(r.cash) - dividend_total
		r["vat_due_month"] = 0.0
		r["vat_input_credit_month"] = 0.0
		r["rev_month"] = 0.0
		r["cogs_month"] = 0.0
		r["payroll_month"] = 0.0
		r["overhead_month"] = 0.0
		r["rd_month"] = 0.0
		r["marketing_month"] = 0.0
		r["contract_month"] = 0.0
		r["contract_income_month"] = 0.0
		r["interest_month"] = 0.0
		_ensure_rival(r)
		r.rivalry = float(r.rivalry) * 0.9
		if rng.randf() < 0.08:
			r.shock = rng.randf_range(-0.2, 0.18)
	RivalAI.monthly(self, _today)
	Media.monthly(self, _today)
	for k in perception.keys():
		perception[k] = 50.0 + (float(perception[k]) - 50.0) * 0.94
	for i in rivals.size():
		if rng.randf() < 0.05 and not bool(rivals[i].get("owned", false)):
			_rival_event(i, _today)

## Reação dos rivais a um lançamento do jogador. Cada um age conforme a estratégia:
## premium contra-ataca com um produto melhor, value baixa preços, volume lança rápido,
## innovator acelera P&D. Devolve as notícias geradas.
func react_to_launch(cat_id: String, quality: float, price: float, day: int) -> Array:
	var out: Array = []
	var best := maxf(best_quality(cat_id), 1.0)
	var threat := clampf(quality / best, 0.0, 2.0)
	if threat < 0.85:
		return out
	var cat_name := str(GameData.category(cat_id).get("name", cat_id))
	for i in rivals.size():
		var r: Dictionary = rivals[i]
		_ensure_rival(r)
		if not focus_has(r, cat_id) or bool(r.get("owned", false)):
			continue
		r.rivalry = minf(100.0, float(r.rivalry) + 12.0 * threat)
		var chance := clampf(0.22 * float(r.aggr) * threat + float(r.rivalry) / 400.0, 0.0, 0.85)
		if rng.randf() > chance:
			continue
		match str(r.strategy):
			"value":
				var cut := rng.randf_range(0.08, 0.15)
				_cut_prices(i, cat_id, 1.0 - cut)
				r.war_until = day + 60
				out.append({"text": "%s baixou os preços de %s em %d%% para segurar o mercado" % [r.name, cat_name, int(cut * 100.0)], "kind": "bad"})
			"innovator":
				r.tech = float(r.tech) + 0.03
				out.append({"text": "%s acelerou a pesquisa e desenvolvimento após o seu lançamento" % r.name, "kind": "bad"})
			"volume":
				var volume_product := launch_rival_product(i, cat_id, day, -1.0, price * 0.95)
				if not volume_product.is_empty():
					out.append({"text": "%s respondeu rápido com um novo aparelho de %s mais barato" % [r.name, cat_name], "kind": "bad"})
			_:
				var premium_product := launch_rival_product(i, cat_id, day, quality * 1.04)
				if not premium_product.is_empty():
					out.append({"text": "%s contra-atacou com um novo %s de qualidade superior" % [r.name, cat_name], "kind": "bad"})
	return out

func _cut_prices(ri: int, cat_id: String, mult: float) -> void:
	var cat: Dictionary = GameData.category(cat_id)
	for c in comp_products:
		if int(c.rival) == ri and c.cat == cat_id:
			c.price = maxf(float(c.price) * mult, float(cat.fair_price) * 0.3)

## Evento aleatório de um rival no fim do mês (avanço tecnológico, recall ou campanha).
func _rival_event(i: int, day: int) -> void:
	var r: Dictionary = rivals[i]
	var roll := rng.randf()
	if roll < 0.4:
		r.tech = float(r.tech) + 0.05
		publish("tecnologia", "%s anuncia avanço tecnológico" % r.name, "A empresa promete aparelhos melhores e mais eficientes nos próximos lançamentos.", str(r.name), "", 3.0, "info")
	elif roll < 0.7:
		r.shock = -rng.randf_range(0.12, 0.22)
		for c in comp_products:
			if int(c.rival) == i and day - int(c.born) < 200:
				c.quality = float(c.quality) * 0.92
		publish("crise", "%s faz recall e perde a confiança de clientes" % r.name, "Defeito de fabricação obriga a empresa a recolher lotes recentes.", str(r.name), "", -8.0, "good")
	else:
		r.shock = rng.randf_range(0.08, 0.16)
		r.rev_month = float(r.rev_month) * 1.1
		publish("negocio", "%s faz grande campanha e as ações sobem" % r.name, "Investimento pesado em publicidade eleva o interesse pela marca.", str(r.name), "", 4.0, "info")

## Participação de mercado simulada na categoria: [{name, share, mine}] em ordem decrescente.
func rival_shares(cat_id: String, day: int, my_attr: float = 0.0) -> Array:
	var per := {}
	var total := maxf(my_attr, 0.0)
	for c in comp_products:
		if c.cat != cat_id:
			continue
		var a := comp_attr(c, day)
		per[str(c.company)] = float(per.get(str(c.company), 0.0)) + a
		total += a
	var res: Array = []
	for k in per:
		res.append({"name": k, "share": float(per[k]) / maxf(total, 0.0001), "mine": false})
	if my_attr > 0.0:
		res.append({"name": "Você", "share": my_attr / maxf(total, 0.0001), "mine": true})
	res.sort_custom(func(a, b): return float(a.share) > float(b.share))
	return res


## Registra remessa fiscal de uma empresa na arrecadação pública simulada.
func record_tax_revenue(country_id: String, tax_type: String, amount: float) -> void:
	var paid := maxf(0.0, amount)
	if paid <= 0.0:
		return
	var country := country_id if country_id != "" else "br"
	tax_revenue_total += paid
	var country_totals: Dictionary = tax_revenue_by_country.get(country, {
		"total": 0.0, "consumption": 0.0, "employer_payroll": 0.0, "corporate": 0.0
	})
	country_totals["total"] = float(country_totals.get("total", 0.0)) + paid
	country_totals[tax_type] = float(country_totals.get(tax_type, 0.0)) + paid
	tax_revenue_by_country[country] = country_totals
	tax_revenue_by_type[tax_type] = float(tax_revenue_by_type.get(tax_type, 0.0)) + paid
	tax_history.append({"day": _today, "country": country, "type": tax_type, "amount": paid})
	while tax_history.size() > 240:
		tax_history.pop_front()

## Métrica do governo: arrecadação cumulativa total ou por país.
func tax_revenue_summary(country_id: String = "") -> Dictionary:
	if country_id == "":
		return {"total": tax_revenue_total, "by_country": tax_revenue_by_country.duplicate(true),
			"by_type": tax_revenue_by_type.duplicate(true), "history": tax_history.duplicate(true)}
	var country_data: Dictionary = tax_revenue_by_country.get(country_id, {
		"total": 0.0, "consumption": 0.0, "employer_payroll": 0.0, "corporate": 0.0
	})
	return country_data.duplicate(true)

## Ranking por unidades realmente entregues no último mês.
func realized_rival_shares(cat_id: String) -> Array:
	var total := float(player_units_sold_last_month.get(cat_id, 0.0))
	for rival in rivals:
		var units: Dictionary = rival.get("units_sold_last_month", {})
		total += maxf(0.0, float(units.get(cat_id, 0.0)))
	if total <= 0.0:
		return []
	var result: Array = []
	for rival in rivals:
		var units: Dictionary = rival.get("units_sold_last_month", {})
		var sold := maxf(0.0, float(units.get(cat_id, 0.0)))
		result.append({"name": str(rival.name), "share": sold / total, "units": sold,
			"mine": false, "realized": true, "goal": str(rival.get("goal", "profitability")),
			"primary_focus": str(rival.get("primary_focus", ""))})
	var player_units := maxf(0.0, float(player_units_sold_last_month.get(cat_id, 0.0)))
	if player_units > 0.0:
		result.append({"name": "Você", "share": player_units / total, "units": player_units,
			"mine": true, "realized": true, "goal": "player", "primary_focus": ""})
	result.sort_custom(func(a, b): return float(a.share) > float(b.share))
	return result

## Participação efetiva de mercado do rival, incluindo a opção externa e o produto do jogador.
func rival_market_share(company_name: String, cat_id: String, day: int) -> float:
	var own_attractiveness := 0.0
	for product in comp_products:
		if str(product.company) == company_name and str(product.cat) == cat_id:
			own_attractiveness += comp_attr(product, day)
	var total := Rules.OUTSIDE_OPTION + maxf(0.0, float(player_attr_by_cat.get(cat_id, 0.0)))
	for product in comp_products:
		if str(product.cat) == cat_id:
			total += comp_attr(product, day)
	return own_attractiveness / total if total > 0.0 else 0.0

## Ranking de participação real por categoria.
func market_leaders(cat_id: String, day: int) -> Array:
	var result: Array = []
	for rival in rivals:
		result.append({"name": str(rival.name), "share": rival_sales_share(str(rival.name), cat_id),
			"potential_share": rival_market_share(str(rival.name), cat_id, day),
			"goal": str(rival.get("goal", "profitability")), "primary_focus": str(rival.get("primary_focus", ""))})
	result.sort_custom(func(a, b): return float(a.share) > float(b.share))
	return result

## Preço das ações: tende ao valor da empresa, com ruído, humor geral e choques.
func price_tick() -> void:
	for r in rivals:
		var shares_outstanding := maxf(1.0, float(r.get("shares_outstanding", SHARES)))
		var target := float(r.value) / shares_outstanding * macro * (1.0 + float(r.shock))
		var p := float(r.price)
		p += (target - p) * 0.06 + p * rng.randf_range(-0.018, 0.018)
		r.price = maxf(0.05, p)
		r.shock = float(r.shock) * 0.97
		var h: Array = r.hist
		h.append(r.price)
		if h.size() > HIST_LEN:
			h.pop_front()

func tick(day: int) -> void:
	_today = day
	price_tick()
	if fashion.is_empty() or day >= int(fashion.until):
		var cols: Array = GameData.designs().colors
		fashion = {"color": str(cols[rng.randi() % cols.size()].id), "until": day + 120}
	if day % Rules.DAYS_IN_MONTH == 0:
		month_end()
	for t in trends.duplicate():
		if day >= int(t.until):
			trends.erase(t)
	for cat in GameData.categories():
		if rng.randf() < 1.0 / 420.0:
			launch_competitor(cat.id, day)
	for c in comp_products.duplicate():
		var cat: Dictionary = GameData.category(c.cat)
		if day - int(c.born) > int(float(cat.lifetime) * 2.5):
			comp_products.erase(c)

func to_dict() -> Dictionary:
	return {"comp": comp_products, "trends": trends, "next": _next_id, "rivals": rivals, "macro": macro, "fashion": fashion,
		"sentiment": sentiment, "inflation": inflation, "supply_chain": supply_chain,
		"headlines": headlines, "perception": perception, "media_flags": media_flags,
		"player_attr_by_cat": player_attr_by_cat, "player_units_sold_month": player_units_sold_month,
		"player_units_sold_last_month": player_units_sold_last_month,
		"tax_revenue_total": tax_revenue_total, "tax_revenue_by_country": tax_revenue_by_country,
		"tax_revenue_by_type": tax_revenue_by_type, "tax_history": tax_history}

func load_dict(d: Dictionary) -> void:
	comp_products = d.get("comp", []).duplicate(true)
	trends = d.get("trends", []).duplicate(true)
	_next_id = int(d.get("next", 1))
	macro = float(d.get("macro", 1.0))
	sentiment = float(d.get("sentiment", 1.0))
	inflation = float(d.get("inflation", 0.025))
	supply_chain = float(d.get("supply_chain", 1.0))
	fashion = d.get("fashion", {}).duplicate()
	headlines = d.get("headlines", []).duplicate(true)
	perception = d.get("perception", {}).duplicate()
	media_flags = d.get("media_flags", {}).duplicate()
	player_attr_by_cat = d.get("player_attr_by_cat", {}).duplicate()
	player_units_sold_month = d.get("player_units_sold_month", {}).duplicate()
	player_units_sold_last_month = d.get("player_units_sold_last_month", {}).duplicate()
	tax_revenue_total = maxf(0.0, float(d.get("tax_revenue_total", 0.0)))
	tax_revenue_by_country = d.get("tax_revenue_by_country", {}).duplicate(true)
	tax_revenue_by_type = d.get("tax_revenue_by_type", {}).duplicate()
	tax_history = d.get("tax_history", []).duplicate(true)
	rivals = d.get("rivals", []).duplicate(true)
	if rivals.is_empty():
		seed_rivals()
	sync_rivals()
	for c in comp_products:
		if not c.has("rival"):
			c["rival"] = maxi(0, rival_index(str(c.get("company", ""))))
		if not c.has("price"):
			c["price"] = float(GameData.category(c.cat).fair_price) * (0.5 + float(c.quality) / 100.0)
