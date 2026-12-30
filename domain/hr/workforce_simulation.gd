class_name WorkforceSimulation
extends RefCounted

const SHIFT_HOURS := {"morning": 8, "evening": 8, "night": 8}

static func ensure_state(st: CompanyState) -> void:
	EconomyLedger.ensure_state(st)
	if not st.economy.has("workforce"):
		st.economy["workforce"] = {"employees": {}, "last_day": -1}

static func employee_record(st: CompanyState, employee_id: String) -> Dictionary:
	ensure_state(st)
	var all: Dictionary = st.economy["workforce"].get("employees", {})
	var rec: Dictionary = all.get(employee_id, {})
	if rec.is_empty():
		rec = {"shift": "morning", "satisfaction": 0.72, "fatigue": 0.0, "vacation_days": 0,
			"leave_balance": 0.0, "days_worked": 0, "days_off": 0}
	return rec

static func set_shift(st: CompanyState, employee_id: String, shift: String) -> Dictionary:
	if not st.has_employee(employee_id) or not SHIFT_HOURS.has(shift):
		return {"ok": false, "error": "Funcionário ou turno inválido."}
	var rec := employee_record(st, employee_id)
	rec["shift"] = shift
	_store(st, employee_id, rec)
	st.notify("Turno atualizado", "%s agora trabalha no turno %s." % [String(st.employee(employee_id).get("name", "Funcionário")), shift_name(shift)])
	return {"ok": true, "shift": shift}

static func shift_name(shift: String) -> String:
	return {"morning": "Manhã", "evening": "Tarde", "night": "Noite"}.get(shift, "Manhã")

static func request_vacation(st: CompanyState, employee_id: String, days: int) -> Dictionary:
	if not st.has_employee(employee_id) or days < 1 or days > 20:
		return {"ok": false, "error": "Pedido de férias inválido."}
	var rec := employee_record(st, employee_id)
	var balance := float(rec.get("leave_balance", 0.0))
	if balance < float(days):
		return {"ok": false, "error": "Saldo insuficiente. O funcionário acumula 1,67 dia por mês trabalhado."}
	if int(rec.get("vacation_days", 0)) > 0:
		return {"ok": false, "error": "O funcionário já está de férias."}
	rec["vacation_days"] = days
	rec["leave_balance"] = balance - float(days)
	_store(st, employee_id, rec)
	st.notify("Férias aprovadas", "%s ficará ausente por %d dias." % [String(st.employee(employee_id).get("name", "Funcionário")), days])
	return {"ok": true, "days": days, "balance": float(rec.leave_balance)}

static func step_day(st: CompanyState) -> void:
	ensure_state(st)
	var wf: Dictionary = st.economy["workforce"]
	if int(wf.get("last_day", -1)) == st.day_index:
		return
	var all: Dictionary = wf.get("employees", {})
	var present := 0
	var total_productivity := 0.0
	for employee in st.employees:
		var id := String(employee.get("id", ""))
		var rec: Dictionary = all.get(id, {})
		if rec.is_empty():
			rec = {"shift": "morning", "satisfaction": 0.72, "fatigue": 0.0, "vacation_days": 0,
				"leave_balance": 0.0, "days_worked": 0, "days_off": 0}
		var vacation := int(rec.get("vacation_days", 0))
		if vacation > 0:
			rec["vacation_days"] = vacation - 1
			rec["days_off"] = int(rec.get("days_off", 0)) + 1
		else:
			var weekday := posmod(st.day_index, 7)
			if weekday < 5:
				present += 1
				rec["days_worked"] = int(rec.get("days_worked", 0)) + 1
				rec["fatigue"] = clampf(float(rec.get("fatigue", 0.0)) + 0.006, 0.0, 1.0)
				total_productivity += clampf(float(employee.get("skill", 0.5)) * (1.0 - float(rec.fatigue) * 0.35), 0.1, 1.0)
			else:
				rec["days_off"] = int(rec.get("days_off", 0)) + 1
				rec["fatigue"] = maxf(0.0, float(rec.get("fatigue", 0.0)) - 0.035)
		if st.date_today().z == 1:
			rec["leave_balance"] = minf(30.0, float(rec.get("leave_balance", 0.0)) + 1.67)
		var satisfaction := float(rec.get("satisfaction", 0.72))
		var pay := int(employee.get("salary", 0))
		satisfaction = clampf(satisfaction + (clampf(float(pay) / 9000.0, 0.0, 1.0) - 0.45) * 0.002 - float(rec.get("fatigue", 0.0)) * 0.0008, 0.15, 0.98)
		rec["satisfaction"] = satisfaction
		all[id] = rec
	wf["employees"] = all
	wf["last_day"] = st.day_index
	wf["attendance_today"] = present
	wf["productivity_today"] = total_productivity
	st.economy["workforce"] = wf

