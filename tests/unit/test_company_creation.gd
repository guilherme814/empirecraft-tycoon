extends RefCounted
## Etapas 2 a 4 do assistente (identidade, capital e regras, revisão), fundação da empresa, save/continuar e rolagem por toque.

static func run(t) -> void:
	run_brand(t)
	run_options(t)
	run_founding(t)
	run_save(t)
	run_ui(t)

static func _ready_wizard(cat: CountryCatalog) -> WizardState:
	var w := WizardState.new()
	w.select_country("brasil", cat)
	w.select_region(String(cat.country("brasil").regions[0].id), cat)
	w.next(cat)
	w.set_company_name("Nova Tech")
	w.next(cat)
	return w

static func run_brand(t) -> void:
	t.eq(BrandCatalog.LOGOS.size(), 24, "24 logotipos")
	var ids := {}
	for l in BrandCatalog.LOGOS:
		t.ok(not ids.has(l.id), "logotipo %s é único" % l.id)
		ids[l.id] = true
		t.ok(LogoPainter.has_logo(String(l.id)), "logotipo %s tem desenho" % l.id)
		t.ok(BrandCatalog.category_of(String(l.id)) != "", "logotipo %s tem categoria" % l.id)
	for c in BrandCatalog.CATEGORIES:
		t.ok(BrandCatalog.logos_in(String(c.id)).size() >= 1, "categoria %s não está vazia" % c.id)
	t.eq(BrandCatalog.COLORS.size(), 10, "10 cores de marca")
	t.ok(BrandCatalog.has_color(BrandCatalog.default_color()) and BrandCatalog.has_logo(BrandCatalog.default_logo()), "padrões válidos")
	t.ok(not BrandCatalog.has_logo("nao_existe") and not BrandCatalog.has_color("nao_existe"), "ids desconhecidos são rejeitados")

static func run_options(t) -> void:
	t.eq(StartOptions.ERAS.size(), 2, "duas épocas: 2013 e 2020")
	t.eq(StartOptions.era_year("y2013"), 2013, "época 2013")
	t.eq(StartOptions.era_year("y2020"), 2020, "época 2020")
	t.eq(StartOptions.era_year("lixo"), 2020, "época inválida cai no padrão")
	var cat := WorldDataLoader.load_catalog()
	var w := WizardState.new()
	w.select_country("brasil", cat)
	w.select_region(String(cat.country("brasil").regions[0].id), cat)
	w.next(cat)
	t.eq(w.logo_id, BrandCatalog.default_logo(), "ao entrar em Identidade o logotipo já vem escolhido")
	t.ok(not w.next(cat), "sem nome da empresa não avança")
	t.ok(w.missing_text(1, cat) != "", "a dica diz o que falta")
	w.set_company_name("Nova Tech")
	w.set_slogan("x".repeat(100))
	t.eq(w.slogan.length(), WizardState.SLOGAN_MAX, "slogan é limitado")
	t.ok(w.next(cat) and w.step == 2, "avança para Capital e Regras")
	t.eq([w.capital_id, w.difficulty_id, w.era_id], ["balanced", "normal", "y2020"], "padrões de capital, dificuldade e época")
	w.set_era("y2013")
	t.eq(w.era_id, "y2013", "jogador escolhe a época")
	w.set_era("lixo")
	t.eq(w.era_id, "y2013", "época inválida é ignorada")
	t.ok(w.next(cat) and w.step == 3, "avança para a Revisão")
	t.ok(w.step_valid(WizardState.STEP_REVIEW, cat), "revisão válida com tudo escolhido")
	t.eq(WizardState.from_dict(w.to_dict()).to_dict(), w.to_dict(), "to_dict / from_dict com as novas escolhas")

static func run_founding(t) -> void:
	var cat := WorldDataLoader.load_catalog()
	var w := _ready_wizard(cat)
	w.set_capital("advanced")
	w.set_era("y2013")
	w.set_owner_name("  Luis ")
	t.eq(CompanyFounding.validate(w, cat), [] as Array[String], "assistente completo pode fundar")
	var s := CompanyFounding.create_state(w, cat)
	t.ok(s != null and s.founded, "empresa fundada")
	t.eq(s.money, StartOptions.capital_amount("advanced"), "o caixa é o capital escolhido")
	t.eq(s.employee_count(), 0, "a empresa começa só com o jogador: zero funcionários")
	t.eq(s.start_year, 2013, "a campanha começa em 2013")
	t.eq(s.date_today().x, 2013, "a data de hoje está em 2013")
	t.eq(s.owner_name, "Luis", "dono sem espaços")
	t.eq(s.company_name, "Nova Tech", "nome da empresa")
	t.ok(s.notifications.size() == 1, "uma notificação de boas-vindas")
	w.set_era("y2020")
	t.eq(CompanyFounding.create_state(w, cat).start_year, 2020, "época 2020")
	var empty := WizardState.new()
	t.ok(CompanyFounding.create_state(empty, cat) == null, "assistente incompleto não funda")
	t.ok(CompanyFounding.validate(empty, cat).size() >= 3, "lista o que falta")

