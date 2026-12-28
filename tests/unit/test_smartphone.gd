extends RefCounted
## Smartphone Studio, base P0: catálogo, compatibilidade, pontuações, custo e margem, rascunhos e save.

static var _techs: TechCatalog
static var _cat: SmartphoneCatalog

static func _ctx(year: int, eff: float = 0.0) -> Dictionary:
	return {"year": year, "efficiency": eff, "techs": _techs}

static func _build(year: int, picks: Dictionary, eff: float = 0.0) -> SmartphoneDraft:
	var d := SmartphoneDraft.make_default(_cat, _techs, year, eff)
	for k in picks:
		if k == "camera_extra":
			d.selections["camera_extra"] = picks[k]
		else:
			d.selections[k] = picks[k]
	return d

static func _flagship_2020() -> Dictionary:
	return {"format": "fm_bar", "material": "mt_glass", "finish": "fn_brushed", "resistance": "rs_ip68", "display": "dsp_oled90",
		"soc": "soc_5", "ram": "ram_8", "storage": "sto_256", "camera_main": "cam_48", "camera_front": "fr_32", "battery": "bat_5000",
		"connectivity": "con_5g_w6", "nfc": "nfc_yes", "audio": "au_stereo", "sensors": "se_fp_disp", "cooling": "cl_graphite", "software": "sw_ai",
		"camera_extra": ["ex_ultra", "ex_tele"]}

static func run(t) -> void:
	_techs = TechDataLoader.load_catalog()
	_cat = ProductDataLoader.load_catalog(_techs)
	run_catalog(t)
	run_defaults(t)
	run_compat(t)
	run_scores_cost(t)
	run_draft_save(t)
	run_plan_templates(t)
	run_session(t)

static func run_catalog(t) -> void:
	t.ok(_cat.is_valid(), "catálogo de smartphone válido: " + str(_cat.errors))
	t.ok(_cat.categories.size() == 18 and _cat.is_multi("camera_extra") and not _cat.is_multi("soc"), "18 categorias; só câmeras extras é múltipla")
	t.ok(_cat.notice != "", "aviso de valores provisórios")
	t.ok(not ProductDataLoader.load_catalog(_techs, "res://data/product/nao_existe.json").is_valid(), "arquivo ausente é inválido")
	var bad := {"schema_version": 1, "categories": [{"id": "soc", "label": "S", "multi": false}],
		"components": [{"id": "x", "name": "X", "category": "soc", "tech": "tecnologia_que_nao_existe", "cost": 1.0, "perf": 1}]}
	t.ok(not SmartphoneCatalog.parse(bad, _techs).is_valid(), "tecnologia inexistente e campos faltando são rejeitados")
	for c in _cat.category_ids():
		var n_2012 := 0
		for comp in _cat.in_category(c):
			if SmartphoneDraft.component_status(comp, _techs, 2013, 0.0) == "available":
				n_2012 += 1
		t.ok(n_2012 >= 1 or _cat.is_multi(c), "categoria %s tem opção disponível em 2013" % c)

static func run_defaults(t) -> void:
	for y in [2013, 2020]:
		var d := SmartphoneDraft.make_default(_cat, _techs, y)
		var ev := SmartphoneEval.evaluate(d, _cat, _ctx(y))
		t.ok(bool(ev.complete) and bool(ev.ok), "projeto padrão de %d é válido: %s" % [y, str(SmartphoneEval.issue_codes(ev))])
		t.ok(float(ev.stats.autonomy_h) > 3.0 and float(ev.stats.weight_g) > 80.0, "projeto padrão de %d tem peso e autonomia plausíveis" % y)
	var a := SmartphoneEval.evaluate(SmartphoneDraft.make_default(_cat, _techs, 2013), _cat, _ctx(2013))
	var b := SmartphoneEval.evaluate(SmartphoneDraft.make_default(_cat, _techs, 2013), _cat, _ctx(2013))
	t.eq(a, b, "avaliação é determinística")
	var empty := SmartphoneDraft.new()
	t.ok(not bool(SmartphoneEval.evaluate(empty, _cat, _ctx(2020)).get("complete", true)), "rascunho incompleto não é avaliado")

