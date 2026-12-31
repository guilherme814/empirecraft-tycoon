class_name DepartmentModel
extends RefCounted
## Departamentos da HUD, suas seções e os dados mostrados. Tudo vem do estado real (CompanyState) e das informações do mundo 3D
## (`world`). Seção cujo sistema ainda não existe mostra um aviso honesto, nunca números inventados.

const DEPTS := [
	{"id": "sede", "label": "Sede", "nav": "Sedes", "icon": "building",
		"sections": ["Administração", "Níveis e capacidade", "Setores", "Modo construção", "Melhorias", "Expansão", "Seleção de edifícios"],
		"missing": "Melhorias, expansão e seleção de edifícios virão depois do modo construção."},
	{"id": "equipe", "label": "Equipe", "nav": "Equipe", "icon": "people",
		"sections": ["Funcionários", "Contratação e demissão", "RH", "Salários e aumentos", "Férias", "Satisfação", "Produtividade", "Departamentos e cargos"],
		"missing": "O sistema de RH ainda não foi implementado."},
	{"id": "produtos", "label": "Produtos", "nav": "Produtos", "icon": "cube",
		"sections": ["Portfólio", "Criação de produtos", "Desenvolvimento", "Especificações", "Custos", "Qualidade", "Lançamentos"],
		"missing": "O estúdio de produtos ainda não foi implementado."},
	{"id": "tecnologia", "label": "Tecnologia", "nav": "Tecnologia", "icon": "flask",
		"sections": ["Pesquisa e desenvolvimento", "Árvore tecnológica", "Projetos", "Laboratórios", "Especializações", "Progresso científico"],
		"missing": "O sistema de pesquisa ainda não foi implementado."},
	{"id": "producao", "label": "Produção", "nav": "Produção", "icon": "factory",
		"sections": ["Linhas de produção", "Capacidade", "Estoque", "Componentes", "Eficiência", "Controle de qualidade"],
		"missing": "As fábricas ainda não foram implementadas."},
	{"id": "lojas", "label": "Lojas", "nav": "Lojas", "icon": "store",
		"sections": ["Filiais", "Localização", "Funcionários", "Vendas", "Estoque", "Expansão"],
		"missing": "As lojas ainda não foram implementadas."},
	{"id": "mercado", "label": "Mercado", "nav": "Mercado", "icon": "globe",
		"sections": ["Concorrentes", "Participação de mercado", "Preços", "Demanda", "Reputação", "Ações da empresa"],
		"missing": "O mercado e os concorrentes ainda não foram implementados."},
	{"id": "financas", "label": "Finanças", "nav": "Finanças", "icon": "coins",
		"sections": ["Caixa", "Receitas", "Despesas", "Lucro", "Investimentos", "Empréstimos", "Relatórios financeiros"],
		"missing": "Receitas, despesas e relatórios entram com o sistema de economia."},
]

static func dept(id: String) -> Dictionary:
	for d in DEPTS:
		if d.id == id:
			return d
	return {}

static func ids() -> Array[String]:
	var out: Array[String] = []
	for d in DEPTS:
		out.append(d.id)
	return out

## Linhas resumo (rótulo, valor, índice de seção a abrir) para o painel esquerdo de um departamento.
static func summary_rows(id: String, st: CompanyState, world: Dictionary) -> Array:
	var seats := int(world.get("seats_total", 0))
	var rows: Array = []
	match id:
		"sede":
			rows = [["Visão geral", "", 0], ["Setores", str((world.get("sectors", []) as Array).size()), 2],
				["Funcionários", HudFormat.count(st.employee_count()), 0], ["Capacidade", "%d postos" % seats, 1], ["Modo construção", "%d itens" % st.build_items.size(), 3]]
		"equipe":
			rows = [["Funcionários", HudFormat.count(st.employee_count()), 0], ["Folha mensal", MoneyText.usd(HrRules.monthly_payroll(st)), 0], ["Contratação e demissão", "", 1], ["RH", "", 2], ["Departamentos e cargos", "", 7]]
		"produtos":
			rows = [["Portfólio", "0 produtos", 0], ["Criação de produtos", "%d rascunhos" % st.drafts.size(), 1], ["Lançamentos", "", 6]]
		"tecnologia":
			rows = [["Pesquisa e desenvolvimento", "%d ativas" % st.research_count, 0], ["Árvore tecnológica", "", 1], ["Laboratórios", "", 3]]
		"producao":
			rows = [["Linhas de produção", "0", 0], ["Capacidade", "", 1], ["Estoque", "", 2]]
		"lojas":
			rows = [["Filiais", "0", 0], ["Vendas", "", 3], ["Expansão", "", 5]]
		"mercado":
			rows = [["Concorrentes", "", 0], ["Participação de mercado", "", 1], ["Ações da empresa", "Sem cotação" if st.stock_price < 0.0 else "", 5]]
		"financas":
			rows = [["Caixa", HudFormat.usd(st.money), 0], ["Receitas", "", 1], ["Despesas", "", 2], ["Lucro", "", 3]]
	return rows

