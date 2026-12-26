extends RefCounted
## Catálogo de países, estado do assistente de criação de empresa e a tela da etapa 1 (montada sem janela).

static func run(t) -> void:
	run_catalog(t)
	run_state(t)
	run_ui(t)

static func _tiny() -> Dictionary:
	return {"schema_version": 1, "data_status": "provisional_gameplay_rules", "notice": "aviso",
		"scales": {"intensity": ["a", "b", "c", "d", "e"]},
		"indicators": [{"id": "tax", "label": "Imposto", "icon": "coins", "kind": "percent", "min": 0, "max": 60},
			{"id": "lvl", "label": "Nível", "icon": "gauge", "kind": "level", "min": 1, "max": 5, "scale": "intensity"}],
		"continents": [{"id": "eu", "label": "Europa"}, {"id": "as", "label": "Ásia"}],
		"countries": [
			{"id": "de", "name": "Alemanha", "code": "DE", "continent": "eu", "regions": [
				{"id": "be", "name": "Berlim", "city": "Berlim", "values": {"tax": 28, "lvl": 3}},
				{"id": "by", "name": "Baviera", "city": "Munique", "values": {"tax": 30, "lvl": 4}}]},
			{"id": "jp", "name": "Japão", "code": "JP", "continent": "as", "regions": [
				{"id": "kn", "name": "Kantō", "city": "Tóquio", "values": {"tax": 30, "lvl": 5}}]}]}

static func run_catalog(t) -> void:
	# arquivo real
	var cat := WorldDataLoader.load_catalog()
	t.ok(cat.is_valid(), "countries.json válido: " + str(cat.errors))
	t.ok(cat.is_provisional() and cat.notice != "", "dados marcados como provisórios, com aviso")
	t.ok(cat.countries().size() >= 10, "pelo menos 10 países")
	var regs := 0
	for c in cat.countries():
		regs += (c.regions as Array).size()
		t.ok((c.regions as Array).size() >= 1, "%s tem região" % c.id)
	t.ok(regs >= 20, "pelo menos 20 regiões")
	# arquivo ausente / esquema errado / indicador faltando / valor fora do intervalo
	t.ok(not WorldDataLoader.load_catalog("res://data/world/nao_existe.json").is_valid(), "arquivo ausente é inválido")
	t.ok(not CountryCatalog.parse({"schema_version": 99}).is_valid(), "esquema desconhecido é rejeitado")
	var bad := _tiny()
	(bad.countries[0].regions[0].values as Dictionary).erase("lvl")
	t.ok(not CountryCatalog.parse(bad).is_valid(), "indicador faltando é rejeitado")
	bad = _tiny()
	bad.countries[0].regions[0].values["tax"] = 99
	t.ok(not CountryCatalog.parse(bad).is_valid(), "valor fora do intervalo é rejeitado")
	bad = _tiny()
	bad.countries[1].continent = "marte"
	t.ok(not CountryCatalog.parse(bad).is_valid(), "continente desconhecido é rejeitado")
	bad = _tiny()
	bad.countries[1].id = "de"
	t.ok(not CountryCatalog.parse(bad).is_valid(), "id de país repetido é rejeitado")
	# consultas
	var c2 := CountryCatalog.parse(_tiny())
	t.ok(c2.is_valid(), "catálogo mínimo válido")
	t.eq(c2.search("", "").size(), 2, "sem filtro devolve todos")
	t.eq(c2.search("", "eu").size(), 1, "filtro por continente")
	t.eq(c2.search("munique", "").size(), 1, "busca por cidade")
	t.eq(c2.search("JAPAO", "").size(), 1, "busca ignora maiúsculas e acento")
	t.eq(c2.search("xyz", "").size(), 0, "busca sem resultado")
	t.ok(c2.has_region("de", "by") and not c2.has_region("de", "kn"), "região pertence ao país")
	t.eq(c2.level_label("intensity", 4.0), "d", "rótulo de nível")
	t.eq(IndicatorFormat.text(c2, c2.indicators[0], 28.0), "28%", "percentual")
	t.eq(IndicatorFormat.text(c2, {"kind": "currency", "unit": "m²"}, 1200.0), "US$ 1,200/m²", "moeda por unidade")
	t.eq(IndicatorFormat.text(c2, {"kind": "days"}, 30.0), "30 dias", "dias")