static func run_compat(t) -> void:
	# 5 nm só existe em 2020: em 2013 sem eficiência fica travado
	var locked := SmartphoneEval.evaluate(_build(2013, {"soc": "soc_5"}), _cat, _ctx(2013))
	t.ok(SmartphoneEval.issue_codes(locked).has("locked") and not bool(locked.ok), "tecnologia futura travada em 2013")
	# com eficiência alta fica antecipável, com aviso e P&D mais caro
	# soc_14 só aceita LPDDR4: a RAM também precisa acompanhar
	var early := SmartphoneEval.evaluate(_build(2013, {"soc": "soc_14", "ram": "ram_4"}, 1.0), _cat, _ctx(2013, 1.0))
	t.ok(SmartphoneEval.issue_codes(early).has("early") and bool(early.ok), "antecipar libera, com aviso")
	var normal := SmartphoneEval.evaluate(_build(2016, {"soc": "soc_14", "ram": "ram_4"}), _cat, _ctx(2016))
	t.ok(float(early.dev.rnd_investment) > float(normal.dev.rnd_investment), "antecipar encarece o P&D")
	t.eq(early.dev.early_components.size() >= 1, true, "lista os componentes antecipados")
	var f := _flagship_2020()
	t.ok(bool(SmartphoneEval.evaluate(_build(2020, f), _cat, _ctx(2020)).ok), "flagship de 2020 é compatível")
	# modem 5G sem SoC 5G
	var m := f.duplicate(true)
	m["soc"] = "soc_7"
	t.ok(SmartphoneEval.issue_codes(SmartphoneEval.evaluate(_build(2020, m), _cat, _ctx(2020))).has("modem"), "5G exige SoC com modem 5G")
	# memória incompatível
	m = f.duplicate(true)
	m["ram"] = "ram_4"
	t.ok(SmartphoneEval.issue_codes(SmartphoneEval.evaluate(_build(2020, m), _cat, _ctx(2020))).has("ram_tech"), "SoC 5 nm não aceita LPDDR4")
	# carga sem fio com alumínio
	m = f.duplicate(true)
	m["battery"] = "bat_4500w"
	m["material"] = "mt_alu"
	t.ok(SmartphoneEval.issue_codes(SmartphoneEval.evaluate(_build(2020, m), _cat, _ctx(2020))).has("wireless"), "carga sem fio não funciona com alumínio")
	# tela dobrável precisa do formato dobrável
	m = f.duplicate(true)
	m["display"] = "dsp_fold"
	t.ok(SmartphoneEval.issue_codes(SmartphoneEval.evaluate(_build(2022, m), _cat, _ctx(2022))).has("fold"), "tela dobrável em formato barra é erro")
	# IA exige NPU
	m = f.duplicate(true)
	m["soc"] = "soc_7_5g"
	m["ram"] = "ram_8"
	m["software"] = "sw_genai"
	t.ok(SmartphoneEval.issue_codes(SmartphoneEval.evaluate(_build(2023, m), _cat, _ctx(2023))).has("ai"), "IA generativa exige NPU potente")
	# espessura: bateria grande + vapor + IP68 num corpo fino não cabe? (barra tem folga) -> verifica a conta
	var ev := SmartphoneEval.evaluate(_build(2020, f), _cat, _ctx(2020))
	t.near(float(ev.stats.thickness_mm), 7.2 + 1.4 + 0.1 + 0.3, "espessura = formato + bateria + refrigeração + resistência", 1e-6)

