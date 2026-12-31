class_name DepartmentModel
extends RefCounted
## Departamentos da HUD. Exibe dados reais do CompanyState e identifica claramente sistemas ainda não implementados.

const DEPTS := [
	{"id": "sede", "label": "Sede", "nav": "Sedes", "icon": "building",
		"sections": ["Administração", "Níveis e capacidade", "Setores", "Melhorias", "Expansão", "Seleção de edifícios"],
		"missing": "O modo construção ainda não permite posicionar, ampliar ou demolir edifícios."},
	{"id": "equipe", "label": "Equipe", "nav": "Equipe", "icon": "people",
		"sections": ["Funcionários", "Contratação e demissão", "RH", "Salários e aumentos", "Férias", "Satisfação", "Produtividade", "Departamentos e cargos"],
		"missing": "Os dados de RH desta seção ainda não estão disponíveis."},
	{"id": "produtos", "label": "Produtos", "nav": "Produtos", "icon": "cube",
		"sections": ["Portfólio", "Criação de produtos", "Desenvolvimento", "Especificações", "Custos", "Qualidade", "Lançamentos"],
		"missing": "O Studio desenvolve smartphones; outras categorias ainda não estão disponíveis."},
	{"id": "tecnologia", "label": "Tecnologia", "nav": "Tecnologia", "icon": "flask",
		"sections": ["Pesquisa e desenvolvimento", "Árvore tecnológica", "Projetos", "Laboratórios", "Especializações", "Progresso científico"],
		"missing": "Apenas a pesquisa de tecnologia e os pré-requisitos atuais estão implementados."},
	{"id": "producao", "label": "Produção", "nav": "Produção", "icon": "factory",
		"sections": ["Linhas de produção", "Capacidade", "Estoque", "Componentes", "Eficiência", "Controle de qualidade"],
		"missing": "Fábricas físicas, linhas configuráveis e compras de componentes ainda não existem."},
	{"id": "lojas", "label": "Lojas", "nav": "Lojas", "icon": "store",
		"sections": ["Filiais", "Localização", "Funcionários", "Vendas", "Estoque", "Expansão"],
		"missing": "A rede de lojas físicas ainda não foi implementada."},
	{"id": "mercado", "label": "Mercado", "nav": "Mercado", "icon": "globe",
		"sections": ["Concorrentes", "Participação de mercado", "Preços", "Demanda", "Reputação", "Ações da empresa"],
		"missing": "Os indicadores de mercado ainda não foram calculados nesta campanha."},
	{"id": "financas", "label": "Finanças", "nav": "Finanças", "icon": "coins",
		"sections": ["Caixa", "Receitas", "Despesas", "Lucro", "Investimentos", "Empréstimos", "Relatórios financeiros"],
		"missing": "O sistema de crédito e empréstimos ainda não existe."},
]

static func dept(id: String) -> Dictionary:
	for d in DEPTS:
		if String(d.id) == id:
			return d
	return {}

static func ids() -> Array[String]:
	var out: Array[String] = []
	for d in DEPTS:
		out.append(String(d.id))
	return out

static func _active_products(st: CompanyState) -> Array:
	var out: Array = []
	for product in st.market_products:
		if bool(product.get("active", true)):
			out.append(product)
	return out

static func _money(value: int) -> String:
	return MoneyText.usd(value)

static func _product_label(product: Dictionary) -> String:
	return "%s · %s" % [String(product.get("name", "Produto")), _money(int(product.get("price", 0)))]

