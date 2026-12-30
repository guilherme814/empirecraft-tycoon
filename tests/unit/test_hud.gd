extends RefCounted
## HUD: estrutura (8 departamentos, 9 itens de navegação), formatação, métricas, regras de conteúdo e pureza do domínio.

static func _all_text(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(FileAccess.get_file_as_string(dir + "/" + f))
	for sub in d.get_directories():
		_all_text(dir + "/" + sub, out)

static func run(t) -> void:
	run_nav(t)
	run_hud(t)
	run_live_data(t)
	# --- exatamente 8 departamentos, ids únicos, cada um com ícone válido e seções
	var depts: Array = DepartmentModel.DEPTS
	t.eq(depts.size(), 8, "a barra inferior tem exatamente 8 departamentos")
	var seen := {}
	for d in depts:
		t.ok(not seen.has(d.id), "id único: " + d.id)
		seen[d.id] = true
		t.ok(HudIcon.KINDS.has(d.icon), "ícone existe: " + d.icon)
		t.ok((d.sections as Array).size() >= 3, "seções em " + d.id)
	var labels: Array = []
	for d in depts:
		labels.append(d.label)
	t.eq(labels, ["Sede", "Equipe", "Produtos", "Tecnologia", "Produção", "Lojas", "Mercado", "Finanças"], "ordem dos 8 departamentos")
	# --- formatação única
	t.eq(HudFormat.usd(2500000), "US$ 2,500,000", "dinheiro")
	t.eq(HudFormat.usd(-1250), "-US$ 1,250", "dinheiro negativo")
	t.eq(HudFormat.usd(0), "US$ 0", "dinheiro zero")
	t.eq(HudFormat.usd_delta_per_day(0), "US$ 0 / dia", "variação zero é neutra")
	t.eq(HudFormat.usd_delta_per_day(1500), "+US$ 1,500 / dia", "variação positiva")
	t.eq(HudFormat.pct(12.5), "12.50%", "percentual")
	t.eq(HudFormat.pct(3.0, true), "+3.00%", "percentual com sinal")
	t.eq(HudFormat.count(1234567), "1,234,567", "contagem")
	# --- escala e modo compacto
	t.near(HudMetrics.scale_for(96.0, 1080.0), 1.0, "desktop sem escala")
	var phone := HudMetrics.scale_for(440.0, 1080.0)
	t.ok(phone > 1.0 and phone <= 1.75, "celular recebe escala (%s)" % str(phone))
	t.ok(1080.0 / HudMetrics.scale_for(900.0, 1080.0) >= 560.0 - 0.5, "altura lógica nunca abaixo de 560")
	t.ok(HudMetrics.is_compact(Vector2(1411, 635)), "Xiaomi 12 escalado é compacto")
	t.ok(not HudMetrics.is_compact(Vector2(1920, 1080)), "desktop não é compacto")
	t.ok(HudMetrics.is_compact(Vector2(1000, 900)), "largura estreita é compacta")
	t.eq(HudMetrics.safe_insets(Rect2i(0, 0, 0, 0), Vector2i(2400, 1080), 1.0), Vector4.ZERO, "sem área segura, sem margem")
	var ins := HudMetrics.safe_insets(Rect2i(80, 0, 2240, 1080), Vector2i(2400, 1080), 0.5)
	t.near(ins.x, 40.0, "margem esquerda do entalhe")
	t.near(ins.z, 40.0, "margem direita")
	# --- conteúdo honesto: sem dados inventados
	var st := CompanyState.new()
	var world := {"seats_total": 48, "seats_occupied": 5}
	t.eq(st.stock_price, -1.0, "sem cotação de ações no início")
	for d in depts:
		var rows := DepartmentModel.summary_rows(d.id, st, world)
		t.ok(rows is Array, "resumo de " + d.id)
		for i in (d.sections as Array).size():
			var c := DepartmentModel.section_content(d.id, i, st, world)
			t.ok(c.has("rows") and c.has("note"), "conteúdo %s/%d tem linhas e nota" % [d.id, i])
			var blob := str(c)
			for banned in ["FPS", "Objetivo", "Conquista", "triângulo"]:
				t.ok(not blob.contains(banned), "%s/%d sem '%s'" % [d.id, i, banned])
	# --- HUD normal não mostra métricas técnicas nem objetivos
	var texts: Array[String] = []
	_all_text("res://presentation/hud", texts)
	t.ok(texts.size() >= 10, "arquivos da HUD lidos")
	var tech_labels := ["\"FPS\"", "\"Objetivo Atual\"", "\"Conquistas\""]
	for body in texts:
		for lab in tech_labels:
			t.ok(not body.contains(lab), "HUD não contém rótulo " + lab)
	# --- a HUD não vaza para o domínio
	var dom: Array[String] = []
	_all_text("res://domain", dom)
	for body in dom:
		t.ok(not body.contains("HudRoot") and not body.contains("presentation/"), "domínio não conhece a HUD")


## Painéis financeiros e de mercado refletem os dados reais da campanha, sem zeros fixos.
static func run_live_data(t) -> void:
	var st := CompanyState.new()
	st.company_name = "Empresa de Teste"
	st.money = 5000
	EconomyLedger.ensure_state(st)
	EconomyLedger.post(st, "sales_revenue", 1200, "Vendas")
	EconomyLedger.post(st, "cogs", 350, "Custo")
	EconomyLedger.post(st, "payroll", 200, "Folha")
	EconomyLedger.record_units(st, 13)
	st.market_products = [{
		"id": "hud_phone", "name": "Hud Phone", "category": "smartphone", "price": 800,
		"unit_cost": 350, "quality": 82.0, "capacity": 10, "stock_on_hand": 7,
		"units_produced": 20, "units_sold_total": 13, "last_produced": 10,
		"last_production_capacity": 10, "active": true, "customer_rating": 4.4, "review_count": 13
	}]
	st.rival_companies = [{"id": "rival_a", "name": "Rival A", "strategy": "premium", "cash": 9000, "products": []}]
	st.market_report = {
		"market_share": 0.25, "market_units": 40, "player_units": 10, "lost_demand": 5,
		"by_category": {"smartphone": {"units": 40, "player_units": 10, "lost_demand": 5, "market_share": 0.25}}
	}
	var finance_revenue := DepartmentModel.section_content("financas", 1, st, {})
	var finance_expenses := DepartmentModel.section_content("financas", 2, st, {})
	var finance_profit := DepartmentModel.section_content("financas", 3, st, {})
	t.ok(str(finance_revenue.rows).contains("1,200") and str(finance_revenue.rows).contains("13"), "receitas mostra receita e unidades reais")
	t.ok(str(finance_expenses.rows).contains("350") and str(finance_expenses.rows).contains("200"), "despesas mostra custos e folha reais")
	t.ok(str(finance_profit.rows).contains("850"), "lucro bruto é calculado a partir do livro-caixa")
	var inventory := DepartmentModel.section_content("producao", 2, st, {})
	t.ok(str(inventory.rows).contains("Hud Phone") and str(inventory.rows).contains("7"), "estoque lista produto e quantidade reais")
	var rivals := DepartmentModel.section_content("mercado", 0, st, {})
	var share := DepartmentModel.section_content("mercado", 1, st, {})
	var prices := DepartmentModel.section_content("mercado", 2, st, {})
	t.ok(str(rivals.rows).contains("Rival A"), "concorrentes mostra a IA carregada")
	t.ok(str(share.rows).contains("25.00%") and str(share.rows).contains("5"), "participação e demanda perdida usam o relatório do mercado")
	t.ok(str(prices.rows).contains("Hud Phone") and str(prices.rows).contains("800"), "preços refletem o portfólio publicado")
	var portfolio := DepartmentModel.section_content("produtos", 0, st, {})
	t.ok(str(portfolio.rows).contains("Hud Phone"), "portfólio lista produtos ativos")
	var shops := DepartmentModel.section_content("lojas", 0, st, {})
	t.ok(String(shops.note).contains("lojas físicas"), "lojas ainda não implementadas são identificadas sem números fictícios")

## Navegação: hierarquia única, histórico, voltar, memória e alternância.
static func run_nav(t) -> void:
	var n := NavState.new()
	t.ok(not n.is_open and n.dept == "", "começa sem nada aberto")
	var emitted := [0]
	n.changed.connect(func() -> void: emitted[0] += 1)
	n.open_dept("equipe")
	t.ok(n.is_open and n.dept == "equipe" and n.section == 0, "abre o departamento na seção 0")
	t.eq(emitted[0], 1, "abrir emite uma mudança")
	n.open_section(2)
	n.open_section(4)
	t.eq(n.section, 4, "troca de seção")
	t.eq(n.history_size(), 2, "histórico acumula as subnavegações")
	t.ok(n.back() and n.section == 2, "voltar retorna à subcategoria anterior")
	t.ok(n.back() and n.section == 0, "voltar de novo chega à primeira")
	t.ok(not n.can_back(), "sem histórico")
	t.ok(not n.back() and not n.is_open, "voltar sem histórico fecha o painel")
	# memória: reabrir restaura a última seção do departamento
	n.open_dept("equipe")
	t.eq(n.section, 0, "após fechar na seção 0 reabre na 0")
	n.open_section(3)
	n.close()
	n.open_dept("equipe")
	t.eq(n.section, 3, "reabrir restaura a última seção vista")
	# troca de departamento zera o histórico e não duplica painéis
	n.open_section(1)
	n.open_dept("lojas")
	t.eq(n.dept, "lojas", "troca de departamento")
	t.eq(n.history_size(), 0, "troca de departamento zera o histórico")
	t.ok(n.is_open, "continua um único painel aberto")
	# alternar: tocar no ativo fecha; tocar de novo abre
	n.toggle_dept("lojas")
	t.ok(not n.is_open, "tocar no departamento ativo fecha")
	n.toggle_dept("lojas")
	t.ok(n.is_open, "tocar de novo abre")
	# atalho entre departamentos mantém o histórico para voltar
	n.jump("mercado", 5)
	t.ok(n.dept == "mercado" and n.section == 5, "atalho abre a seção pedida")
	t.ok(n.back() and n.dept == "lojas", "voltar retorna ao departamento anterior do atalho")
	# seção repetida não polui o histórico
	var h := n.history_size()
	n.open_section(n.section)
	t.eq(n.history_size(), h, "mesma seção não empilha")
	# limite do histórico
	for i in 100:
		n.open_section(i % 6 + 10 * (i % 2) + 1)
	t.ok(n.history_size() <= NavState.MAX_HISTORY, "histórico limitado")


## Integração da HUD (sem árvore de cena): exclusão mútua de painéis, voltar, seleção 3D e modo compacto.
static func run_hud(t) -> void:
	var session := ScenarioLoader.load_session()
	var h := HudRoot.new()
	h.setup(session)
	h.layout_for(Vector2(1920, 1080))
	t.ok(not h.dept_screen.visible, "nenhum painel de departamento ao iniciar")
	t.ok(not h.compact, "1920x1080 não é compacto")
	t.eq(session.state.company_name, "Minha Empresa", "marca da empresa (não o nome do jogo)")
	# o trilho lateral abre o painel; a mesma tecla de novo fecha
	h.rail.selected.emit("equipe")
	t.ok(h.dept_screen.visible and h.navstate.dept == "equipe", "trilho lateral abre Equipe")
	t.ok(h.right.visible, "informação do departamento à direita (desktop)")
	h.rail.selected.emit("equipe")
	t.ok(not h.dept_screen.visible, "tocar no ativo fecha")
	# subnavegação + voltar
	h.rail.selected.emit("produtos")
	h.dept_screen.section_requested.emit(2)
	h.dept_screen.section_requested.emit(4)
	h.dept_screen.back_requested.emit()
	t.eq(h.navstate.section, 2, "voltar retorna à subcategoria anterior")
	h.dept_screen.back_requested.emit()
	h.dept_screen.back_requested.emit()
	t.ok(not h.dept_screen.visible, "voltar sem histórico fecha o painel")
	# memória da seção
	h.rail.selected.emit("produtos")
	h.dept_screen.section_requested.emit(3)
	h.dept_screen.close_requested.emit()
	t.ok(not h.dept_screen.visible, "X fecha o painel")
	h.rail.selected.emit("produtos")
	t.eq(h.navstate.section, 3, "reabrir restaura a última seção vista")
	# um único painel por vez: configurações fecham ao abrir departamento
	h.top.settings_pressed.emit()
	t.ok(h.settings.visible, "configurações abrem")
	h.rail.selected.emit("lojas")
	t.ok(not h.settings.visible and h.dept_screen.visible and h.navstate.dept == "lojas", "departamento fecha as configurações")
	h.top.notifications_pressed.emit()
	t.ok(h.notif.visible and not h.right.visible, "avisos ocupam o lado direito e escondem a informação")
	h.notif.release_center_requested.emit()
	t.ok(h.release_center.visible and not h.notif.visible, "centro de novidades abre a partir das notificações")
	h.release_center.close_center()
	t.ok(not h.release_center.visible, "centro de novidades fecha sem alterar a sessão")
	# seleção no mundo 3D assume o lado direito e o fechar devolve a informação
	h.select_employee({"name": "Pedro", "role": "Desenvolvedor", "activity": "Trabalhando", "place": "Escritório aberto"})
	t.ok(h.ctx.visible and not h.right.visible, "inspetor substitui a informação do departamento")
	h.ctx.closed.emit()
	t.ok(not h.ctx.visible and h.right.visible, "fechar o inspetor devolve a informação")
	# atalhos do topo abrem a seção certa mantendo histórico
	h.top.chip_pressed.emit("mercado")
	t.ok(h.navstate.dept == "mercado" and h.navstate.section == 5, "indicador Ações abre Mercado > Ações da empresa")
	h.dept_screen.back_requested.emit()
	t.eq(h.navstate.dept, "lojas", "voltar do atalho retorna ao departamento anterior")
	# a câmera não é bloqueada por áreas vazias; o painel aberto é uma área bloqueada
	t.eq(h.root.mouse_filter, Control.MOUSE_FILTER_IGNORE, "raiz da HUD ignora o mouse")
	var blocked := h.blocked_rects()
	t.ok(blocked.size() >= 3, "barras e painel abertos bloqueiam a câmera")
	# modo compacto: sem painel direito e configurações fecham a gaveta
	h.layout_for(Vector2(1411, 635))
	t.ok(h.compact, "1411x635 é compacto")
	h.rail.selected.emit("equipe")
	t.ok(h.dept_screen.visible and not h.right.visible, "compacto: só a gaveta")
	h.top.settings_pressed.emit()
	t.ok(h.settings.visible and not h.dept_screen.visible, "compacto: configurações fecham a gaveta")
	# --- navegação em três níveis: sem barra inferior e sem faixa que role na horizontal
	h.layout_for(Vector2(1920, 1080))
	t.ok(h.rail != null and h.rail.buttons.size() == 8, "trilho lateral com exatamente 8 departamentos")
	t.ok(h.root.find_child("BottomDepartmentNavigation", true, false) == null, "não existe barra inferior de departamentos")
	h.rail.selected.emit("equipe")
	t.ok(_no_horizontal_scroll(h.dept_screen), "painel do departamento não tem rolagem horizontal")
	t.eq(h.dept_screen.section_buttons().size(), (DepartmentModel.dept("equipe").sections as Array).size(), "uma linha de subcategoria por seção")
	var rail_rect := h.rail.get_rect()
	var panel_rect := h.dept_screen.get_rect()
	t.ok(rail_rect.end.x <= panel_rect.position.x, "painel fica ao lado do trilho, sem sobrepor")
	for vp in [Vector2(1920, 1080), Vector2(1411, 635), Vector2(1280, 720)]:
		h.layout_for(vp)
		var bh: float = (h.rail.buttons["sede"] as Control).custom_minimum_size.y
		var ok_fit: bool = h.rail.position.y + NavigationRail.total_height(bh, h.rail.gap) <= vp.y
		t.ok(ok_fit, "trilho cabe na altura %d sem rolagem" % int(vp.y))
		for k in h.rail.buttons:
			t.ok((h.rail.buttons[k] as Control).custom_minimum_size.y >= 56.0, "botão do trilho com área de toque >= 56 (%s, %d)" % [k, int(vp.y)])
	# em qualquer tela, abrir as configurações fecha o departamento (um painel por vez)
	h.layout_for(Vector2(1920, 1080))
	h.rail.selected.emit("lojas")
	h.top.settings_pressed.emit()
	t.ok(h.settings.visible and not h.dept_screen.visible, "desktop: configurações fecham o departamento")
	h.top.settings_pressed.emit()
	t.ok(not h.settings.visible, "tocar de novo nas configurações fecha")
	# configurações com modo desenvolvedor ligado cabem na tela compacta
	h.layout_for(Vector2(1411, 635))
	h.navstate.close()
	h.top.settings_pressed.emit()
	h.settings.dev_mode = true
	h.settings.fit(635.0 - 98.0 - 12.0)
	t.ok(h.settings.get_combined_minimum_size().y <= 635.0 - 98.0, "configurações não passam da altura da tela")
	h.free()


static func _no_horizontal_scroll(n: Node) -> bool:
	if n is ScrollContainer and (n as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		return false
	for c in n.get_children():
		if not _no_horizontal_scroll(c):
			return false
	return true
