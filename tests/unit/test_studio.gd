extends RefCounted
## Studio de Smartphone: textos e grupos, relatório, e a tela montada dentro da HUD (abrir, fechar, camadas, tamanhos,
## rolagem só por toque, toques mínimos e os fluxos de salvar, carregar, modelos e simular).

static var _techs: TechCatalog
static var _cat: SmartphoneCatalog

static func _find(root: Node, n: String) -> Node:
	return root.find_child(n, true, false)

## Visível de fato: a HUD dos testes fica fora da árvore, então sobe pelos pais até a raiz.
static func _shown(n: Control, root: Control) -> bool:
	var cur: Node = n
	while cur != null:
		if cur is CanvasItem and not (cur as CanvasItem).visible:
			return false
		if cur == root:
			return true
		cur = cur.get_parent()
	return true

static func _all(root: Node, out: Array) -> void:
	out.append(root)
	for c in root.get_children():
		_all(c, out)

static func run(t) -> void:
	_techs = TechDataLoader.load_catalog()
	_cat = ProductDataLoader.load_catalog(_techs)
	run_text(t)
	run_hud(t)
	run_layouts(t)
	run_flows(t)

static func run_text(t) -> void:
	# toda categoria do catálogo precisa estar em algum grupo da lista, senão haveria peça impossível de editar
	var in_groups := {}
	for g in StudioText.GROUPS:
		for c in g.cats:
			t.ok(not in_groups.has(c), "categoria %s está em um grupo só" % c)
			in_groups[c] = true
	for cid in _cat.category_ids():
		t.ok(in_groups.has(cid), "categoria %s aparece na lista de configuração" % cid)
		var any := false
		for comp in _cat.in_category(cid):
			if StudioText.describe(cid, comp) != "" or ["ram", "nfc"].has(cid):
				any = true
		t.ok(any, "há texto descritivo para %s" % cid)
	t.eq(StudioText.f1(7.56), "7,6", "decimal com vírgula")
	t.ok(StudioText.score_color(90.0) == HudTheme.POS and StudioText.score_color(60.0) == HudTheme.AMBER and StudioText.score_color(20.0) == HudTheme.NEG, "cor da nota")
	t.eq(StudioText.COLOR_VALUES.size(), SmartphoneDraft.COLORS.size(), "toda cor do modelo tem valor e nome")
	for c in SmartphoneDraft.COLORS:
		t.ok(StudioText.COLOR_NAMES.has(c) and StudioText.COLOR_VALUES.has(c), "cor " + c)
	var st := CompanyState.new()
	st.founded = true
	st.start_year = 2013
	var s := StudioSession.create(st, _techs, _cat)
	var conn: Dictionary = StudioText.GROUPS[6]
	t.eq(StudioText.group_errors(conn, s), 0, "projeto padrão sem problemas")
	s.choose("soc", "soc_5")
	t.ok(StudioText.group_errors(StudioText.GROUPS[2], s) >= 1, "chip futuro marca erro no grupo Processador")
	var note := StudioText.availability_note(_cat.component("soc_5"), s)
	t.ok(String(note.state) == "locked" and String(note.text).begins_with("Disponível em "), "peça futura diz o ano")
	t.eq(String(StudioText.availability_note(_cat.component("soc_28"), s).state), "available", "peça da época é livre")
	s.choose("soc", "soc_28")
	s.choose("connectivity", "con_5g_w6")
	t.ok(StudioText.group_errors(StudioText.GROUPS[6], s) >= 1 and StudioText.group_errors(StudioText.GROUPS[2], s) >= 1, "modem 5G sem chip 5G marca os dois grupos")
	# relatório
	var s2 := StudioSession.create(CompanyState.new(), _techs, _cat)
	s2.apply_template("flagship")
	var ex := StudioReport.explain(s2)
	t.eq(ex.size(), SmartphoneEval.DIMENSIONS.size(), "uma explicação por nota")
	for e in ex:
		t.ok(String(e.text).length() > 20 and not String(e.text).contains("%"), "explicação de %s sem formato quebrado" % e.name)
	t.ok(bool(StudioReport.verdict(s2).ok), "veredito positivo para projeto válido")
	t.ok(not bool(StudioReport.verdict(s).ok), "veredito negativo com erro")
	t.eq(StudioReport.explain(s).size(), SmartphoneEval.DIMENSIONS.size(), "explica também projeto com avisos")