static func run_state(t) -> void:
	var cat := CountryCatalog.parse(_tiny())
	var w := WizardState.new()
	t.ok(not w.can_next(cat), "sem escolha não avança")
	w.select_country("de", cat)
	t.ok(not w.can_next(cat), "país sem região não avança")
	w.select_region("by", cat)
	t.ok(w.can_next(cat), "país + região avança")
	# região de outro país é ignorada
	w.select_region("kn", cat)
	t.eq(w.region_id, "by", "região de outro país é ignorada")
	# trocar de país descarta a região que não pertence a ele
	w.select_country("jp", cat)
	t.eq(w.region_id, "", "trocar de país limpa a região incompatível")
	w.select_country("de", cat)
	w.select_region("be", cat)
	t.ok(w.next(cat) and w.step == 1, "avança para Identidade")
	t.ok(not w.can_next(cat), "Identidade vazia não avança")
	w.set_company_name("X")
	t.ok(not w.step_valid(1, cat), "nome com 1 caractere é inválido")
	w.set_company_name("  Nova Tech  ")
	w.logo_id = "cube"
	w.color_id = "green"
	t.ok(w.step_valid(1, cat), "nome + logo + cor são válidos")
	w.set_company_name("a".repeat(33))
	t.ok(not w.step_valid(1, cat), "nome acima do limite é inválido")
	w.set_company_name("Nova Tech")
	# voltar não perde nada
	t.ok(w.back() and w.step == 0, "voltar à Localização")
	t.eq(w.country_id + "/" + w.region_id + "/" + w.company_name, "de/be/Nova Tech", "voltar preserva as escolhas")
	t.ok(not w.back(), "voltar na primeira etapa devolve false (sair do assistente)")
	# indicador de etapas: só vai a etapas liberadas
	t.ok(w.go_to(1, cat) and w.step == 1, "toque em etapa já liberada")
	t.ok(not w.go_to(2, cat), "etapa não liberada não abre")
	# editar a etapa 1 e invalidar impede pular para a frente
	w.go_to(0, cat)
	w.select_country("jp", cat)
	t.ok(not w.go_to(1, cat), "com a localização inválida não dá para pular adiante")
	t.ok(w.furthest == 1, "etapa mais avançada é lembrada")
	# ida e volta pelo dicionário
	w.select_region("kn", cat)
	var w2 := WizardState.from_dict(w.to_dict())
	t.eq(w2.to_dict(), w.to_dict(), "to_dict / from_dict")
	t.ok(not WizardState.from_dict({"step": 99}).step > 3, "etapa fora do intervalo é limitada")

static func run_ui(t) -> void:
	var cat := WorldDataLoader.load_catalog()
	var wz := NewCompanyWizard.new()
	wz.setup(cat)
	wz.apply_layout(Vector2(1920, 1080), Vector4.ZERO, false)
	t.ok(wz.next_btn.disabled, "Próximo desativado sem seleção")
	t.eq(wz.steps.size(), 4, "quatro etapas visíveis")
	t.ok(wz.steps[0].current and not wz.steps[1].enabled, "etapa 1 atual, etapa 2 bloqueada")
	var loc: WizardStepLocation = wz._location
	t.ok(loc._row_btns.size() == cat.countries().size(), "lista mostra todos os países")
	# busca e filtro
	loc._search.text = "tóquio"
	loc._search.text_changed.emit("tóquio")
	t.eq(loc._row_btns.size(), 1, "busca por cidade filtra a lista")
	loc._search.text_changed.emit("")
	loc._filter_btns["europa"].pressed.emit()
	for k in loc._row_btns:
		t.eq(String(cat.country(k).continent), "europa", "filtro Europa só mostra europeus")
	loc._filter_btns["todos"].pressed.emit()
	# escolher país com várias regiões: Próximo continua desativado até escolher a região
	loc._row_btns["eua"].pressed.emit()
	t.eq(wz.state.country_id, "eua", "país escolhido")
	t.ok(wz.next_btn.disabled, "país sem região: Próximo desativado")
	var flow := loc.find_child("Regioes", true, false)
	t.ok(flow != null and flow.get_child_count() == (cat.country("eua").regions as Array).size(), "um cartão por região")
	t.ok(loc.find_child("Indicadores", true, false) == null, "indicadores só aparecem com a região escolhida")
	(flow.get_child(0) as HudButton).pressed.emit()
	t.ok(not wz.next_btn.disabled, "região escolhida: Próximo ativo")
	var panel := loc.find_child("Indicadores", true, false)
	t.ok(panel != null, "indicadores aparecem")
	t.ok(loc.find_child("AvisoProvisorio", true, false) != null, "aviso de dados provisórios visível")
	# país com uma única região seleciona sozinho
	loc._row_btns["chile"].pressed.emit()
	t.eq(wz.state.region_id, "metropolitana", "país de região única seleciona a região")
	# avançar, voltar e conferir que nada se perde
	wz.next_btn.pressed.emit()
	t.eq(wz.state.step, 1, "Próximo avança")
	t.ok(wz.steps[0].done and wz.steps[1].current, "etapa 1 concluída, etapa 2 atual")
	wz.back_btn.pressed.emit()
	t.eq(wz.state.country_id, "chile", "voltar preserva o país")
	# voltar na primeira etapa fecha o assistente
	var closed := [false]
	wz.closed.connect(func() -> void: closed[0] = true)
	wz.back_btn.pressed.emit()
	t.ok(closed[0], "Voltar na primeira etapa sai do assistente")
	# sem rolagem horizontal em nenhum lugar
	t.ok(_no_hscroll(wz), "assistente sem rolagem horizontal")
	wz.apply_layout(Vector2(1411, 635), Vector4.ZERO, true)
	t.ok(wz.compact, "layout compacto aplicado")
	t.ok(loc._cycle_btn.visible and not loc._filter_box.visible, "compacto: botão de continente no lugar dos chips")
	var before := loc._row_btns.size()
	loc._cycle_btn.pressed.emit()
	t.ok(loc._row_btns.size() < before and loc._row_btns.size() > 0, "botão de continente filtra a lista")
	for i in cat.continents.size():
		loc._cycle_btn.pressed.emit()
	t.eq(loc._row_btns.size(), before, "depois de percorrer todos os continentes volta a mostrar todos")
	wz.apply_layout(Vector2(1920, 1080), Vector4.ZERO, false)
	t.ok(not loc._cycle_btn.visible and loc._filter_box.visible, "desktop: chips de continente")
	wz.free()

static func _no_hscroll(n: Node) -> bool:
	if n is ScrollContainer and (n as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		return false
	for c in n.get_children():
		if not _no_hscroll(c):
			return false
	return true
