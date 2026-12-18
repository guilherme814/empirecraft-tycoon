class_name Economy
extends RefCounted
## Central econômica: demonstrativo (DRE), fluxo de caixa, desempenho por produto e equilíbrio
## do mercado. Só lê o estado da empresa; a UI apenas exibe estes números.

const OPEX_OTHER := ["dev", "research", "hiring", "training", "commission", "fees", "tests", "recall", "events", "integration", "other"]

static func _g(led: Dictionary, k: String) -> float:
	return float(led.get(k, 0.0))

## DRE a partir de um ledger mensal (receitas +, despesas −) e dos movimentos fora do resultado.
static func dre(led: Dictionary, cash_items: Dictionary) -> Dictionary:
	var revenue := _g(led, "sales") + _g(led, "subsidiaries")
	var cogs := -_g(led, "cogs")
	var marketing := -_g(led, "marketing")
	var payroll := -_g(led, "payroll")
	var structure := -_g(led, "rent")
	var other := 0.0
	for k in OPEX_OTHER:
		other += -_g(led, k)
	# qualquer categoria desconhecida cai em "outras", para o DRE sempre fechar com o ledger
	var known := ["sales", "cogs", "marketing", "payroll", "rent", "interest", "taxes", "subsidiaries", "integration"] + OPEX_OTHER
	for k in led:
		if not known.has(k):
			other += -float(led[k])
	var gross := revenue - cogs
	var operating := gross - marketing - payroll - structure - other
	var interest := -_g(led, "interest")
	var taxes := -_g(led, "taxes")
	var net := operating - interest - taxes
	var invest := 0.0
	for k in cash_items:
		invest += float(cash_items[k])
	return {"revenue": revenue, "cogs": cogs, "gross": gross, "marketing": marketing, "payroll": payroll,
		"structure": structure, "other": other, "operating": operating, "interest": interest, "taxes": taxes,
		"net": net, "non_result": invest, "cash_flow": net + invest + cogs + (-_g(led, "writeoff")),
		"margin": operating / revenue if revenue > 0.0 else 0.0}

static func current(c: Company) -> Dictionary:
	return dre(c.ledger, c.cash_items)

static func last_month(c: Company) -> Dictionary:
	return dre(c.ledger_last, c.cash_items_last)

## Média ponderada (por vendas diárias) de preço e custo dos produtos à venda.
static func price_cost(c: Company) -> Dictionary:
	var w := 0.0
	var pr := 0.0
	var co := 0.0
	for p in c.released_products():
		var u := maxf(p.ema_units, 0.01)
		w += u
		pr += u * p.price
		co += u * c.current_unit_cost(p)
	if w <= 0.0:
		return {"price": 0.0, "cost": 0.0, "margin": 0.0}
	return {"price": pr / w, "cost": co / w, "margin": (pr - co) / maxf(pr, 1.0)}

## Por produto: vendas/dia, receita, lucro acumulado (já descontando desenvolvimento) e margem unitária.
static func products(c: Company) -> Array:
	var out: Array = []
	for p in c.products:
		if p.state != Product.STATE_RELEASED and p.state != Product.STATE_RETIRED:
			continue
		var uc := c.current_unit_cost(p)
		out.append({"id": p.id, "name": p.pname, "cat": p.category, "state": p.state, "units": p.units_total,
			"per_day": p.ema_units, "revenue": p.revenue_total, "profit": p.profit_total(),
			"unit_margin": (p.price - uc) / maxf(p.price, 1.0), "price": p.price, "cost": uc})
	out.sort_custom(func(a, b): return float(a.profit) > float(b.profit))
	return out

## Oferta e demanda de hoje, somadas nas categorias: o que o mercado quer, quem atendeu e o que ficou de fora.
static func balance(c: Company) -> Dictionary:
	var size := 0.0
	var mine := 0.0
	var rivals := 0.0
	var none := 0.0
	for k in c.market_stats:
		var s: Dictionary = c.market_stats[k]
		size += float(s.size)
		mine += float(s.mine)
		rivals += float(s.rivals)
		none += float(s.none)
	var total := mine + rivals + none
	return {"demand": size, "mine": mine, "rivals": rivals, "unmet": none,
		"share": mine / total if total > 0.0 else 0.0}

static func daily(c: Company) -> Dictionary:
	var rev := 0.0
	var prof := 0.0
	for p in c.released_products():
		rev += p.ema_units * p.price
		prof += p.ema_units * (p.price - c.current_unit_cost(p))
	var fixed := (c.monthly_payroll() + c.monthly_rent()) / float(Rules.DAYS_IN_MONTH)
	return {"revenue": rev, "profit": prof - fixed}


## Diagnósticos acionáveis para a visão geral.
## Cada item separa o sinal observado, a explicação e uma ação sugerida.
static func insights(c: Company) -> Array:
	var out: Array = []
	var fixed_monthly := c.monthly_payroll() + c.monthly_rent()
	if fixed_monthly > 0.0:
		var runway_days := c.money / fixed_monthly * float(Rules.DAYS_IN_MONTH)
		if runway_days < 45.0:
			out.append({
				"id": "cash_runway",
				"severity": "critical" if runway_days < 20.0 else "warning",
				"title": "Reserva de caixa curta",
				"detail": "O caixa cobre aproximadamente %.0f dias de folha e estrutura, sem considerar novas receitas." % runway_days,
				"action": "Revise contratações, aluguel e investimentos; priorize produtos e canais com retorno comprovável.",
				"value": runway_days
			})
	var daily_result := daily(c)
	if not c.released_products().is_empty() and float(daily_result.profit) < 0.0:
		out.append({
			"id": "daily_operating_loss",
			"severity": "critical" if float(daily_result.profit) < -fixed_monthly / float(Rules.DAYS_IN_MONTH) else "warning",
			"title": "Operação diária no prejuízo",
			"detail": "A margem estimada dos produtos não cobre os custos fixos diários; resultado estimado: %s/dia." % Fmt.money(float(daily_result.profit)),
			"action": "Compare preço, custo unitário, volume vendido e tamanho da equipe antes de expandir.",
			"value": float(daily_result.profit)
		})
	var pc := price_cost(c)
	if float(pc.price) > 0.0 and float(pc.margin) < 0.12:
		out.append({
			"id": "thin_product_margin",
			"severity": "warning",
			"title": "Margem unitária apertada",
			"detail": "A margem média ponderada está em %.1f%%; aumentos de custo podem eliminar o lucro." % (float(pc.margin) * 100.0),
			"action": "Revise BOM, fornecedores, preço e posicionamento dos produtos mais vendidos.",
			"value": float(pc.margin)
		})
	var market_balance := balance(c)
	var demand := float(market_balance.demand)
	var unmet := float(market_balance.unmet)
	if demand > 0.0 and unmet / demand >= 0.25:
		out.append({
			"id": "unmet_market_demand",
			"severity": "info",
			"title": "Demanda não atendida",
			"detail": "%.1f%% da demanda observada ficou sem atendimento." % (unmet / demand * 100.0),
			"action": "Verifique estoque, capacidade de produção, preço e competitividade antes de ampliar a oferta.",
			"value": unmet / demand
		})
	return out
