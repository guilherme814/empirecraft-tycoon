class_name RivalAI
extends RefCounted
## Decisões mensais das empresas rivais (determinísticas: usam só o gerador do mercado).
## Cada rival tem tipo (premium, hardware, software, popular, integrada), caixa, equipe e projeto em andamento.
## Ciclo: lê a demanda, contrata ou demite, investe em P&D, desenvolve e lança produtos, evolui o próprio
## sistema, licencia sistemas e fecha contratos de hardware com outras empresas, e reage aos lançamentos
## das concorrentes. Tudo o que acontece vira notícia. Nada aqui dá dinheiro ou vendas de graça: o efeito
## no jogador vem só dos produtos que as rivais colocam no mercado compartilhado.

const PAYROLL_PER_STAFF := 4500.0
const OS_LICENSE_BASE := 0.03
const OS_LICENSE_PER_VER := 0.004
const CHIP_CONTRACT_RATE := 0.03
const PREFIX := {"phone": "P", "laptop": "L", "watch": "W", "console": "C"}

static func kinds() -> Dictionary:
	return GameData.rivals_kinds()

static func kind_of(r: Dictionary) -> Dictionary:
	return kinds().get(str(r.get("kind", "popular")), kinds().get("popular", {}))

static func kind_name(r: Dictionary) -> String:
	return str(kind_of(r).get("name", ""))

static func _say(m: Market, r: Dictionary, text: String, news_kind: String = "", to_news: bool = true) -> void:
	var lg: Array = r.log
	lg.append({"day": m._today, "text": text})
	while lg.size() > 12:
		lg.pop_front()
	if to_news and news_kind != "":
		m.news.append({"text": text, "kind": news_kind})

## Atratividade da categoria para o rival: mercado grande, pouca concorrência e brecha de qualidade.
static func _opportunity(m: Market, r: Dictionary, cat_id: String, day: int) -> float:
	var size := m.market_size(cat_id, day)
	var crowd := 1.0 + float(m.competitor_count(cat_id))
	var gap := clampf(m.expectation(day) * float(r.tech) / maxf(m.best_quality(cat_id), 1.0), 0.6, 1.6)
	return size / crowd * gap * m.rng.randf_range(0.85, 1.15)

static func _choose_category(m: Market, r: Dictionary, day: int) -> String:
	var scores: Dictionary = {}
	var kind := str(r.get("strategy", r.get("kind", "popular")))
	var risk := float(r.get("risk_tolerance", 0.65))
	if not r.has("risk_tolerance"):
		match kind:
			"premium", "innovator":
				risk = 0.78
			"value", "volume", "popular":
				risk = 0.48
			_:
				risk = 0.62
	for cat in GameData.categories():
		var cat_id := str(cat.id)
		if not Market.focus_has(r, cat_id):
			continue
		var cost := _dev_cost(r, kind_of(r))
		var gap := m.expectation(day) * float(r.tech) / maxf(m.best_quality(cat_id), 1.0)
		var score := RivalStrategy.category_score(
			m.market_size(cat_id, day),
			m.competitor_count(cat_id),
			gap,
			float(r.cash),
			cost,
			risk
		)
		scores[cat_id] = score * m.rng.randf_range(0.97, 1.03)
	return RivalStrategy.choose_action(scores)

static func _dev_cost(r: Dictionary, k: Dictionary) -> float:
	return (80000.0 + 0.006 * float(r.value)) * float(k.get("cost", 1.0))

static func payroll(r: Dictionary) -> float:
	return float(r.staff) * PAYROLL_PER_STAFF

## Bônus de qualidade nos produtos novos por usar sistema e chip de parceiros.
static func partner_bonus(r: Dictionary) -> float:
	return float(r.get("os_bonus", 0.0)) + (0.015 if str(r.get("chip_supplier", "")) != "" else 0.0)

static func monthly(m: Market, day: int) -> void:
	for i in m.rivals.size():
		var r: Dictionary = m.rivals[i]
		m._ensure_rival(r)
		if bool(r.get("owned", false)):
			continue
		_staff(m, r)
		_research(m, r)
		_pipeline(m, r, i, day)
		_os(m, r, i)
		_contracts(m, r, i)
		_plan(m, r)

static func _staff(m: Market, r: Dictionary) -> void:
	var pay := payroll(r)
	r.cash = maxf(0.0, float(r.cash) - pay)
	var target := 3 + int(float(r.value) / 5.0e6)
	if int(r.staff) < target and float(r.cash) > pay * 8.0 + 200000.0 and m.rng.randf() < 0.35:
		r.staff = int(r.staff) + 1
		if m.rng.randf() < 0.3:
			_say(m, r, "%s contratou especialistas para reforçar a engenharia" % r.name, "info")
		else:
			_say(m, r, "Contratou mais um engenheiro", "", false)
	elif float(r.cash) < pay * 2.0 and int(r.staff) > 3:
		r.staff = int(r.staff) - 1
		m.publish("crise", "%s corta vagas para segurar o caixa" % r.name, "Caixa apertado leva a empresa a reduzir a equipe de engenharia.", str(r.name), "", -3.0, "good")