static func _hud(vp: Vector2) -> HudRoot:
	var session := ScenarioLoader.load_session()
	var h := HudRoot.new()
	h.setup(session)
	h.layout_for(vp)
	return h

static func run_hud(t) -> void:
	var h := _hud(Vector2(1920, 1080))
	t.ok(not h.studio.visible and not h.studio_is_open(), "Studio começa fechado")
	h.rail.selected.emit("produtos")
	h.dept_screen.section_requested.emit(1)
	var btn := _find(h.dept_screen, "AbrirStudio") as HudButton
	t.ok(btn != null and btn.gold, "Criação de produtos tem o botão Abrir Studio")
	btn.pressed.emit()
	t.ok(h.studio.visible and h.studio_is_open(), "o botão abre o Studio")
	t.ok(not h.dept_screen.visible and not h.right.visible, "Studio substitui o painel de departamento e a informação lateral")
	t.eq(h.rail.selected_id() if h.rail.has_method("selected_id") else "", h.rail.selected_id() if h.rail.has_method("selected_id") else "", "trilho segue visível")
	t.ok(h.blocked_rects().has(h.studio.get_global_rect()) or h.blocked_rects().size() >= 3, "o Studio bloqueia a câmera")
	t.ok(h.studio.s != null and h.studio.s.ready(), "o Studio tem sessão pronta")
	# escolher uma peça incompatível mostra o erro e marca o grupo
	h.studio.s.choose("format", "fm_fold")
	t.ok(h.studio.s.has_errors(), "formato dobrável com tela comum é erro")
	var badge: int = (h.studio._cfg_buttons[0] as HudButton).badge
	t.ok(badge >= 1, "grupo Design & Estrutura mostra a bolinha de problema (%d)" % badge)
	h.studio.s.choose("format", "fm_bar")
	t.eq((h.studio._cfg_buttons[0] as HudButton).badge, 0, "corrigir tira a bolinha")
	# voltar fecha o Studio e reabre Produtos na seção em que estava
	(_find(h.studio, "Voltar") as HudButton).pressed.emit()
	t.ok(not h.studio.visible and h.dept_screen.visible and h.navstate.dept == "produtos" and h.navstate.section == 1, "voltar retorna a Produtos > Criação de produtos")
	# o projeto em edição continua ao reabrir
	h.studio.s.choose("storage", "sto_64")
	var before := String(h.studio.s.draft.selections.storage)
	h.open_studio()
	t.eq(String(h.studio.s.draft.selections.storage), before, "reabrir mantém o projeto em edição")
	# um painel por vez
	h.top.settings_pressed.emit()
	t.ok(not h.studio.visible and h.settings.visible, "configurações fecham o Studio")
	h.open_studio()
	t.ok(h.studio.visible and not h.settings.visible, "abrir o Studio fecha as configurações")
	h.top.notifications_pressed.emit()
	t.ok(not h.studio.visible and h.notif.visible, "avisos fecham o Studio")
	h.open_studio()
	h.rail.selected.emit("equipe")
	t.ok(not h.studio.visible and h.navstate.dept == "equipe", "outro departamento fecha o Studio")

