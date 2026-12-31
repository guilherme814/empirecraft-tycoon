class_name WorkforceSimulation
extends RefCounted
## Presença, escalas semanais, turnos, horas, fadiga e produtividade. Estado persistido em CompanyState.economy.

const SHIFT_HOURS := {"morning": 8, "evening": 8, "night": 8}

static func ensure_state(st: CompanyState) -> void:
	EconomyLedger.ensure_state(st)
	if not st.economy.has("workforce") or typeof(st.economy["workforce"]) != TYPE_DICTIONARY:
		st.economy["workforce"] = {"employees": {}, "last_day": -1}
	var wf: Dictionary = st.economy["workforce"]
	if typeof(wf.get("employees", {})) != TYPE_DICTIONARY:
		wf["employees"] = {}
	if not wf.has("last_day"):
		wf["last_day"] = -1
	st.economy["workforce"] = wf

static func employee_record(st: CompanyState, employee_id: String) -> Dictionary:
	ensure_state(st)
	var all: Dictionary = st.economy["workforce"].get("employees", {})
	var rec: Dictionary = all.get(employee_id, {})
	if rec.is_empty():
		rec = WorkSchedule.default_record()
		var employee := st.employee(employee_id)
		rec["schedule_offset"] = posmod(int(employee.get("seat", 0)), 7)
	return WorkSchedule.normalize_record(rec)

static func set_shift(st: CompanyState, employee_id: String, shift: String) -> Dictionary:
	if not st.has_employee(employee_id):
		return {"ok": false, "error": "Funcionário inválido."}
	var normalized := WorkSchedule.normalize_shift(shift)
	if not WorkSchedule.SHIFTS.has(normalized):
		return {"ok": false, "error": "Turno inválido."}
	var rec := employee_record(st, employee_id)
	rec["shift"] = normalized
	_store(st, employee_id, rec)
	st.notify("Turno atualizado", "%s agora trabalha no turno %s (%s)." % [
		String(st.employee(employee_id).get("name", "Funcionário")),
		WorkSchedule.shift_name(normalized), WorkSchedule.shift_window(normalized)])
	return {"ok": true, "shift": normalized, "window": WorkSchedule.shift_window(normalized)}

static func set_work_schedule(st: CompanyState, employee_id: String, schedule_id: String, hours_per_day: int) -> Dictionary:
	if not st.has_employee(employee_id):
		return {"ok": false, "error": "Funcionário inválido."}
	if not WorkSchedule.SCHEDULES.has(schedule_id):
		return {"ok": false, "error": "Escala inválida."}
	if not WorkSchedule.HOURS_OPTIONS.has(hours_per_day):
		return {"ok": false, "error": "A carga diária deve ser 6, 8, 10 ou 12 horas."}
	var rec := employee_record(st, employee_id)
	rec["schedule_id"] = schedule_id
	rec["hours_per_day"] = hours_per_day
	_store(st, employee_id, rec)
	var employee := st.employee(employee_id)
	var weekly := WorkSchedule.weekly_hours(rec)
	st.notify("Jornada atualizada", "%s agora trabalha %s." % [
		String(employee.get("name", "Funcionário")), WorkSchedule.schedule_summary(rec)])
	return {"ok": true, "schedule_id": schedule_id, "hours_per_day": hours_per_day, "weekly_hours": weekly}

static func shift_name(shift: String) -> String:
	return WorkSchedule.shift_name(shift)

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
	st.notify("Férias aprovadas", "%s ficará ausente por %d dias." % [
		String(st.employee(employee_id).get("name", "Funcionário")), days])
	return {"ok": true, "days": days, "balance": float(rec.leave_balance)}

