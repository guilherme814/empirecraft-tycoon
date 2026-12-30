extends RefCounted

static func run(t) -> void:
	var catalog := WorldDataLoader.load_catalog()
	t.ok(catalog.is_valid(), "catálogo de países válido")
	t.eq(catalog.countries().size(), 30, "campanha oferece 30 países")
	t.ok(not catalog.country("brasil").get("taxes", {}).is_empty(), "Brasil tem notas fiscais")
	var st := CompanyState.new()
	st.founded = true
	st.money = 100000
	st.employees = [
		{"id":"e1","name":"Ana","role":"Pesquisadora","role_id":"researcher","skill":0.9,"salary":4000},
		{"id":"e2","name":"Beto","role":"Designer","role_id":"designer","skill":0.7,"salary":3000}
	]
	WorkforceSimulation.ensure_state(st)
	WorkforceSimulation.step_day(st)
	t.eq(int(WorkforceSimulation.report(st).attendance_today), 2, "presença diária calculada")
	t.near(WorkforceSimulation.production_factor(st), 1.0, "equipe qualificada mantém a capacidade nominal")
	t.ok(bool(WorkforceSimulation.set_shift(st, "e1", "night").ok), "turno alterável")
	t.eq(String(WorkforceSimulation.employee_record(st, "e1").shift), "night", "turno persiste")
	var rec := WorkforceSimulation.employee_record(st, "e1")
	rec["leave_balance"] = 8.0
	var wf: Dictionary = st.economy["workforce"]
	var all: Dictionary = wf.employees
	all["e1"] = rec
	wf["employees"] = all
	st.economy["workforce"] = wf
	t.ok(bool(WorkforceSimulation.request_vacation(st, "e1", 5).ok), "férias dentro do saldo")
	t.eq(int(WorkforceSimulation.employee_record(st, "e1").vacation_days), 5, "férias registradas")
	var offer={"id":"p1","name":"Phone A","category":"smartphone","price":500,"unit_cost":250,"capacity":10,"quality":80,"active":true}
	var stocked := InventorySimulation.produce(offer)
	var half_staffed := InventorySimulation.produce(offer, 0.5)
	t.eq(int(half_staffed.last_produced), 5, "equipe com metade da eficiência reduz a produção à metade")
	t.eq(int(stocked.stock_on_hand),10,"produção adiciona estoque")
	var empty_team := CompanyState.new()
	WorkforceSimulation.ensure_state(empty_team)
	WorkforceSimulation.step_day(empty_team)
	t.eq(WorkforceSimulation.production_factor(empty_team), 0.0, "empresa sem funcionários não fabrica unidades")
	var low_skill_team := CompanyState.new()
	low_skill_team.employees = [{"id":"low","name":"Operador","role":"Operador","skill":0.35,"salary":2500}]
	WorkforceSimulation.ensure_state(low_skill_team)
	WorkforceSimulation.step_day(low_skill_team)
	var low_factor := WorkforceSimulation.production_factor(low_skill_team)
	t.ok(low_factor > 0.0 and low_factor < 0.6, "habilidade baixa limita a eficiência de produção")
	var low_output := InventorySimulation.produce(offer, low_factor)
	t.eq(int(low_output.last_produced), int(floor(10.0 * low_factor)), "produção converte eficiência da equipe em unidades inteiras")
	var sale := InventorySimulation.sell(stocked,7)
	t.eq(int(sale.sold),7,"venda consome estoque")
	t.eq(int(sale.product.stock_on_hand),3,"estoque final correto")
	st.market_products=[{"id":"p1","name":"Phone A","category":"smartphone","price":500,"unit_cost":250,"capacity":10,"quality":80,"active":true,"last_units":10,"last_demand":10}]
	st.day_index=7
	var reviews := CustomerExperience.record_day(st)
	t.eq(reviews.size(),1,"feedback semanal gerado com venda real")
	t.ok(float(reviews[0].rating)>=1.0 and float(reviews[0].rating)<=5.0,"nota de cliente limitada")
	var critic := CustomerExperience.add_critic_review(st,"p1",8.5,"Boa evolução","O aparelho entrega um conjunto equilibrado.")
	t.ok(bool(critic.ok),"crítica especializada registada")
	t.eq(CustomerExperience.reviews(st,"p1").size(),2,"histórico reúne cliente e crítico")
	var n := NewsSimulation.step_week(st)
	t.ok(not n.is_empty(),"jornal semanal publica notícia baseada no estado")
	t.eq(NewsSimulation.feed(st).size(),n.size(),"feed de notícias persistido")