static func _research(m: Market, r: Dictionary) -> void:
	var k := kind_of(r)
	var desired := minf(float(r.cash) * 0.03, float(r.rev_year) / 12.0 * float(k.rd) * 0.3 + 10000.0) * float(k.rd) * 2.0
	var reserve_months := float(r.get("reserve_months", 2.0))
	var max_spend := RivalStrategy.budget_limit(
		float(r.cash),
		float(r.rev_year) / 12.0,
		float(k.rd) * 0.3,
		reserve_months,
		payroll(r)
	)
	var spend := minf(desired, max_spend)
	if spend <= 0.0:
		return
	r.cash = float(r.cash) - spend
	# retorno decrescente: quanto mais avançada a tecnologia, mais caro avançar
	var gain := 0.0004 * sqrt(float(r.staff)) * float(k.rd) * 4.0 / (1.0 + maxf(float(r.tech) - 1.0, 0.0) * 3.0)
	r.tech = float(r.tech) + gain
	r.rd_total = float(r.get("rd_total", 0.0)) + spend

static func _pipeline(m: Market, r: Dictionary, ri: int, day: int) -> void:
	var k := kind_of(r)
	var pl: Dictionary = r.pipeline
	if not pl.is_empty():
		pl["left"] = int(pl.left) - 1
		if int(pl.left) <= 0:
			_launch(m, r, ri, pl, day)
			r.pipeline = {}
		return
	if int(r.since_launch) < int(k.cadence) - 1:
		r.since_launch = int(r.since_launch) + 1
		return
	var cost := _dev_cost(r, k)
	if float(r.cash) < cost * 1.6 or m.rng.randf() > 0.5:
		return
	var cat_id := _choose_category(m, r, day)
	if cat_id == "":
		return
	var cat: Dictionary = GameData.category(cat_id)
	var q := m.expectation(day) * float(r.tech) * float(r.get("q_mult", 1.0)) * float(k.q) * m.rng.randf_range(0.92, 1.1) * (1.0 + partner_bonus(r))
	var price := float(cat.fair_price) * (0.5 + q / 100.0) * float(r.get("price_mult", 1.0)) * float(k.price) * m.rng.randf_range(0.95, 1.05)
	r.cash = float(r.cash) - cost
	r.pipeline = {"cat": cat_id, "quality": q, "price": price, "left": int(k.dev_months), "months": int(k.dev_months), "cost": cost}
	_say(m, r, "Iniciou o desenvolvimento de um novo %s" % str(cat.name).to_lower(), "", false)

static func _launch(m: Market, r: Dictionary, ri: int, pl: Dictionary, day: int) -> void:
	var cat: Dictionary = GameData.category(str(pl.cat))
	var q := float(pl.quality)
	var price := float(pl.price)
	var c := {"id": m._next_id, "company": r.name, "rival": ri, "cat": str(pl.cat), "quality": q, "price": price, "born": day}
	m._next_id += 1
	r.products_made = int(r.products_made) + 1
	c["pname"] = "%s %s%d" % [r.name, str(PREFIX.get(str(pl.cat), "X")), 100 + int(r.products_made)]
	m.comp_products.append(c)
	m._record_launch(ri, c)
	r.since_launch = 0
	var sc := Media.score(m, q, price, str(pl.cat), day)
	c["score"] = sc
	_say(m, r, "%s lançou o %s" % [r.name, c.pname], "", false)
	m.publish("lancamento", "%s lança o %s" % [r.name, c.pname],
		"%s por %s. Nota da crítica: %s/10 (qualidade %d contra %d esperada no mercado)." % [str(cat.name), Fmt.money(price), Fmt.dec(sc, 1), int(q), int(m.expectation(day))],
		str(r.name), str(pl.cat), Media.score_delta(sc), "info")
	_react_others(m, ri, str(pl.cat), q, price, day)

## Concorrentes do mesmo segmento reagem a um lançamento rival.
static func _react_others(m: Market, src: int, cat_id: String, q: float, price: float, day: int) -> void:
	for j in m.rivals.size():
		if j == src:
			continue
		var o: Dictionary = m.rivals[j]
		if bool(o.get("owned", false)) or not Market.focus_has(o, cat_id):
			continue
		var threat := clampf(q / maxf(m.best_quality(cat_id), 1.0), 0.0, 1.5)
		if threat < 0.9 or m.rng.randf() > 0.25 * float(o.aggr):
			continue
		match str(o.get("kind", "popular")):
			"popular":
				m._cut_prices(j, cat_id, 0.93)
				m.publish("mercado", "%s baixa preços para responder a %s" % [o.name, m.rivals[src].name],
					"Corte de 7%% nos preços de %s para segurar a clientela." % str(GameData.category(cat_id).name).to_lower(), "", cat_id, 0.0, "info", "Impacto: preços de %s caem; margens apertam" % str(GameData.category(cat_id).name).to_lower())
			_:
				if not (o.pipeline as Dictionary).is_empty() and int(o.pipeline.left) > 1:
					o.pipeline["left"] = int(o.pipeline.left) - 1
					_say(m, o, "%s acelerou o próximo lançamento" % o.name, "info")