static func step_day(st: CompanyState) -> void:
	ensure_state(st)
	var wf: Dictionary = st.economy["workforce"]
	if int(wf.get("last_day", -1)) == st.day_index:
		return
	var all: Dictionary = wf.get("employees", {})
	var present := 0
	var scheduled := 0
	var total_productivity := 0.0
	var total_hours := 0
	var shift_attendance := {"morning": 0, "evening": 0, "night": 0}
	var shift_scheduled := {"morning": 0, "evening": 0, "night": 0}
	var fatigue_total := 0.0
	var satisfaction_total := 0.0
	var workday := posmod(st.day_index, 7)
	for employee in st.employees:
		var id := String(employee.get("id", ""))
		var rec: Dictionary = WorkSchedule.normalize_record(all.get(id, {}))
		if not all.has(id):
			rec["schedule_offset"] = posmod(int(employee.get("seat", 0)), 7)
		var shift := String(rec.shift)
		var is_scheduled := WorkSchedule.works_today(st.day_index, rec)
		var vacation := int(rec.get("vacation_days", 0))
		if is_scheduled and vacation <= 0:
			scheduled += 1
			shift_scheduled[shift] = int(shift_scheduled.get(shift, 0)) + 1
		if vacation > 0:
			rec["vacation_days"] = vacation - 1
			rec["days_off"] = int(rec.get("days_off", 0)) + 1
			rec["work_streak"] = 0
			rec["fatigue"] = maxf(0.0, float(rec.get("fatigue", 0.0)) - 0.035)
		elif is_scheduled:
			present += 1
			shift_attendance[shift] = int(shift_attendance.get(shift, 0)) + 1
			var hours := WorkSchedule.hours_today(st.day_index, rec)
			total_hours += hours
			rec["days_worked"] = int(rec.get("days_worked", 0)) + 1
			rec["work_streak"] = int(rec.get("work_streak", 0)) + 1
			rec["fatigue"] = clampf(float(rec.get("fatigue", 0.0)) + WorkSchedule.fatigue_gain(rec), 0.0, 1.0)
			var skill := clampf(float(employee.get("skill", 0.5)), 0.1, 1.0)
			var effort := WorkSchedule.productivity_multiplier(rec)
			var fatigue_factor := 1.0 - float(rec.fatigue) * 0.35
			total_productivity += clampf(skill * effort * fatigue_factor, 0.0, 1.35)
		else:
			rec["days_off"] = int(rec.get("days_off", 0)) + 1
			rec["work_streak"] = 0
			rec["fatigue"] = maxf(0.0, float(rec.get("fatigue", 0.0)) - 0.035)
		if st.date_today().z == 1:
			rec["leave_balance"] = minf(30.0, float(rec.get("leave_balance", 0.0)) + 1.67)
		var satisfaction := float(rec.get("satisfaction", 0.72))
		var pay := int(employee.get("salary", 0))
		var compensation := clampf(float(pay) / 9000.0, 0.0, 1.0)
		var satisfaction_delta := (compensation - 0.45) * 0.002 - float(rec.get("fatigue", 0.0)) * 0.0008
		if is_scheduled and vacation <= 0:
			satisfaction_delta += WorkSchedule.satisfaction_daily_delta(rec)
		satisfaction = clampf(satisfaction + satisfaction_delta, 0.15, 0.98)
		rec["satisfaction"] = satisfaction
		fatigue_total += float(rec.fatigue)
		satisfaction_total += satisfaction
		all[id] = rec
	wf["employees"] = all
	wf["last_day"] = st.day_index
	wf["weekday_index"] = workday
	wf["attendance_today"] = present
	wf["scheduled_today"] = scheduled
	wf["hours_worked_today"] = total_hours
	wf["productivity_today"] = total_productivity
	wf["shift_attendance"] = shift_attendance
	wf["shift_scheduled"] = shift_scheduled
	wf["average_fatigue"] = fatigue_total / float(st.employees.size()) if not st.employees.is_empty() else 0.0
	wf["average_satisfaction"] = satisfaction_total / float(st.employees.size()) if not st.employees.is_empty() else 0.0
	st.economy["workforce"] = wf

static func _store(st: CompanyState, id: String, rec: Dictionary) -> void:
	var wf: Dictionary = st.economy["workforce"]
	var all: Dictionary = wf.get("employees", {})
	all[id] = WorkSchedule.normalize_record(rec)
	wf["employees"] = all
	st.economy["workforce"] = wf
	st.changed.emit()

