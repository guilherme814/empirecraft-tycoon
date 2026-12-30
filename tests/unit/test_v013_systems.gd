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
	t.eq(int(stocked.stock_on_hand),10,"produção adiciona estoque")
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
