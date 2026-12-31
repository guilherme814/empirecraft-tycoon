class_name HrRules
extends RefCounted
## Contratar, demitir e folha de pagamento. Domínio puro: age sobre o CompanyState e não conhece cena nem interface.
## Regras de jogo provisórias (a economia futura pode ajustar): contratar custa 1 salário mensal de taxa; demitir custa 1
## salário de rescisão; a folha é paga todo dia 1 do mês.

## Candidatos do mês atual que ainda não foram contratados.
static func candidates(st: CompanyState) -> Array:
	var all := CandidatePool.generate(st.hr_seed, CandidatePool.month_key(st.date_today()))
	var out: Array = []
	for c in all:
		if not st.has_employee(String(c.id)):
			out.append(c)
	return out

static func hire_fee(cand: Dictionary) -> int:
	return int(cand.salary)

## "" quando pode contratar; senão o motivo (mostrado na interface).
static func hire_block(st: CompanyState, cand: Dictionary, capacity: int) -> String:
	if st.has_employee(String(cand.id)):
		return "Já contratado."
	if st.employee_count() >= capacity:
		return "Sem postos livres. Melhore a sede para ter mais vagas."
	if st.money < hire_fee(cand):
		return "Caixa insuficiente para a taxa de contratação."
	return ""

static func free_seat(st: CompanyState, capacity: int) -> int:
	var used := {}
	for e in st.employees:
		used[int(e.get("seat", -1))] = true
	for i in capacity:
		if not used.has(i):
			return i
	return -1

## Contrata. Devolve {ok, error}.
static func hire(st: CompanyState, cand: Dictionary, capacity: int) -> Dictionary:
	var why := hire_block(st, cand, capacity)
	if why != "":
		return {"ok": false, "error": why}
	EconomyLedger.post(st, "hiring_fee", hire_fee(cand), "Taxa de contratação: " + String(cand.name))
	st.add_employee({"id": String(cand.id), "name": String(cand.name), "role": String(cand.role), "role_id": String(cand.role_id),
		"skill": float(cand.skill), "salary": int(cand.salary), "seat": free_seat(st, capacity), "look": (cand.look as Dictionary).duplicate(),
		"hired_day": st.day_index + 1})
	st.notify("Nova contratação", "%s entrou como %s. Taxa de contratação: %s." % [String(cand.name), String(cand.role).to_lower(), MoneyText.usd(hire_fee(cand))])
	return {"ok": true, "error": ""}

static func fire_cost(emp: Dictionary) -> int:
	return int(emp.get("salary", 0))

## Demite e paga a rescisão (pode deixar o caixa negativo: o jogador decide). Devolve {ok, error}.
static func fire(st: CompanyState, id: String) -> Dictionary:
	var emp := st.employee(id)
	if emp.is_empty():
		return {"ok": false, "error": "Funcionário não encontrado."}
	EconomyLedger.post(st, "severance", fire_cost(emp), "Rescisão: " + String(emp.name))
	st.remove_employee(id)
	st.notify("Demissão", "%s deixou a empresa. Rescisão: %s." % [String(emp.name), MoneyText.usd(fire_cost(emp))])
	return {"ok": true, "error": ""}

static func monthly_payroll(st: CompanyState) -> int:
	var sum := 0
	for employee in st.employees:
		var id := String(employee.get("id", ""))
		var record := WorkforceSimulation.employee_record(st, id)
		sum += WorkSchedule.monthly_salary(employee, record)
	return sum