static func _store(st: CompanyState, id: String, rec: Dictionary) -> void:
	var wf: Dictionary = st.economy["workforce"]
	var all: Dictionary = wf.get("employees", {})
	all[id] = rec
	wf["employees"] = all
	st.economy["workforce"] = wf
	st.changed.emit()

## Estimativa de eficiência da equipe para planejar um projeto antes do próximo fechamento diário.
## Não depende de attendance_today, que pode ainda não ter sido calculado no dia corrente.
static func development_factor(st: CompanyState) -> float:
	ensure_state(st)
	if st.employees.is_empty():
		return 0.0
	var records: Dictionary = st.economy["workforce"].get("employees", {})
	var skill_total := 0.0
	var satisfaction_total := 0.0
	var count := 0
	for employee in st.employees:
		var id := String(employee.get("id", ""))
		var rec: Dictionary = records.get(id, {})
		if int(rec.get("vacation_days", 0)) > 0:
			continue
		var skill := clampf(float(employee.get("skill", 0.5)), 0.1, 1.0)
		var fatigue := clampf(float(rec.get("fatigue", 0.0)), 0.0, 1.0)
		skill_total += skill * (1.0 - fatigue * 0.35)
		satisfaction_total += clampf(float(rec.get("satisfaction", 0.72)), 0.0, 1.0)
		count += 1
	if count == 0:
		return 0.0
	var average_skill := skill_total / float(count)
	var average_satisfaction := satisfaction_total / float(count)
	var morale := clampf(0.85 + (average_satisfaction - 0.5) * 0.30, 0.80, 1.05)
	return clampf((average_skill / 0.70) * morale, 0.25, 1.0)

## Fator de eficiência aplicado à capacidade de fabricação do jogador.
## A capacidade física do produto continua sendo o teto; presença, habilidade e fadiga
## determinam quanto desse teto a equipe consegue operar no dia.
static func production_factor(st: CompanyState) -> float:
	ensure_state(st)
	if st.employees.is_empty():
		return 0.0
	var wf: Dictionary = st.economy["workforce"]
	var productivity := maxf(0.0, float(wf.get("productivity_today", 0.0)))
	var baseline := float(st.employees.size()) * 0.70
	var satisfaction_total := 0.0
	var records: Dictionary = wf.get("employees", {})
	for employee in st.employees:
		var id := String(employee.get("id", ""))
		var rec: Dictionary = records.get(id, {})
		satisfaction_total += clampf(float(rec.get("satisfaction", 0.72)), 0.0, 1.0)
	var average_satisfaction := satisfaction_total / float(st.employees.size())
	var morale_factor := clampf(0.85 + (average_satisfaction - 0.5) * 0.30, 0.80, 1.05)
	return clampf((productivity / baseline) * morale_factor, 0.0, 1.0)

static func report(st: CompanyState) -> Dictionary:
	ensure_state(st)
	var wf: Dictionary = st.economy["workforce"]
	var all: Dictionary = wf.get("employees", {})
	var satisfaction := 0.0
	var fatigue := 0.0
	var vacation := 0
	var count := 0
	for e in st.employees:
		var rec: Dictionary = all.get(String(e.get("id", "")), {})
		if rec.is_empty():
			continue
		satisfaction += float(rec.get("satisfaction", 0.72))
		fatigue += float(rec.get("fatigue", 0.0))
		if int(rec.get("vacation_days", 0)) > 0:
			vacation += 1
		count += 1
	return {"employees": count, "average_satisfaction": satisfaction / count if count > 0 else 0.0,
		"average_fatigue": fatigue / count if count > 0 else 0.0, "on_vacation": vacation,
		"attendance_today": int(wf.get("attendance_today", 0)), "productivity_today": float(wf.get("productivity_today", 0.0))}