static func run_scores_cost(t) -> void:
	var base := SmartphoneEval.evaluate(SmartphoneDraft.make_default(_cat, _techs, 2020), _cat, _ctx(2020))
	var flag := SmartphoneEval.evaluate(_build(2020, _flagship_2020()), _cat, _ctx(2020))
	t.ok(float(flag.scores.performance) > float(base.scores.performance), "SoC e RAM melhores sobem o desempenho")
	t.ok(float(flag.scores.camera) > float(base.scores.camera), "câmeras melhores sobem a nota de câmera")
	t.ok(float(flag.stats.autonomy_h) > float(base.stats.autonomy_h), "bateria maior aumenta a autonomia")
	t.ok(float(flag.cost.unit_total) > float(base.cost.unit_total), "componentes melhores custam mais")
	t.ok(float(flag.dev.rnd_investment) > float(base.dev.rnd_investment), "e exigem mais P&D")
	for dim in SmartphoneEval.DIMENSIONS:
		t.ok(float(flag.scores[dim]) >= 0.0 and float(flag.scores[dim]) <= 100.0, "nota %s entre 0 e 100" % dim)
	t.ok(float(flag.overall) > 0.0 and flag.profile_scores.size() == 4, "nota geral e por perfil")
	# perfis mudam a nota: câmera forte vale mais para o perfil fotografia
	var cam_heavy := SmartphoneEval.evaluate(_build(2020, {"camera_main": "cam_48", "camera_extra": ["ex_ultra", "ex_tele"]}), _cat, _ctx(2020))
	var cam_light := SmartphoneEval.evaluate(SmartphoneDraft.make_default(_cat, _techs, 2020), _cat, _ctx(2020))
	t.ok(float(cam_heavy.profile_scores.photo) - float(cam_light.profile_scores.photo) > float(cam_heavy.profile_scores.budget) - float(cam_light.profile_scores.budget), "câmeras pesam mais no perfil de fotografia que no econômico")
	# custo: soma dos grupos + montagem e taxas
	var c: Dictionary = flag.cost
	var gsum := 0.0
	for k in c.groups:
		gsum += float(c.groups[k])
	t.near(gsum, float(c.components), "grupos somam os componentes", 1e-6)
	t.near(float(c.unit_total), float(c.components) + float(c.assembly) + float(c.logistics) + float(c.quality) + float(c.warranty), "custo unitário completo", 1e-6)
	# margem e preço sugerido
	var d := _build(2020, _flagship_2020())
	d.segment = "premium"
	var p := SmartphoneEval.evaluate(d, _cat, _ctx(2020))
	t.ok(int(p.suggested_price) >= int(ceil(float(p.cost.unit_total) / 0.52)), "preço sugerido atinge a margem-alvo do segmento")
	t.ok(float(p.margin_pct) >= 48.0 - 0.001, "margem com o preço sugerido não fica abaixo da meta (%.1f%%)" % float(p.margin_pct))
	d.price = int(round(float(p.cost.unit_total)))
	t.near(float(SmartphoneEval.evaluate(d, _cat, _ctx(2020)).margin_pct), 0.0, "preço igual ao custo dá margem 0", 0.5)
	d.price = 50
	var loss := SmartphoneEval.evaluate(d, _cat, _ctx(2020))
	t.ok(SmartphoneEval.issue_codes(loss).has("loss") and float(loss.margin_pct) < 0.0, "preço abaixo do custo avisa o prejuízo")
	t.ok(float(loss.scores.value) >= float(p.scores.value), "preço menor melhora o custo-benefício")
	# térmica: SoC quente e carga rápida sem refrigeração esquentam mais
	var hot := _flagship_2020()
	hot["soc"] = "soc_7_5g"
	hot["cooling"] = "cl_none"
	hot["material"] = "mt_poly"
	hot["battery"] = "bat_5000"
	var cool := hot.duplicate(true)
	cool["cooling"] = "cl_vapor"
	cool["material"] = "mt_titan"
	var th := float(SmartphoneEval.evaluate(_build(2023, hot), _cat, _ctx(2023)).stats.thermal_factor)
	var tc := float(SmartphoneEval.evaluate(_build(2023, cool), _cat, _ctx(2023)).stats.thermal_factor)
	t.ok(tc > th, "refrigeração melhor sustenta mais desempenho")
	# bateria maior aumenta peso
	var w1 := float(SmartphoneEval.evaluate(_build(2020, {"battery": "bat_3500"}), _cat, _ctx(2020)).stats.weight_g)
	var w2 := float(SmartphoneEval.evaluate(_build(2020, {"battery": "bat_5000"}), _cat, _ctx(2020)).stats.weight_g)
	t.ok(w2 > w1, "bateria maior pesa mais")