static func run_save(t) -> void:
	var cat := WorldDataLoader.load_catalog()
	var w := _ready_wizard(cat)
	w.set_era("y2013")
	var s := CompanyFounding.create_state(w, cat)
	s.money = 123456
	for i in 10:
		s.advance_day()
	var pack := CompanyFounding.to_save(s, cat)
	var back := CompanyFounding.state_from_save(pack.data)
	t.ok(back != null, "save válido volta como estado")
	t.eq([back.money, back.day_index, back.company_name, back.era_id, back.start_year], [123456, 10, "Nova Tech", "y2013", 2013], "dados do save voltam iguais")
	t.eq(back.employee_count(), 0, "o save não inventa funcionários")
	var bad: Dictionary = (pack.data as Dictionary).duplicate(true)
	bad["version"] = 99
	t.ok(CompanyFounding.state_from_save(bad) == null, "versão futura é recusada")
	bad = (pack.data as Dictionary).duplicate(true)
	bad["company_name"] = ""
	t.ok(CompanyFounding.state_from_save(bad) == null, "nome inválido é recusado")
	bad = (pack.data as Dictionary).duplicate(true)
	bad["era_id"] = "lixo"
	t.eq(CompanyFounding.state_from_save(bad).start_year, 2020, "época inválida no save cai no padrão")
	# gravar e reabrir de verdade, em pasta temporária
	var dir := "user://tests_creation_%d" % (randi() % 1000000)
	var mgr := SaveManager.new(dir)
	var gs := GameSession.new()
	gs.state = s
	var r := SessionStore.save(gs, cat, mgr)
	t.ok(bool(r.ok) and String(r.slot) != "", "gravou: " + String(r.error))
	var l := SessionStore.load_slot(String(r.slot), mgr)
	t.ok(bool(l.ok), "reabriu: " + String(l.error))
	t.eq((l.session as GameSession).state.money, 123456, "o caixa voltou do disco")
	t.eq(mgr.list().size(), 1, "um save na lista")
	t.ok(not bool(SessionStore.load_slot("nao_existe", mgr).ok), "slot inexistente falha com mensagem")
	mgr.delete(String(r.slot))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))

static func _all_touch_scroll(n: Node, out: Array) -> void:
	if n is ScrollContainer:
		var sc := n as ScrollContainer
		out.append(sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER)
	for c in n.get_children():
		_all_touch_scroll(c, out)

static func run_ui(t) -> void:
	var cat := WorldDataLoader.load_catalog()
	var wz := NewCompanyWizard.new()
	wz.setup(cat)
	wz.apply_layout(Vector2(1920, 1080), Vector4.ZERO, false)
	var found := [0]
	wz.found_requested.connect(func() -> void: found[0] += 1)
	var loc: WizardStepLocation = wz._location
	loc._row_btns["brasil"].pressed.emit()
	var flow := loc.find_child("Regioes", true, false)
	if flow != null:
		(flow.get_child(0) as HudButton).pressed.emit()
	wz.next_btn.pressed.emit()
	t.eq(wz.state.step, 1, "abre a Identidade")
	var idv: WizardStepIdentity = wz._identity
	t.ok(wz.next_btn.disabled, "sem nome da empresa o botão fica desativado")
	var le := idv.find_child("Empresa", true, false) as LineEdit
	t.ok(le != null, "campo do nome da empresa")
	le.text = "Nova Tech"
	le.text_changed.emit("Nova Tech")
	t.ok(not wz.next_btn.disabled, "com nome, logotipo e cor o botão libera")
	t.ok(idv.find_child("Previa", true, false) != null, "prévia da marca")
	wz.next_btn.pressed.emit()
	var cv: WizardStepCapital = wz._capital
	t.eq(cv._era_btns.size(), 2, "dois cartões de época")
	t.ok((cv._era_btns["y2020"] as HudButton).active, "2020 vem selecionada")
	(cv._era_btns["y2013"] as HudButton).pressed.emit()
	t.ok((cv._era_btns["y2013"] as HudButton).active and not (cv._era_btns["y2020"] as HudButton).active, "trocar de época marca o cartão")
	t.ok(cv._era_techs.text.contains("2013") and cv._era_techs.text.contains("disponíveis"), "mostra quantas tecnologias a época libera")
	t.ok(cv.find_child("Indicadores", true, false) != null, "regras da região aparecem")
	wz.next_btn.pressed.emit()
	t.eq(wz.state.step, 3, "abre a Revisão")
	t.ok(wz.next_btn.caption.contains("Fundar"), "último passo diz Fundar empresa")
	wz.next_btn.pressed.emit()
	t.eq(found[0], 1, "Fundar empresa emite o pedido de fundação")
	var flags := []
	_all_touch_scroll(wz, flags)
	t.ok(flags.size() >= 4 and not flags.has(false), "toda rolagem do assistente é só por toque (sem barras)")
	wz.free()
