extends RefCounted
## RH: candidatos determinísticos, contratar, demitir, folha de pagamento, save e a tela de Equipe.

static func _st() -> CompanyState:
	var s := CompanyState.new()
	s.founded = true
	s.start_year = 2020
	s.money = 100000
	s.hr_seed = 12345
	return s

static func run(t) -> void:
	run_pool(t)
	run_rules(t)
	run_payroll_save(t)
	run_efficiency(t)
	run_ui(t)

static func run_pool(t) -> void:
	var a := CandidatePool.generate(7, 24241)
	var b := CandidatePool.generate(7, 24241)
	t.eq(a, b, "mesma semente e mesmo mês dão os mesmos candidatos")
	t.ok(CandidatePool.generate(7, 24242) != a, "mês seguinte traz outros candidatos")
	t.ok(CandidatePool.generate(8, 24241) != a, "outra campanha traz outros candidatos")
	t.eq(a.size(), CandidatePool.PER_MONTH, "oito candidatos por mês")
	var ids := {}
	for c in a:
		ids[c.id] = true
		t.ok(float(c.skill) >= 0.1 and float(c.skill) <= 0.98, "habilidade dentro do intervalo")
		t.ok(HrCatalog.has_role(String(c.role_id)) and String(c.name).contains(" "), "papel e nome válidos")
		t.ok(int(c.salary) > 0 and int(c.salary) % 10 == 0, "salário positivo em múltiplos de 10")
		t.ok((c.look as Dictionary).has("skin") and (c.look as Dictionary).has("hair_style"), "aparência completa")
	t.eq(ids.size(), a.size(), "ids únicos")
	t.ok(CandidatePool.salary_for("researcher", 0.9) > CandidatePool.salary_for("researcher", 0.3), "quem tem mais habilidade custa mais")
	t.ok(CandidatePool.salary_for("researcher", 0.5) > CandidatePool.salary_for("sales", 0.5), "pesquisador custa mais que vendedor")

static func run_rules(t) -> void:
	var st := _st()
	var cs := HrRules.candidates(st)
	t.eq(cs.size(), 8, "oito candidatos na data inicial")
	var c0: Dictionary = cs[0]
	var fee := HrRules.hire_fee(c0)
	var r := HrRules.hire(st, c0, 2)
	t.ok(bool(r.ok), "contratou")
	t.eq(st.money, 100000 - fee, "a taxa de contratação saiu do caixa")
	t.eq(st.employee_count(), 1, "um funcionário")
	t.eq(int(st.employees[0].seat), 0, "primeira mesa livre")
	t.eq(HrRules.candidates(st).size(), 7, "contratado sai da lista de candidatos")
	t.ok(not bool(HrRules.hire(st, c0, 2).ok), "não contrata duas vezes")
	t.ok(bool(HrRules.hire(st, cs[1], 2).ok) and int(st.employees[1].seat) == 1, "segunda pessoa na mesa 1")
	var full := HrRules.hire(st, cs[2], 2)
	t.ok(not bool(full.ok) and String(full.error).contains("postos"), "sem posto livre não contrata")
	# demitir libera a mesa mais baixa
	var money := st.money
	var sal := int(st.employees[0].salary)
	t.ok(bool(HrRules.fire(st, String(c0.id)).ok), "demitiu")
	t.eq(st.money, money - sal, "rescisão de um salário")
	t.eq(st.employee_count(), 1, "um funcionário a menos")
	t.ok(bool(HrRules.hire(st, cs[2], 2).ok) and int(st.employee("%s" % cs[2].id).seat) == 0, "a mesa liberada é reaproveitada")
	t.ok(not bool(HrRules.fire(st, "nao_existe").ok), "demitir quem não existe falha")
	# caixa insuficiente
	var poor := _st()
	poor.money = 10
	t.ok(HrRules.hire_block(poor, cs[0], 5).contains("Caixa"), "caixa insuficiente bloqueia")
	# sinais para a cena 3D
	var seen := []
	var rich := _st()
	rich.employee_added.connect(func(e: Dictionary) -> void: seen.append("+" + String(e.id)))
	rich.employee_removed.connect(func(id: String) -> void: seen.append("-" + id))
	HrRules.hire(rich, cs[0], 3)
	HrRules.fire(rich, String(cs[0].id))
	t.eq(seen, ["+" + String(cs[0].id), "-" + String(cs[0].id)], "a cena recebe os sinais de entrada e saída")
	# a sessão
	var gs := GameSession.new()
	gs.state = _st()
	gs.seat_capacity = 3
	t.ok(bool(gs.cmd_hire(String(cs[0].id)).ok), "comando contratar")
	t.ok(not bool(gs.cmd_hire("lixo").ok), "candidato inexistente")
	t.ok(bool(gs.cmd_fire(String(cs[0].id)).ok), "comando demitir")