static func run_draft_save(t) -> void:
	var st := CompanyState.new()
	st.founded = true
	var d := _build(2020, _flagship_2020())
	d.name = "NOVA Phone X1"
	d.segment = "flagship"
	d.price = 1299
	d.log_change(1, "Troquei a bateria")
	var r := DraftBook.save(st, d, _cat)
	t.ok(bool(r.ok) and String(r.id) == "sp1", "primeiro rascunho vira sp1")
	d.name = "NOVA Phone X1 Pro"
	t.ok(bool(DraftBook.save(st, d, _cat).ok) and st.drafts.size() == 1, "salvar de novo substitui")
	var d2 := SmartphoneDraft.make_default(_cat, _techs, 2020)
	d2.name = "Lite"
	t.eq(String(DraftBook.save(st, d2, _cat).id), "sp2", "segundo rascunho vira sp2")
	# ida e volta pelo save em disco (JSON)
	var json: Variant = JSON.parse_string(JSON.stringify(CompanyFounding.to_save(_stfull(st)).data))
	var back := CompanyFounding.state_from_save(json)
	t.ok(back != null and back.drafts.size() == 2, "rascunhos voltam do save")
	var loaded := DraftBook.load_all(back, _cat)
	t.eq(loaded.size(), 2, "os dois são válidos")
	t.eq([loaded[0].name, loaded[0].price, loaded[0].segment, loaded[0].history.size()], ["NOVA Phone X1 Pro", 1299, "flagship", 1], "campos voltam iguais")
	var ev1 := SmartphoneEval.evaluate(loaded[0], _cat, _ctx(2020))
	var ev0 := SmartphoneEval.evaluate(d, _cat, _ctx(2020))
	t.near(float(ev1.cost.unit_total), float(ev0.cost.unit_total), "o projeto carregado tem o mesmo custo", 1e-9)
	# validação: componente desconhecido invalida, sem apagar
	var data: Dictionary = loaded[0].to_dict()
	data.selections.soc = "soc_que_nao_existe"
	var errs: Array = []
	t.ok(SmartphoneDraft.from_dict(data, _cat, errs) == null and errs.size() == 1, "componente desconhecido invalida o rascunho")
	back.drafts[0] = data
	t.eq(DraftBook.load_all(back, _cat).size(), 1, "rascunho inválido é ignorado, não derruba os outros")
	t.eq(back.drafts.size(), 2, "e não é apagado do save")
	data = loaded[1].to_dict()
	data.selections.camera_extra = ["soc_5"]
	t.ok(SmartphoneDraft.from_dict(data, _cat) == null, "extra de categoria errada é recusado")
	t.ok(DraftBook.remove(st, "sp1") and st.drafts.size() == 1, "apagar rascunho")
	var many := CompanyState.new()
	for i in DraftBook.MAX_DRAFTS:
		many.drafts.append({"id": "sp%d" % (i + 1), "name": "x", "selections": {}})
	var over := SmartphoneDraft.make_default(_cat, _techs, 2020)
	t.ok(not bool(DraftBook.save(many, over, _cat).ok), "limite de rascunhos")
	var long_name := SmartphoneDraft.make_default(_cat, _techs, 2020)
	long_name.name = "x".repeat(80)
	t.eq(SmartphoneDraft.from_dict(long_name.to_dict().merged({"id": "z"}, true), _cat).name.length(), SmartphoneDraft.NAME_MAX, "nome é limitado ao carregar")

## CompanyState fundado mínimo para exercitar o save (o domínio exige nome e país).
static func _stfull(src: CompanyState) -> CompanyState:
	var s := CompanyState.new()
	s.founded = true
	s.company_name = "Teste"
	s.owner_name = "Dono"
	s.country_id = "brasil"
	s.region_id = "x"
	s.logo_id = BrandCatalog.default_logo()
	s.color_id = BrandCatalog.default_color()
	s.difficulty_id = "normal"
	s.era_id = "y2020"
	s.start_year = 2020
	s.drafts = src.drafts.duplicate(true)
	return s