static func summary_rows(id: String, st: CompanyState, world: Dictionary) -> Array:
	var seats := int(world.get("seats_total", 0))
	var products := _active_products(st)
	match id:
		"sede":
			return [["Visão geral", "", 0], ["Setores", str((world.get("sectors", []) as Array).size()), 2],
				["Funcionários", HudFormat.count(st.employee_count()), 0], ["Capacidade", "%d postos" % seats, 1], ["Melhorias", "", 3]]
		"equipe":
			return [["Funcionários", HudFormat.count(st.employee_count()), 0], ["Folha mensal", _money(HrRules.monthly_payroll(st)), 0],
				["Contratação e demissão", "", 1], ["RH", "", 2], ["Departamentos e cargos", "", 7]]
		"produtos":
			return [["Produtos ativos", str(products.size()), 0], ["Criação de produtos", "%d rascunhos" % st.drafts.size(), 1], ["Lançamentos", "", 6]]
		"tecnologia":
			return [["Pesquisa e desenvolvimento", "%d ativas" % st.research_count, 0], ["Árvore tecnológica", "", 1], ["Laboratórios", "", 3]]
		"producao":
			var stock := 0
			for p in products:
				stock += int(p.get("stock_on_hand", 0))
			return [["Produtos fabricados", str(products.size()), 0], ["Estoque disponível", str(stock), 2], ["Eficiência da equipe", "%d%%" % int(round(WorkforceSimulation.production_factor(st) * 100.0)), 4]]
		"lojas":
			return [["Filiais", "Não implementadas", 0], ["Vendas", "Ver Mercado", 3]]
		"mercado":
			return [["Concorrentes", str(st.rival_companies.size()), 0],
				["Participação de mercado", HudFormat.pct(float(st.market_report.get("market_share", 0.0)) * 100.0), 1],
				["Ações da empresa", "Sem cotação" if st.stock_price < 0.0 else "US$ %.2f" % st.stock_price, 5]]
		"financas":
			var m := FinanceModel.metrics(st)
			return [["Caixa", _money(int(m.cash)), 0], ["Receitas", _money(int(m.revenue_mtd)), 1],
				["Despesas", _money(int(m.expenses_mtd)), 2], ["Lucro líquido", _money(int(m.net_profit_mtd)), 3]]
	return []

