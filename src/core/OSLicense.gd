class_name OSLicense
extends RefCounted
## Licenciamento do seu sistema operacional para marcas concorrentes: elas pagam royalties todo mês
## e ajudam o ecossistema de apps a crescer, mas o sistema perde exclusividade (cada licenciada
## reduz um pouco a qualidade percebida do sistema nos seus próprios aparelhos).
## Não há limite de licenciadas além das marcas que existem no mercado.

static func _cfg() -> Dictionary:
	return GameData.os_data().get("licensing", {})

static func licensees(c: Company) -> Array:
	return c.own_os.get("licensees", [])

static func count(c: Company) -> int:
	return licensees(c).size()

static func is_licensed(c: Company, rival_name: String) -> bool:
	return licensees(c).has(rival_name)

## Menos qualidade para o seu sistema por perder exclusividade.
static func dilution(c: Company) -> float:
	return float(_cfg().get("dilution", 0.01)) * float(count(c))

## Aparelhos extras no ecossistema por causa das marcas licenciadas.
static func ecosystem(c: Company) -> float:
	return float(count(c)) * float(GameData.os_data().own.eco_base) * float(_cfg().get("eco_per_licensee", 0.6))

## Fração da receita da marca paga como royalty (cresce com a versão do sistema).
static func rate(c: Company) -> float:
	return float(_cfg().get("base_rate", 0.03)) + float(_cfg().get("rate_per_version", 0.004)) * float(int(c.own_os.get("version", 0)))

static func _rival(c: Company, name: String) -> Variant:
	var i := c.market.rival_index(name)
	return c.market.rivals[i] if i >= 0 else null

static func income_of(c: Company, rival_name: String) -> float:
	var r: Variant = _rival(c, rival_name)
	if r == null:
		return 0.0
	return float(r.rev_year) / 12.0 * rate(c)

static func monthly_income(c: Company) -> float:
	var t := 0.0
	for n in licensees(c):
		t += income_of(c, str(n))
	return t

## Marcas que podem receber a licença (todas, menos as que você já comprou).
static func candidates(c: Company) -> Array:
	var out: Array = []
	for r in c.market.rivals:
		if not Acquisitions.owns(c, str(r.name)):
			out.append(str(r.name))
	return out

static func blocker(c: Company, rival_name: String) -> String:
	if int(c.own_os.get("version", 0)) < int(_cfg().get("min_version", 2)):
		return "Lance a v%d do seu sistema" % int(_cfg().get("min_version", 2))
	if is_licensed(c, rival_name):
		return "Já licenciada"
	if _rival(c, rival_name) == null:
		return "Marca não encontrada"
	if Acquisitions.owns(c, rival_name):
		return "É sua subsidiária"
	var rv: Dictionary = _rival(c, rival_name)
	var prov := str(rv.get("os_provider", ""))
	if prov != "" and prov != "Você":
		# já usa sistema de terceiros: só troca se o seu for igual ou melhor que o do fornecedor atual
		var pi := c.market.rival_index(prov)
		var pv := int(c.market.rivals[pi].get("os_ver", 0)) if pi >= 0 else 0
		if int(c.own_os.get("version", 0)) < pv:
			return "Usa o sistema de %s (v%d): lance a v%d ou melhor" % [prov, pv, pv]
	elif prov == "" and int(rv.get("os_ver", 0)) > 0:
		return "Já tem sistema próprio"
	return ""

static func sign(c: Company, rival_name: String) -> Dictionary:
	var why := blocker(c, rival_name)
	if why != "":
		return c._fail(why)
	var l: Array = licensees(c)
	l.append(rival_name)
	c.own_os["licensees"] = l
	var target: Dictionary = _rival(c, rival_name)
	var old := str(target.get("os_provider", ""))
	var switched := old != "" and old != "Você"
	if switched:
		var oi := c.market.rival_index(old)
		if oi >= 0:
			var ol: Array = c.market.rivals[oi].get("licensees", [])
			ol.erase(rival_name)
	target["os_provider"] = "Você"
	var head := "%s troca o sistema de %s pelo de %s" % [rival_name, old, c.company_name] if switched else "%s licencia o sistema de %s" % [rival_name, c.company_name]
	c.market.publish("negocio", head,
		"A marca usará o %s nos seus aparelhos e pagará royalties." % c.own_os.get("name", "sistema"), rival_name, "", 1.0, "good", "Impacto: ecossistema do seu sistema cresce; a concorrente ganha qualidade")
	return c._ok()

static func cancel(c: Company, rival_name: String) -> Dictionary:
	var l: Array = licensees(c)
	if not l.has(rival_name):
		return c._fail("Marca não licenciada")
	l.erase(rival_name)
	c.own_os["licensees"] = l
	var rv: Variant = _rival(c, rival_name)
	if rv != null:
		rv["os_provider"] = ""
		rv["os_bonus"] = 0.0
	c.add_log("Licença do sistema encerrada para %s" % rival_name, "info")
	return c._ok()

static func monthly(c: Company) -> void:
	var l: Array = licensees(c)
	for n in l.duplicate():
		if Acquisitions.owns(c, str(n)):
			l.erase(n)
	for n in l:
		var rv: Variant = _rival(c, str(n))
		if rv != null:
			# a marca paga o royalty com o próprio caixa e ganha qualidade com o seu sistema
			rv["cash"] = maxf(0.0, float(rv.cash) - income_of(c, str(n)))
			rv["os_bonus"] = 0.012 * float(int(c.own_os.get("version", 0)))
	var inc := monthly_income(c)
	if inc > 0.0:
		c._income(inc, "royalties")