static func run_plan_templates(t) -> void:
	# ponto de equilíbrio e preço justo
	var ev := SmartphoneEval.evaluate(_build(2020, _flagship_2020()), _cat, _ctx(2020))
	var margin_unit := float(ev.price) - float(ev.cost.unit_total)
	t.eq(int(ev.break_even_units), int(ceil(float(ev.dev.rnd_investment) / margin_unit)), "ponto de equilíbrio = P&D / lucro por unidade")
	t.ok(int(ev.fair_price) > 0, "preço justo calculado")
	var d := _build(2020, _flagship_2020())
	d.price = 10
	t.eq(int(SmartphoneEval.evaluate(d, _cat, _ctx(2020)).break_even_units), -1, "sem lucro por unidade não há ponto de equilíbrio")
	# etapas de desenvolvimento
	var simple := SmartphoneEval.evaluate(SmartphoneDraft.make_default(_cat, _techs, 2020), _cat, _ctx(2020))
	var p_simple := DevPlan.estimate(simple)
	var p_flag := DevPlan.estimate(ev)
	t.eq(p_simple.stages.size(), 7, "sete etapas")
	t.eq((p_simple.stages as Array).map(func(x): return x.id), ["concept", "design", "prototype", "tests", "adjust", "production", "launch"], "ordem das etapas")
	t.eq(int(p_simple.stages[6].days), 0, "lançamento não tem duração")
	var sum := 0
	for st in p_flag.stages:
		sum += int(st.days)
	t.eq(sum, int(p_flag.total), "o total soma as etapas")
	t.ok(int(p_flag.total) > int(p_simple.total), "projeto complexo demora mais")
	var early := SmartphoneEval.evaluate(_build(2013, {"soc": "soc_14", "ram": "ram_4"}, 1.0), _cat, _ctx(2013, 1.0))
	var normal := SmartphoneEval.evaluate(_build(2013, {"soc": "soc_14", "ram": "ram_4"}, 1.0), _cat, _ctx(2016))
	t.ok(int(DevPlan.estimate(early).total) > int(DevPlan.estimate(normal).total), "tecnologia antecipada alonga o prazo")
	t.ok(int(DevPlan.estimate(simple, 2.0).total) > int(p_simple.total), "equipe mais lenta alonga o prazo")
	t.eq(DevPlan.estimate({"complete": false}).total, 0, "sem projeto válido não há plano")
	# modelos prontos: cada segmento, em cada época, sai sem erros e com segmento certo
	for y in [2013, 2016, 2020, 2024]:
		var scores := []
		for kind in SmartphoneTemplates.KINDS:
			var tpl := SmartphoneTemplates.build(kind, _cat, _techs, y)
			var e := SmartphoneEval.evaluate(tpl, _cat, _ctx(y))
			t.ok(bool(e.ok), "modelo %s em %d sem erros: %s" % [kind, y, str(SmartphoneEval.issue_codes(e))])
			t.eq(tpl.segment, kind, "modelo %s em %d tem o segmento certo" % [kind, y])
			scores.append(float(e.overall))
			t.ok(not SmartphoneEval.issue_codes(e).has("early") and not SmartphoneEval.issue_codes(e).has("locked"), "modelo %s em %d não antecipa tecnologia" % [kind, y])
		if y >= 2020:
			t.ok(scores[3] > scores[0], "flagship de %d é melhor que o de entrada" % y)
	var gaming := SmartphoneEval.evaluate(SmartphoneTemplates.build("gaming", _cat, _techs, 2024), _cat, _ctx(2024))
	var mid := SmartphoneEval.evaluate(SmartphoneTemplates.build("mid", _cat, _techs, 2024), _cat, _ctx(2024))
	t.ok(float(gaming.profile_scores.gamer) > float(mid.profile_scores.gamer), "o modelo gaming agrada mais o perfil gamer")
	t.eq(SmartphoneTemplates.build("nao_existe", _cat, _techs, 2020).segment, "mid", "segmento desconhecido vira intermediário")