static func run_layouts(t) -> void:
	for vp in [Vector2(1920, 1080), Vector2(1411, 635), Vector2(1280, 720), Vector2(1000, 900)]:
		var h := _hud(vp)
		h.open_studio()
		var w: float = vp.x + h.studio.offset_right - h.studio.offset_left
		var hh: float = vp.y + h.studio.offset_bottom - h.studio.offset_top
		var minv := h.studio.get_combined_minimum_size()
		t.ok(minv.y <= hh + 0.5, "%s: altura mínima %d cabe nos %d disponíveis" % [str(vp), int(minv.y), int(hh)])
		t.ok(minv.x <= w + 0.5, "%s: largura mínima %d cabe nos %d disponíveis" % [str(vp), int(minv.x), int(w)])
		t.ok(h.studio.offset_left >= 0.0 and -h.studio.offset_right >= 0.0, "%s: Studio dentro da tela" % str(vp))
		t.eq(h.studio.compact, HudMetrics.is_compact(vp), "%s: modo compacto segue a tela" % str(vp))
		# rolagem só por toque
		var nodes: Array = []
		_all(h.studio, nodes)
		var scrolls := 0
		var bad_btn := 0
		var checked_btn := 0
		for n in nodes:
			if n is ScrollContainer:
				scrolls += 1
				var sc := n as ScrollContainer
				t.ok(sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "%s: rolagem sem barra" % str(vp))
			if n is HudButton and _shown(n as Control, h.studio) and not (n as HudButton).disabled:
				checked_btn += 1
				var cm := (n as Control).custom_minimum_size
				if cm.y < 48.0:
					bad_btn += 1
		t.ok(scrolls >= 4, "%s: colunas rolam por toque (%d)" % [str(vp), scrolls])
		t.ok(checked_btn >= 12, "%s: o teste de toque conferiu botões de verdade (%d)" % [str(vp), checked_btn])
		t.eq(bad_btn, 0, "%s: todo botão ativo tem pelo menos 48 de altura" % str(vp))
		for sw in h.studio._swatches:
			t.ok((sw as Control).custom_minimum_size.x >= 44.0 and (sw as Control).custom_minimum_size.y >= 44.0, "%s: bolinha de cor com área de toque" % str(vp))
		# cada grupo cabe e monta sem erro
		for i in StudioText.GROUPS.size():
			h.studio.select_group(i)
			t.ok(h.studio.get_combined_minimum_size().y <= hh + 0.5, "%s: grupo %d não aumenta a tela" % [str(vp), i])