static func _os(m: Market, r: Dictionary, ri: int) -> void:
	var kind := str(r.get("kind", "popular"))
	if kind != "software" and kind != "integrated":
		return
	var k := kind_of(r)
	r.os_months = int(r.os_months) + 1
	var need := 8 + 2 * int(r.os_ver)
	if int(r.os_months) >= need and float(r.cash) > 400000.0 * (1.0 + float(r.os_ver)):
		r.cash = float(r.cash) - 300000.0 * (1.0 + float(r.os_ver) * 0.5)
		r.os_ver = int(r.os_ver) + 1
		r.os_months = 0
		m.publish("tecnologia", "%s lança a versão %d do sistema operacional" % [r.name, int(r.os_ver)],
			"Nova versão traz melhorias de desempenho e segurança. Fabricantes licenciados herdam o ganho.", str(r.name), "", 2.0, "info")
	if kind != "software" or int(r.os_ver) < 1:
		return
	# licencia o sistema a fabricantes que ainda não usam sistema de terceiros
	if m.rng.randf() < 0.22 * float(r.aggr):
		var cands: Array = []
		for j in m.rivals.size():
			var o: Dictionary = m.rivals[j]
			if j == ri or bool(o.get("owned", false)):
				continue
			if str(o.get("kind", "")) in ["popular", "premium", "hardware"] and str(o.get("os_provider", "")) == "":
				cands.append(j)
		if not cands.is_empty():
			var j: int = cands[m.rng.randi() % cands.size()]
			var o: Dictionary = m.rivals[j]
			o["os_provider"] = str(r.name)
			var l: Array = r.licensees
			l.append(str(o.name))
			m.publish("negocio", "%s licencia o sistema de %s" % [o.name, r.name],
				"A marca passa a usar o sistema operacional de %s e paga royalties por aparelho." % r.name, str(r.name), "", 1.5, "info", "Impacto: ecossistema de %s cresce; %s ganha qualidade" % [r.name, o.name])

static func _contracts(m: Market, r: Dictionary, ri: int) -> void:
	var kind := str(r.get("kind", "popular"))
	# royalties mensais de sistemas licenciados: o fornecedor recebe, a licenciada paga
	var prov := str(r.get("os_provider", ""))
	if prov != "" and prov != "Você":
		var pi := m.rival_index(prov)
		if pi >= 0:
			var P: Dictionary = m.rivals[pi]
			var fee := float(r.rev_year) / 12.0 * (OS_LICENSE_BASE + OS_LICENSE_PER_VER * float(P.os_ver))
			fee = minf(fee, float(r.cash))
			r.cash = float(r.cash) - fee
			P.cash = float(P.cash) + fee
			r.os_bonus = 0.012 * float(P.os_ver)
	# contratos de hardware: fabricantes de chips vendem processadores a outras marcas
	var sup := str(r.get("chip_supplier", ""))
	if sup != "":
		var si := m.rival_index(sup)
		if si >= 0:
			var S: Dictionary = m.rivals[si]
			var fee2 := minf(float(r.rev_year) / 12.0 * CHIP_CONTRACT_RATE, float(r.cash))
			r.cash = float(r.cash) - fee2
			S.cash = float(S.cash) + fee2
	elif kind in ["popular", "premium"] and m.rng.randf() < 0.05:
		var sups: Array = []
		for j in m.rivals.size():
			if str(m.rivals[j].get("kind", "")) == "hardware" and not bool(m.rivals[j].get("owned", false)):
				sups.append(j)
		if not sups.is_empty():
			var s: Dictionary = m.rivals[sups[m.rng.randi() % sups.size()]]
			r["chip_supplier"] = str(s.name)
			m.publish("negocio", "%s fecha contrato de processadores com %s" % [r.name, s.name],
				"Os novos aparelhos de %s usarão chips de %s." % [r.name, s.name], str(s.name), "", 1.5, "info", "Impacto: %s ganha qualidade; %s ganha receita B2B" % [r.name, s.name])

static func _plan(m: Market, r: Dictionary) -> void:
	var pl: Dictionary = r.pipeline
	if float(r.cash) < payroll(r) * 3.0:
		r.plan = "Caixa apertado: segurando custos e adiando lançamentos"
	elif not pl.is_empty():
		r.plan = "Desenvolvendo um novo %s (faltam %d meses)" % [str(GameData.category(str(pl.cat)).name).to_lower(), int(pl.left)]
	elif int(r.since_launch) < int(kind_of(r).cadence) - 1:
		r.plan = "Vendendo a linha atual e reforçando P&D"
	else:
		r.plan = "Procurando a próxima oportunidade de mercado"