static func run_session(t) -> void:
	var st := CompanyState.new()
	st.founded = true
	st.start_year = 2013
	var s := StudioSession.create(st, _techs, _cat)
	t.ok(s.ready() and bool(s.ev.ok) and not s.dirty, "sessão abre com projeto válido e sem alterações")
	t.eq(s.year(), 2013, "ano da campanha")
	var n := [0]   # lista: a função anônima não altera inteiros locais
	s.changed.connect(func() -> void: n[0] += 1)
	s.choose("display", "dsp_nao_existe")
	t.eq(n[0], 0, "componente desconhecido é ignorado")
	s.choose("soc", "ram_2")
	t.eq(n[0], 0, "componente de outra categoria é ignorado")
	s.choose("soc", "soc_5")
	t.ok(s.has_errors() and SmartphoneEval.issue_codes(s.ev).has("locked") and s.dirty and n[0] == 1, "escolher tecnologia futura mostra o erro e marca alteração")
	t.ok(s.draft.history.size() == 1, "a decisão entra no histórico")
	s.choose("soc", "soc_28")
	t.ok(not s.has_errors(), "voltar à tecnologia da época corrige")
	s.toggle_extra("ex_ultra")
	t.eq((s.draft.selections.camera_extra as Array).size(), 1, "câmera extra ligada")
	for x in ["ex_macro", "ex_tele", "ex_peri"]:
		s.toggle_extra(x)
	t.ok((s.draft.selections.camera_extra as Array).size() <= 3, "no máximo 3 câmeras extras")
	s.set_segment("premium")
	t.eq(s.draft.segment, "premium", "segmento")
	s.set_price(999)
	t.eq(int(s.ev.price), 999, "preço manual")
	s.set_price(0)
	t.eq(int(s.ev.price), int(s.ev.suggested_price), "preço 0 volta ao sugerido")
	s.set_color("blue")
	t.eq(s.draft.color, "blue", "cor")
	s.set_color("rosa_choque")
	t.eq(s.draft.color, "blue", "cor desconhecida é ignorada")
	s.rename("  Meu Phone  ")
	t.eq(s.draft.name, "Meu Phone", "nome sem espaços nas pontas")
	s.rename("")
	t.eq(s.draft.name, "Meu Phone", "nome vazio é ignorado")
	var r := s.save()
	t.ok(bool(r.ok) and not s.dirty and s.drafts().size() == 1, "salvar grava e limpa a marca de alteração")
	var saved_id := String(r.id)
	s.new_draft()
	t.ok(s.draft.id == "" and s.draft.name == StudioSession.NEW_NAME, "novo projeto começa limpo")
	t.ok(s.load_draft(saved_id) and s.draft.name == "Meu Phone" and s.draft.segment == "premium", "carregar devolve o projeto salvo")
	t.ok(not s.load_draft("sp999"), "carregar id inexistente falha")
	s.apply_template("flagship")
	t.ok(s.draft.id == saved_id and s.draft.name == "Meu Phone" and s.draft.color == "blue", "modelo mantém id, nome e cor")
	t.ok(not s.has_errors() and s.draft.segment == "flagship", "modelo aplicado é válido")
	t.ok(s.delete_draft(saved_id) and s.drafts().is_empty() and s.draft.id == "", "apagar o aberto vira projeto novo")
	# a eficiência de pesquisa vem do RH: contratar pesquisadores libera antecipar
	st.day_index = 0
	t.eq(s.efficiency(), 0.0, "sem equipe não há eficiência")
	var broken := StudioSession.create(st, _techs, SmartphoneCatalog.parse({"schema_version": 1, "categories": [], "components": []}, _techs))
	t.ok(not broken.ready() and broken.load_error != "", "catálogo inválido bloqueia a sessão com motivo")