static func section_content(id: String, idx: int, st: CompanyState, world: Dictionary) -> Dictionary:
	var rows: Array = []
	var note := String(dept(id).get("missing", ""))
	var seats := int(world.get("seats_total", 0))
	var seated := int(world.get("seats_occupied", st.employee_count()))
	var products := _active_products(st)
	match id:
		"sede":
			if idx == 0:
				rows = [["Nome", st.company_name], ["Nível", str(st.hq_level)], ["Edifícios", "1 (sede demonstrativa)"], ["Postos de trabalho", str(seats)]]
				note = ""
			elif idx == 1:
				rows = [["Nível", str(st.hq_level)], ["Postos de trabalho", str(seats)], ["Postos ocupados", str(seated)], ["Postos livres", str(maxi(0, seats - seated))]]
				note = "O limite de postos vem da sede demonstrativa; melhorias de construção ainda não estão ativas."
			elif idx == 2:
				for sector in world.get("sectors", []):
					rows.append([String(sector), "Ativo"])
				note = "Setores visuais da sede; ainda não há salas construíveis."
		"equipe":
			if idx == 0:
				for employee in st.employees:
					rows.append([String(employee.get("name", "Funcionário")), String(employee.get("role", "Equipe"))])
				note = "Nenhum funcionário contratado." if rows.is_empty() else ""
			elif idx == 2 or idx == 5 or idx == 6:
				var wf := WorkforceSimulation.report(st)
				var shifts: Dictionary = wf.get("shift_distribution", {})
				var scales: Dictionary = wf.get("schedule_distribution", {})
				if idx == 2:
					rows = [["Funcionários contratados", str(wf.employees)],
						["Escalados hoje", str(wf.scheduled_today)],
						["Presentes hoje", str(wf.attendance_today)],
						["Horas realizadas hoje", "%d h" % int(wf.hours_worked_today)],
						["Horas semanais médias", "%.1f h" % float(wf.average_weekly_hours)],
						["Em férias", str(wf.on_vacation)]]
					for schedule_id in WorkSchedule.SCHEDULE_ORDER:
						rows.append(["Escala %s" % WorkSchedule.schedule_name(schedule_id), str(scales.get(schedule_id, 0))])
				elif idx == 5:
					rows = [["Satisfação média", "%d%%" % int(round(float(wf.average_satisfaction) * 100.0))],
						["Fadiga média", "%d%%" % int(round(float(wf.average_fatigue) * 100.0))],
						["Em férias", str(wf.on_vacation)],
						["Horas semanais médias", "%.1f h" % float(wf.average_weekly_hours)]]
				else:
					rows = [["Produtividade média hoje", "%.2f" % float(wf.productivity_today)],
						["Eficiência na produção", "%d%%" % int(round(float(wf.production_factor) * 100.0))],
						["Horas realizadas hoje", "%d h" % int(wf.hours_worked_today)]]
					for shift_id in WorkSchedule.SHIFT_ORDER:
						rows.append(["Turno %s" % WorkSchedule.shift_name(shift_id), "%d presentes" % int(wf.shift_attendance.get(shift_id, 0))])
				note = "As escolhas de jornada afetam presença, fadiga, satisfação, produtividade e folha de pagamento."
		"produtos":
			if idx == 0:
				for product in products:
					rows.append([_product_label(product), "Estoque %d · vendidos %d" % [
						int(product.get("stock_on_hand", 0)), int(product.get("units_sold_total", product.get("lifetime_units", 0))) ]])
				rows.append(["Rascunhos salvos", str(st.drafts.size())])
				note = "Nenhum produto publicado no mercado." if products.is_empty() else "O portfólio e o estoque são atualizados automaticamente após o lançamento."
			elif idx == 2:
				var development := ProductDevelopmentSimulation.report(st)
				var active: Dictionary = development.get("active", {})
				if not active.is_empty():
					rows = [["Produto", String(active.get("name", "Projeto"))],
						["Etapa atual", String(active.get("current_stage", "Desenvolvimento"))],
						["Progresso", "%d%%" % int(round(float(active.get("progress", 0.0)) * 100.0))],
						["Dias úteis restantes", str(active.get("remaining_days", 0))],
						["P&D já pago", _money(int(active.get("cost_paid", 0)))],
						["P&D restante", _money(int(active.get("remaining_cost", 0)))],
						["Status", String(active.get("status", "active"))]]
					var last_error := String(active.get("last_error", ""))
					note = last_error if last_error != "" else "O projeto avança em dias produtivos, desde que exista caixa livre."
				else:
					var completed: Dictionary = development.get("last_completed", {})
					if completed.is_empty():
						note = "Abra o Studio em Produtos > Criação de produtos para configurar e iniciar um smartphone."
					else:
						rows = [["Último projeto", String(completed.get("name", "Produto"))],
							["Resultado", String(completed.get("status", ""))],
							["Custo registrado", _money(int(completed.get("total_cost", 0)))]]
						note = "O progresso e o resultado do projeto são salvos junto com a campanha."
			elif idx == 6:
				var completed: Dictionary = ProductDevelopmentSimulation.report(st).get("last_completed", {})
				if String(completed.get("status", "")) == "released":
					rows = [["Produto", String(completed.get("name", ""))],
						["ID", String(completed.get("product_id", ""))],
						["Dia do lançamento", str(completed.get("completed_day", 0))],
						["Investimento de P&D", _money(int(completed.get("total_cost", 0)))]]
					note = "O produto foi incorporado ao portfólio e participa do mercado."
				else:
					note = "Nenhum lançamento concluído nesta campanha."
			elif idx == 3 or idx == 4 or idx == 5:
				for product in products:
					rows.append([String(product.get("name", "Produto")), "Qualidade %.0f · custo %s · preço %s" % [
						float(product.get("quality", 0.0)), _money(int(product.get("unit_cost", 0))), _money(int(product.get("price", 0)))]])
				note = "As informações detalhadas aparecem após publicar um produto." if rows.is_empty() else ""
		"tecnologia":
			if idx == 0:
				rows = [["Pesquisas em andamento", str(st.research_count)], ["Fila de P&D", str(st.research_queue.size())]]
				if not st.research_active.is_empty():
					rows.append(["Projeto atual", String(st.research_active.get("name", "Pesquisa"))])
					rows.append(["Progresso", "%d%%" % int(round(float(st.research_active.get("progress", 0.0)) * 100.0))])
				note = ""
			elif idx == 1:
				var tc := TechDataLoader.load_catalog()
				if tc.is_valid():
					var year := st.date_today().x
					var efficiency := float(ResearchEfficiency.from_state(st).total)
					rows = [["Ano atual", str(year)], ["Eficiência de pesquisa", "%d%%" % int(round(efficiency * 100.0))],
						["Antecipação possível", "%d ano(s)" % TechAvailability.early_reach(efficiency)]]
					for category in tc.categories:
						var counts := tc.counts(year, efficiency, String(category.id))
						var desc := "%d disponíveis · %d antecipáveis · %d futuras" % [int(counts.available), int(counts.early), int(counts.locked)]
						rows.append([String(category.label), desc])
					note = "A disponibilidade depende da época e da eficiência da equipe."
				else:
					note = "Catálogo de tecnologias indisponível."
		"producao":
			if idx == 0:
				var capacity := 0
				var produced := 0
				for p in products:
					capacity += int(p.get("last_production_capacity", InventorySimulation.production_capacity(p)))
					produced += int(p.get("units_produced", 0))
				rows = [["SKUs ativos", str(products.size())], ["Capacidade efetiva hoje", str(capacity)],
					["Unidades fabricadas acumuladas", str(produced)]]
				note = "Isto representa produção agregada por produto, não linhas de fábrica físicas." if not products.is_empty() else "Nenhum produto ativo."
			elif idx == 1:
				rows = [["Equipe", str(st.employee_count())], ["Eficiência estimada", "%d%%" % int(round(WorkforceSimulation.production_factor(st) * 100.0))]]
				var total_capacity := 0
				for p in products:
					total_capacity += InventorySimulation.production_capacity(p)
				rows.append(["Capacidade nominal dos SKUs", str(total_capacity)])
				note = "Férias, presença, habilidade e fadiga alteram a capacidade efetiva. Fábricas configuráveis ainda não existem."
			elif idx == 2:
				var stock_total := 0
				for p in products:
					var stock := int(p.get("stock_on_hand", 0))
					stock_total += stock
					rows.append([String(p.get("name", "Produto")), "%d unidades em estoque" % stock])
				rows.push_front(["Estoque total", str(stock_total)])
				note = "Estoque de produtos acabados; matérias-primas, fornecedores e logística ainda não estão simulados."
			elif idx == 4:
				rows = [["Eficiência da equipe", "%d%%" % int(round(WorkforceSimulation.production_factor(st) * 100.0))]]
				var wf := WorkforceSimulation.report(st)
				rows.append(["Presença hoje", str(wf.attendance_today)])
				rows.append(["Fadiga média", "%d%%" % int(round(float(wf.average_fatigue) * 100.0))])
				note = ""
		"mercado":
			if idx == 0:
				for rival in st.rival_companies:
					rows.append([String(rival.get("name", "Concorrente")), "%s · %s" % [
						String(rival.get("strategy", "balanced")), _money(int(rival.get("cash", 0)))]])
				note = "Concorrentes fictícios controlados por IA. A simulação usa decisões determinísticas." if not rows.is_empty() else "Ainda não há concorrentes carregados."
			elif idx == 1:
				rows = [["Participação total", HudFormat.pct(float(st.market_report.get("market_share", 0.0)) * 100.0)],
					["Unidades do mercado", str(st.market_report.get("market_units", 0))],
					["Unidades da empresa", str(st.market_report.get("player_units", 0))],
					["Demanda perdida", str(st.market_report.get("lost_demand", 0))]]
				var by_category: Dictionary = st.market_report.get("by_category", {})
				for category_id in by_category:
					var cat: Dictionary = by_category[category_id]
					rows.append([String(category_id), "Participação %.1f%% · demanda perdida %d" % [
						float(cat.get("market_share", 0.0)) * 100.0, int(cat.get("lost_demand", 0))]])
				note = ""
			elif idx == 2:
				for product in products:
					rows.append([String(product.get("name", "Produto")), "%s · qualidade %.0f" % [
						_money(int(product.get("price", 0))), float(product.get("quality", 0.0))]])
				note = "A precificação dinâmica por produto ainda precisa de um painel de comandos." if not rows.is_empty() else "Nenhum produto ativo para comparar preços."
			elif idx == 3:
				var by_category: Dictionary = st.market_report.get("by_category", {})
				for category_id in by_category:
					var cat: Dictionary = by_category[category_id]
					var estimated_demand := int(cat.get("units", 0)) + int(cat.get("lost_demand", 0))
					rows.append([String(category_id), "%d solicitadas · %d atendidas" % [estimated_demand, int(cat.get("units", 0))]])
				note = "Demanda agregada por categoria, usando vendas realizadas e demanda não atendida."
			elif idx == 4:
				for product in products:
					rows.append([String(product.get("name", "Produto")), "%.1f / 5 · %d avaliações" % [
						float(product.get("customer_rating", 0.0)), int(product.get("review_count", 0))]])
				var recent_reviews := CustomerExperience.reviews(st)
				note = "Avaliações de clientes surgem após vendas; críticas especializadas podem ser adicionadas pela API." if not rows.is_empty() or recent_reviews.is_empty() else ""
			elif idx == 5:
				var stock := StockMarket.snapshot(st)
				rows = [["Status", "Listada" if bool(stock.listed) else "Capital fechado"],
					["Cotação", "US$ %.2f" % float(stock.price) if bool(stock.listed) else "—"],
					["Capitalização", _money(int(round(float(stock.market_cap)))) if bool(stock.listed) else "—"],
					["Ações em circulação", str(stock.shares_outstanding)],
					["Free float", "%d ações" % int(stock.shares_float)]]
				note = ""
		"financas":
			var metrics := FinanceModel.metrics(st)
			var month: Dictionary = st.economy.get("month", {})
			if idx == 0:
				rows = [["Saldo", _money(st.money)], ["Variação diária", HudFormat.usd_delta_per_day(int(st.economy.get("last_daily_net", st.daily_delta)))],
					["Reserva operacional", _money(int(metrics.operating_reserve))], ["Caixa acima da reserva", _money(int(metrics.cash_above_reserve))]]
				note = ""
			elif idx == 1:
				rows = [["Receita acumulada", _money(int(metrics.revenue_mtd))], ["Unidades vendidas", str(month.get("units_sold", 0))]]
				note = ""
			elif idx == 2:
				for key in ["cogs", "payroll", "overhead", "marketing", "research", "tax", "other_expenses"]:
					var amount := int(month.get(key, 0))
					if amount > 0:
						rows.append([String(key), _money(amount)])
				note = "Nenhuma despesa registrada no mês." if rows.is_empty() else ""
			elif idx == 3:
				rows = [["Lucro bruto", _money(int(metrics.gross_profit_mtd))], ["Lucro líquido", _money(int(metrics.net_profit_mtd))],
					["Margem bruta", HudFormat.pct(float(metrics.gross_margin) * 100.0)],
					["Ponto de equilíbrio", _money(int(metrics.break_even_revenue)) if int(metrics.break_even_revenue) >= 0 else "Indisponível"],
					["Runway", "%.0f dias" % float(metrics.runway_days) if float(metrics.runway_days) >= 0.0 else "Caixa operacional positivo"]]
				note = ""
			elif idx == 4:
				rows = [["Investimento em P&D", _money(int(month.get("research", 0)))],
					["Investimento em marketing", _money(int(month.get("marketing", 0)))],
					["Resultado retido", _money(int(metrics.retained_earnings))]]
				note = ""
			elif idx == 6:
				for record in st.economy.get("months", []):
					rows.append([String(record.get("label", "Mês")), "Receita %s · resultado %s" % [
						_money(int(record.get("revenue", 0))), _money(int(record.get("net_profit", 0)))]])
				note = "O histórico começa a ser preenchido nos fechamentos mensais." if rows.is_empty() else ""
	return {"rows": rows, "note": note, "thumb": false}