## Estimativa de capacidade de P&D considera habilidade, jornada contratada e turno.
static func development_factor(st: CompanyState) -> float:
	ensure_state(st)
	if st.employees.is_empty():
		return 0.0
	var records: Dictionary = st.economy["workforce"].get("employees", {})
	var skill_total := 0.0
	var satisfaction_total := 0.0
	var schedule_total := 0.0
	var count := 0
	for employee in st.employees:
		var id := String(employee.get("id", ""))
		var rec: Dictionary = WorkSchedule.normalize_record(records.get(id, {}))
		if int(rec.get("vacation_days", 0)) > 0:
			continue
		var skill := clampf(float(employee.get("skill", 0.5)), 0.1, 1.0)
		var fatigue := clampf(float(rec.get("fatigue", 0.0)), 0.0, 1.0)
		var shift: Dictionary = WorkSchedule.shift_profile(String(rec.shift))
		skill_total += skill * (1.0 - fatigue * 0.35)
		satisfaction_total += clampf(float(rec.get("satisfaction", 0.72)), 0.0, 1.0)
		schedule_total += clampf(WorkSchedule.weekly_hours(rec) / WorkSchedule.STANDARD_WEEKLY_HOURS, 0.5, 1.25) * float(shift.efficiency)
		count += 1
	if count == 0:
		return 0.0
	var average_skill := skill_total / float(count)
	var average_satisfaction := satisfaction_total / float(count)
	var average_schedule := schedule_total / float(count)
	var morale := clampf(0.85 + (average_satisfaction - 0.5) * 0.30, 0.80, 1.05)
	return clampf((average_skill / 0.70) * morale * average_schedule, 0.25, 1.25)

## Fator diário da equipe: presença, habilidade, carga horária, turno, satisfação e fadiga.
static func production_factor(st: CompanyState) -> float:
	ensure_state(st)
	if st.employees.is_empty():
		return 0.0
	var wf: Dictionary = st.economy["workforce"]
	var productivity := maxf(0.0, float(wf.get("productivity_today", 0.0)))
	var baseline := float(st.employees.size()) * 0.70
	var satisfaction := float(wf.get("average_satisfaction", 0.72))
	var morale_factor := clampf(0.85 + (satisfaction - 0.5) * 0.30, 0.80, 1.05)
	return clampf((productivity / maxf(0.1, baseline)) * morale_factor, 0.0, 1.0)

static func report(st: CompanyState) -> Dictionary:
	ensure_state(st)
	var wf: Dictionary = st.economy["workforce"]
	var all: Dictionary = wf.get("employees", {})
	var satisfaction_total := 0.0
	var fatigue_total := 0.0
	var weekly_hours_total := 0.0
	var vacation := 0
	var day_count := 0
	var schedule_distribution := {}
	var shift_distribution := {"morning": 0, "evening": 0, "night": 0}
	for employee in st.employees:
		var rec: Dictionary = WorkSchedule.normalize_record(all.get(String(employee.get("id", "")), {}))
		satisfaction_total += float(rec.get("satisfaction", 0.72))
		fatigue_total += float(rec.get("fatigue", 0.0))
		weekly_hours_total += WorkSchedule.weekly_hours(rec)
		if int(rec.get("vacation_days", 0)) > 0:
			vacation += 1
		var schedule_id := String(rec.get("schedule_id", "5x2"))
		schedule_distribution[schedule_id] = int(schedule_distribution.get(schedule_id, 0)) + 1
		var shift := String(rec.get("shift", "morning"))
		shift_distribution[shift] = int(shift_distribution.get(shift, 0)) + 1
		day_count += 1
	var avg_satisfaction := satisfaction_total / float(day_count) if day_count > 0 else 0.0
	var avg_fatigue := fatigue_total / float(day_count) if day_count > 0 else 0.0
	return {"employees": day_count, "average_satisfaction": avg_satisfaction,
		"average_fatigue": avg_fatigue, "on_vacation": vacation,
		"attendance_today": int(wf.get("attendance_today", 0)), "scheduled_today": int(wf.get("scheduled_today", 0)),
		"hours_worked_today": int(wf.get("hours_worked_today", 0)),
		"average_weekly_hours": weekly_hours_total / float(day_count) if day_count > 0 else 0.0,
		"productivity_today": float(wf.get("productivity_today", 0.0)),
		"production_factor": production_factor(st), "shift_attendance": (wf.get("shift_attendance", {}) as Dictionary).duplicate(true),
		"shift_scheduled": (wf.get("shift_scheduled", {}) as Dictionary).duplicate(true),
		"shift_distribution": shift_distribution, "schedule_distribution": schedule_distribution}