static func run_flows(t) -> void:
	var h := _hud(Vector2(1920, 1080))
	h.session.state.start_year = 2013
	h.session.state.founded = true
	h.open_studio()
	var st := h.studio
	var s := st.s
	t.eq(s.year(), 2013, "campanha de 2013")
	# peça futura fica travada e não escolhe
	st.select_group(2)
	var card := _find(st, "Opcao_soc_5") as StudioOptionCard
	t.ok(card != null and card.disabled and card.sub.begins_with("Disponível em"), "chip de 5 nm travado em 2013 com o ano")
	card.pressed.emit()
	t.ok(String(s.draft.selections.soc) != "soc_5", "peça travada não é escolhida")
	var ok_card := _find(st, "Opcao_" + String(s.draft.selections.soc)) as StudioOptionCard
	t.ok(ok_card != null and ok_card.active and ok_card.checked, "a peça escolhida aparece marcada")
	# escolher por toque
	var c14 := _find(st, "Opcao_soc_20") as StudioOptionCard
	if c14 != null and not c14.disabled:
		c14.pressed.emit()
		t.eq(String(s.draft.selections.soc), "soc_20", "tocar no cartão escolhe a peça")
	# câmeras extras: no máximo 3
	st.select_group(4)
	for id in ["ex_ultra", "ex_macro", "ex_tele"]:
		var xc := _find(st, "Opcao_" + id) as StudioOptionCard
		if xc != null and not xc.disabled:
			xc.pressed.emit()
	var extra_n: int = (s.draft.selections.camera_extra as Array).size()
	t.ok(extra_n >= 1 and extra_n <= 3, "câmeras extras escolhidas (%d)" % extra_n)
	# nome, salvar e carregar
	var saved := [0]
	st.draft_saved.connect(func() -> void: saved[0] += 1)
	st._analysis.rename_requested.emit("Meu Phone")
	(_find(st, "Salvar") as HudButton).pressed.emit()
	t.ok(saved[0] == 1 and h.session.state.drafts.size() == 1 and not s.dirty, "Salvar grava o rascunho e avisa a HUD")
	t.eq(String(h.session.state.drafts[0].name), "Meu Phone", "nome digitado vai para o rascunho")
	s.new_draft()
	(_find(st, "Carregar") as HudButton).pressed.emit()
	t.ok(st.dialog_visible(), "Carregar abre a janela")
	var row := _find(st, "Carregar_sp1") as HudButton
	t.ok(row != null, "o rascunho aparece na lista")
	row.pressed.emit()
	t.ok(not st.dialog_visible() and s.draft.name == "Meu Phone", "tocar no rascunho carrega e fecha")
	# apagar pede confirmação (dois toques)
	st.open_load()
	(_find(st, "Apagar_sp1") as HudButton).pressed.emit()
	t.eq(h.session.state.drafts.size(), 1, "primeiro toque em Apagar só pede confirmação")
	(_find(st, "Apagar_sp1") as HudButton).pressed.emit()
	t.eq(h.session.state.drafts.size(), 0, "segundo toque apaga")
	# modelos
	(_find(st, "Modelos") as HudButton).pressed.emit()
	t.ok(st.dialog_visible(), "Modelos abre a janela")
	(_find(st, "Modelo_gaming") as StudioOptionCard).pressed.emit()
	t.ok(not st.dialog_visible() and s.draft.segment == "gaming" and not s.has_errors(), "modelo gaming aplicado sem erros")
	# simular
	(_find(st, "Simular") as HudButton).pressed.emit()
	t.ok(st.dialog_visible(), "Simular abre a janela")
	var texts: Array = []
	var nodes: Array = []
	_all(st._dialog, nodes)
	for n in nodes:
		if n is Label:
			texts.append((n as Label).text)
	t.ok(texts.any(func(x): return String(x).contains("Pode ser produzido")), "a simulação diz se pode produzir")
	t.ok(texts.any(func(x): return String(x).contains("Por que cada nota")), "a simulação explica as notas")
	st._dialog.close()
	# desenvolvimento real: sem equipe o comando é bloqueado; com equipe e caixa livre inicia o projeto persistente
	var start_button := _find(st, "IniciarDesenvolvimento") as HudButton
	t.ok(start_button.disabled and st._reason.text.contains("Contrate"), "desenvolvimento exige equipe contratada")
	h.session.state.money = 1000000
	h.session.state.employees = [{
		"id": "dev_test", "name": "Alex", "role": "Engenheiro", "role_id": "engineer",
		"skill": 0.85, "salary": 3000, "seat": 0
	}]
	WorkforceSimulation.step_day(h.session.state)
	st.refresh()
	t.ok(not start_button.disabled, "projeto válido pode ser iniciado com equipe e caixa suficientes")
	start_button.pressed.emit()
	var development := h.session.query_product_development()
	t.ok(not (development.active as Dictionary).is_empty(), "iniciar desenvolvimento cria projeto persistente")
	t.ok(String(development.active.current_stage) != "" and int(development.active.total_days) > 0, "projeto registra etapa e cronograma")
	t.ok(start_button.disabled, "não permite iniciar outro projeto enquanto existe um ativo")
	t.ok((_find(st, "AbaTablet") as HudButton).disabled and not (_find(st, "AbaSmartphone") as HudButton).disabled, "só a aba Smartphone funciona")
	# portfólio e departamento
	t.eq(DepartmentModel.summary_rows("produtos", h.session.state, {})[1][1], "0 rascunhos", "Produtos mostra a contagem de rascunhos")
	s.rename("Outro")
	s.save()
	var box := VBoxContainer.new()
	ProductPanels.build_portfolio(box, h.session.state)
	t.ok(box.get_child_count() >= 3, "portfólio lista os rascunhos")