static func right_rows(id: String, st: CompanyState, world: Dictionary) -> Array:
	var products := _active_products(st)
	var seats := int(world.get("seats_total", 0))
	match id:
		"sede":
			return [["Postos de trabalho", str(seats)], ["Funcionários", HudFormat.count(st.employee_count())], ["Nível da sede", str(st.hq_level)]]
		"equipe":
			var wf := WorkforceSimulation.report(st)
			return [["Funcionários", HudFormat.count(st.employee_count())], ["Presentes / escalados", "%d / %d" % [int(wf.attendance_today), int(wf.scheduled_today)]],
				["Horas hoje", "%d h" % int(wf.hours_worked_today)],
				["Horas semanais médias", "%.1f h" % float(wf.average_weekly_hours)],
				["Eficiência da equipe", "%d%%" % int(round(WorkforceSimulation.production_factor(st) * 100.0))]]
		"produtos":
			var development := ProductDevelopmentSimulation.report(st)
			var active: Dictionary = development.get("active", {})
			return [["Produtos ativos", str(products.size())], ["Em rascunho", str(st.drafts.size())],
				["Desenvolvimento", String(active.get("current_stage", "Nenhum"))]]
		"producao":
			var stock := 0
			for p in products:
				stock += int(p.get("stock_on_hand", 0))
			return [["SKUs ativos", str(products.size())], ["Estoque acabado", str(stock)]]
		"lojas":
			return [["Filiais", "Não implementadas"], ["Canal", "Vendas de mercado agregadas"]]
		"mercado":
			return [["Concorrentes", str(st.rival_companies.size())],
				["Participação", HudFormat.pct(float(st.market_report.get("market_share", 0.0)) * 100.0)],
				["Preço das ações", "Sem cotação" if st.stock_price < 0.0 else "US$ %.2f" % st.stock_price]]
		"financas":
			var m := FinanceModel.metrics(st)
			return [["Saldo", _money(int(m.cash))], ["Receita", _money(int(m.revenue_mtd))],
				["Resultado", _money(int(m.net_profit_mtd))]]
	return []