static func run_payroll_save(t) -> void:
	var st := _st()
	var cs := HrRules.candidates(st)
	HrRules.hire(st, cs[0], 5)
	HrRules.hire(st, cs[1], 5)
	var pay := HrRules.monthly_payroll(st)
	t.eq(pay, int(cs[0].salary) + int(cs[1].salary), "folha soma os salários")
	var before := st.money
	for i in 30:
		st.advance_day()
	t.eq(st.money, before, "no meio do mês não há desconto")
	st.advance_day()
	t.eq(st.date_today().z, 1, "chegou ao dia 1 do mês seguinte")
	t.eq(st.money, before - pay, "a folha é paga no dia 1")
	var demo := CompanyState.new()
	demo.money = 500
	demo.hire_existing("x", "X", "Dev")
	for i in 40:
		demo.advance_day()
	t.eq(demo.money, 500, "cenário de demonstração não paga folha")
	# save com a equipe completa
	var pack := CompanyFounding.to_save(st)
	var json: Variant = JSON.parse_string(JSON.stringify(pack.data))
	var back := CompanyFounding.state_from_save(json)
	t.ok(back != null and back.employee_count() == 2, "equipe volta do save")
	t.eq(back.hr_seed, 12345, "semente de candidatos volta")
	t.eq([int(back.employees[0].salary), int(back.employees[0].seat), String(back.employees[0].role_id)], [int(cs[0].salary), 0, String(cs[0].role_id)], "campos do funcionário")
	t.ok((back.employees[0].look as Dictionary).has("skin"), "aparência volta")
	t.near(float(back.employees[0].skill), float(cs[0].skill), "habilidade volta", 1e-6)
	var same := _st()
	HrRules.hire(same, cs[0], 5)
	var back2 := CompanyFounding.state_from_save(JSON.parse_string(JSON.stringify(CompanyFounding.to_save(same).data)))
	t.eq(HrRules.candidates(back2).size(), 7, "no mesmo mês, quem foi contratado continua fora da lista depois de carregar")

static func run_efficiency(t) -> void:
	var st := _st()
	t.near(float(ResearchEfficiency.from_state(st).total), 0.0, "sozinho: eficiência 0")
	st.employees.append({"id": "a", "name": "A", "role": "Pesquisador", "role_id": "researcher", "skill": 1.0})
	t.near(float(ResearchEfficiency.from_state(st).team), 1.0 / 6.0, "um pesquisador ótimo cobre 1/6 da meta")
	for i in 5:
		st.employees.append({"id": "b%d" % i, "name": "B", "role": "Pesquisador", "role_id": "researcher", "skill": 1.0})
	t.near(float(ResearchEfficiency.from_state(st).total), 0.6, "seis pesquisadores ótimos: 60% (sem condições)")
	t.eq(TechAvailability.early_reach(float(ResearchEfficiency.from_state(st).total)), 3, "60% antecipa 3 anos")
	var weak := _st()
	for i in 6:
		weak.employees.append({"id": "w%d" % i, "name": "W", "role": "Pesquisador", "role_id": "researcher", "skill": 0.5})
	t.near(float(ResearchEfficiency.from_state(weak).team), 0.5, "equipe cheia, habilidade média: 50%")
	var ops := _st()
	for i in 6:
		ops.employees.append({"id": "o%d" % i, "name": "O", "role": "Operador", "role_id": "operator", "skill": 1.0})
	t.near(float(ResearchEfficiency.from_state(ops).total), 0.0, "operadores não pesquisam")

static func _find(n: Node, nm: String) -> Node:
	return n.find_child(nm, true, false)

static func run_ui(t) -> void:
	var st := _st()
	var ds := DepartmentScreens.new()
	ds.build()
	var nav := NavState.new()
	nav.jump("equipe", 1)
	var world := {"seats_total": 3, "seats_occupied": 0}
	ds.render(nav, st, world)
	var cs := HrRules.candidates(st)
	var hb := _find(ds, "Contratar_" + String(cs[0].id)) as HudButton
	t.ok(hb != null and not hb.disabled, "botão Contratar de cada candidato")
	var hired := []
	ds.hire_requested.connect(func(id: String) -> void: hired.append(id))
	hb.pressed.emit()
	t.eq(hired, [String(cs[0].id)], "tocar em Contratar pede a contratação")
	# sem caixa: botão desativado e com motivo
	st.money = 5
	ds.render(nav, st, world)
	var hb2 := _find(ds, "Contratar_" + String(cs[0].id)) as HudButton
	t.ok(hb2.disabled, "sem caixa o botão fica desativado")
	st.money = 100000
	# equipe: demissão em dois toques
	HrRules.hire(st, cs[0], 3)
	nav.jump("equipe", 0)
	ds.render(nav, st, world)
	var shift_requests := []
	ds.shift_requested.connect(func(id: String, shift: String) -> void: shift_requests.append([id, shift]))
	var shift_btn := _find(ds, "Turno_" + String(cs[0].id)) as HudButton
	t.ok(shift_btn != null, "controle de turno aparece no cartão do funcionário")
	shift_btn.pressed.emit()
	t.eq(shift_requests.size(), 1, "controle de turno envia comando")
	var vacation_btn := _find(ds, "Ferias_" + String(cs[0].id)) as HudButton
	t.ok(vacation_btn != null and vacation_btn.disabled, "férias bloqueadas sem saldo")
	var fb := _find(ds, "Demitir_" + String(cs[0].id)) as HudButton
	t.ok(fb != null and fb.caption == "Demitir", "botão Demitir na lista de equipe")
	var fired := []
	ds.fire_requested.connect(func(id: String) -> void: fired.append(id))
	fb.pressed.emit()
	t.eq(fired.size(), 0, "o primeiro toque só pede confirmação")
	var fb2 := _find(ds, "Demitir_" + String(cs[0].id)) as HudButton
	t.eq(fb2.caption, "Confirmar", "o botão vira Confirmar")
	fb2.pressed.emit()
	t.eq(fired, [String(cs[0].id)], "o segundo toque demite")
	# sem barras na lista
	var flags := []
	_scroll_flags(ds, flags)
	t.ok(flags.size() >= 2 and not flags.has(false), "painel de departamento sem barras de rolagem")
	ds.free()

static func _scroll_flags(n: Node, out: Array) -> void:
	if n is ScrollContainer:
		out.append((n as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER)
	for c in n.get_children():
		_scroll_flags(c, out)