## Conteúdo de uma seção: {rows: [[k, v]], note: String}. `note` é o aviso quando falta o sistema.
static func section_content(id: String, idx: int, st: CompanyState, world: Dictionary) -> Dictionary:
	var d := dept(id)
	var rows: Array = []
	var note: String = d.get("missing", "")
	var seats := int(world.get("seats_total", 0))
	var seated := int(world.get("seats_occupied", 0))
	var thumb := false
	match id:
		"sede":
			if idx == 0:
				rows = [["Nome", "Sede Principal"], ["Nível", str(st.hq_level)], ["Edifícios", "1"], ["Postos de trabalho", str(seats)]]
				note = ""
				thumb = true
			elif idx == 1:
				rows = [["Nível", str(st.hq_level)], ["Postos de trabalho", str(seats)], ["Postos ocupados", str(seated)], ["Postos livres", str(maxi(0, seats - seated))]]
				note = ""
			elif idx == 2:
				for s in world.get("sectors", []):
					rows.append([String(s), ""])
				note = ""
		"equipe":
			if idx == 0:
				for e in st.employees:
					rows.append([String(e.name), String(e.role)])
				if rows.is_empty():
					note = "Nenhum funcionário contratado."
				else:
					note = ""
		"tecnologia":
			if idx == 0:
				rows = [["Pesquisas em andamento", str(st.research_count)], ["Fila de P&D", str(st.research_queue.size())]]
				note = ""
			elif idx == 1:
				var tc := TechDataLoader.load_catalog()
				if tc.is_valid():
					var y := st.date_today().x
					var eff := ResearchEfficiency.from_state(st)
					var ef := float(eff.total)
					rows.append(["Ano atual", str(y)])
					rows.append(["Eficiência de pesquisa", "%d%%" % int(round(ef * 100.0))])
					rows.append(["Antecipação possível", "%d ano(s)" % TechAvailability.early_reach(ef)])
					for c in tc.categories:
						var n := tc.counts(y, ef, String(c.id))
						var txt := "%d disponíveis" % int(n.available)
						if int(n.early) > 0:
							txt += " · %d antecipáveis" % int(n.early)
						txt += " · %d futuras" % int(n.locked)
						rows.append([String(c.label), txt])
					note = "Contrate pesquisadores e melhore as condições de trabalho para antecipar tecnologias. A árvore completa chega na próxima etapa."
				else:
					note = "Catálogo de tecnologias indisponível."
		"produtos":
			if idx == 0:
				rows = [["Produtos no portfólio", "0"], ["Rascunhos salvos", str(st.drafts.size())]]
				note = "Nenhum produto criado ainda."
		"lojas":
			if idx == 0:
				rows = [["Filiais abertas", "0"]]
				note = "Nenhuma loja aberta ainda."
		"producao":
			if idx == 0:
				rows = [["Linhas de produção", "0"]]
		"mercado":
			if idx == 5:
				rows = [["Cotação", "Sem cotação" if st.stock_price < 0.0 else "US$ %.2f" % st.stock_price]]
				note = "A empresa ainda não tem capital aberto." if st.stock_price < 0.0 else ""
		"financas":
			if idx == 0:
				rows = [["Saldo", HudFormat.usd(st.money)], ["Variação diária", HudFormat.usd_delta_per_day(st.daily_delta)], ["Folha mensal", MoneyText.usd(HrRules.monthly_payroll(st))]]
				note = ""
	return {"rows": rows, "note": note, "thumb": thumb}

## Linhas do painel direito para o departamento selecionado.
static func right_rows(id: String, st: CompanyState, world: Dictionary) -> Array:
	var seats := int(world.get("seats_total", 0))
	match id:
		"sede":
			return [["Postos de trabalho", str(seats)], ["Funcionários", HudFormat.count(st.employee_count())], ["Nível da sede", str(st.hq_level)]]
		"equipe":
			return [["Funcionários", HudFormat.count(st.employee_count())], ["Vagas livres", str(maxi(0, seats - st.employee_count()))]]
		"produtos":
			return [["Produtos no portfólio", "0"], ["Em desenvolvimento", "0"]]
		"producao":
			return [["Linhas de produção", "0"], ["Estoque", "0"]]
		"lojas":
			return [["Filiais abertas", "0"], ["Vendas", "—"]]
		"mercado":
			return [["Ações", "Sem cotação" if st.stock_price < 0.0 else "US$ %.2f" % st.stock_price], ["Concorrentes", "—"]]
		"financas":
			return [["Saldo", HudFormat.usd(st.money)], ["Variação diária", HudFormat.usd_delta_per_day(st.daily_delta)]]
	return []
