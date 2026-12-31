class_name WorkSchedule
extends RefCounted
## Regras puras de jornada: turnos, escalas semanais, horas diárias, adicionais e fadiga.
## Os IDs antigos (morning/evening/night) continuam válidos para compatibilidade com saves.

const SHIFTS := {
	"morning": {"label": "Dia", "start_hour": 7, "end_hour": 15, "efficiency": 1.0,
		"fatigue_factor": 1.0, "night_hours": 0, "premium": 0.0, "satisfaction_delta": 0.0},
	"evening": {"label": "Tarde/noite", "start_hour": 15, "end_hour": 23, "efficiency": 0.97,
		"fatigue_factor": 1.08, "night_hours": 1, "premium": 0.05, "satisfaction_delta": -0.00015},
	"night": {"label": "Madrugada", "start_hour": 23, "end_hour": 7, "efficiency": 0.92,
		"fatigue_factor": 1.20, "night_hours": 8, "premium": 0.15, "satisfaction_delta": -0.00045},
}
const SHIFT_ORDER := ["morning", "evening", "night"]
const SCHEDULES := {
	"4x3": {"label": "4×3", "days_per_week": 4},
	"5x2": {"label": "5×2", "days_per_week": 5},
	"6x1": {"label": "6×1", "days_per_week": 6},
	"7x0": {"label": "7×0", "days_per_week": 7},
}
const SCHEDULE_ORDER := ["4x3", "5x2", "6x1", "7x0"]
const HOURS_OPTIONS := [6, 8, 10, 12]
const STANDARD_WEEKLY_HOURS := 40.0
const HOURS_PER_MONTH := 4.3333333333

static func default_record() -> Dictionary:
	return {"shift": "morning", "schedule_id": "5x2", "hours_per_day": 8, "schedule_offset": 0,
		"satisfaction": 0.72, "fatigue": 0.0, "vacation_days": 0,
		"leave_balance": 0.0, "days_worked": 0, "days_off": 0, "work_streak": 0}

static func normalize_shift(shift: String) -> String:
	if SHIFTS.has(shift):
		return shift
	match shift:
		"day":
			return "morning"
		"dawn":
			return "night"
		_:
			return "morning"

static func normalize_record(source: Dictionary) -> Dictionary:
	var rec := default_record()
	for key in source:
		rec[key] = source[key]
	rec["shift"] = normalize_shift(String(rec.get("shift", "morning")))
	var schedule_id := String(rec.get("schedule_id", "5x2"))
	if not SCHEDULES.has(schedule_id):
		schedule_id = _schedule_for_days(int(rec.get("days_per_week", 5)))
	rec["schedule_id"] = schedule_id
	rec["hours_per_day"] = _normalize_hours(int(rec.get("hours_per_day", 8)))
	rec["schedule_offset"] = posmod(int(rec.get("schedule_offset", 0)), 7)
	rec["satisfaction"] = clampf(float(rec.get("satisfaction", 0.72)), 0.0, 1.0)
	rec["fatigue"] = clampf(float(rec.get("fatigue", 0.0)), 0.0, 1.0)
	rec["vacation_days"] = maxi(0, int(rec.get("vacation_days", 0)))
	return rec

static func _schedule_for_days(days: int) -> String:
	match clampi(days, 4, 7):
		4: return "4x3"
		5: return "5x2"
		6: return "6x1"
		_: return "7x0"

static func _normalize_hours(hours: int) -> int:
	var best := 8
	var best_distance := 999
	for option in HOURS_OPTIONS:
		var distance := absi(option - hours)
		if distance < best_distance:
			best_distance = distance
			best = option
	return best

static func shift_ids() -> Array[String]:
	var out: Array[String] = []
	for id in SHIFT_ORDER:
		out.append(String(id))
	return out

static func schedule_ids() -> Array[String]:
	var out: Array[String] = []
	for id in SCHEDULE_ORDER:
		out.append(String(id))
	return out

static func hours_options() -> Array[int]:
	var out: Array[int] = []
	for hours in HOURS_OPTIONS:
		out.append(int(hours))
	return out

static func shift_profile(shift: String) -> Dictionary:
	return (SHIFTS[normalize_shift(shift)] as Dictionary).duplicate(true)

static func shift_name(shift: String) -> String:
	return String(SHIFTS[normalize_shift(shift)].label)

static func shift_window(shift: String, hours_per_day: int = 8) -> String:
	var profile: Dictionary = SHIFTS[normalize_shift(shift)]
	var start := int(profile.start_hour)
	var hours := _normalize_hours(hours_per_day)
	var absolute_end := start + hours
	var end_hour := posmod(absolute_end, 24)
	var suffix := " (+1 dia)" if absolute_end >= 24 else ""
	return "%02d:00–%02d:00%s" % [start, end_hour, suffix]

## Conta as horas da jornada que cruzam o período noturno de 22:00 a 05:00.
## É uma regra de balanceamento da simulação; não substitui regras trabalhistas locais.
static func night_hours_per_day(record: Dictionary) -> int:
	var rec := normalize_record(record)
	var start := int(SHIFTS[String(rec.shift)].start_hour)
	var total := 0
	for offset in int(rec.hours_per_day):
		var hour := posmod(start + offset, 24)
		if hour >= 22 or hour < 5:
			total += 1
	return total

static func schedule_name(schedule_id: String) -> String:
	var id := schedule_id if SCHEDULES.has(schedule_id) else "5x2"
	return String(SCHEDULES[id].label)

static func days_per_week(record: Dictionary) -> int:
	var rec := normalize_record(record)
	return int(SCHEDULES[String(rec.schedule_id)].days_per_week)

static func hours_per_day(record: Dictionary) -> int:
	return int(normalize_record(record).hours_per_day)

static func weekly_hours(record: Dictionary) -> float:
	var rec := normalize_record(record)
	return float(SCHEDULES[String(rec.schedule_id)].days_per_week) * float(rec.hours_per_day)

static func works_today(day_index: int, record: Dictionary) -> bool:
	var rec := normalize_record(record)
	var days := int(SCHEDULES[String(rec.schedule_id)].days_per_week)
	var weekday := posmod(day_index + int(rec.schedule_offset), 7)
	return weekday < days

static func hours_today(day_index: int, record: Dictionary) -> int:
	return int(normalize_record(record).hours_per_day) if works_today(day_index, record) else 0

static func productivity_multiplier(record: Dictionary) -> float:
	var rec := normalize_record(record)
	var profile: Dictionary = SHIFTS[String(rec.shift)]
	var hour_factor := float(rec.hours_per_day) / 8.0
	return clampf(hour_factor * float(profile.efficiency), 0.0, 1.35)

static func fatigue_gain(record: Dictionary) -> float:
	var rec := normalize_record(record)
	var profile: Dictionary = SHIFTS[String(rec.shift)]
	return 0.006 * (float(rec.hours_per_day) / 8.0) * float(profile.fatigue_factor)

static func satisfaction_daily_delta(record: Dictionary) -> float:
	var rec := normalize_record(record)
	var profile: Dictionary = SHIFTS[String(rec.shift)]
	var long_shift_penalty := maxf(0.0, float(rec.hours_per_day) - 8.0) * 0.00012
	return float(profile.satisfaction_delta) - long_shift_penalty

## A remuneração base cobre 40 h/semana; horas extras e adicional noturno são pagos separadamente.
static func monthly_salary(employee: Dictionary, record: Dictionary) -> int:
	var base := maxi(0, int(employee.get("salary", 0)))
	var rec := normalize_record(record)
	var weekly := weekly_hours(rec)
	var regular_hours := minf(weekly, STANDARD_WEEKLY_HOURS)
	var overtime_hours := maxf(0.0, weekly - STANDARD_WEEKLY_HOURS)
	# Salário-base representa 40 h/semana. Jornada menor é proporcional;
	# hora extra é paga a 150% da hora-base.
	var regular_pay_factor := regular_hours / STANDARD_WEEKLY_HOURS
	var overtime_pay_factor := (overtime_hours / STANDARD_WEEKLY_HOURS) * 1.50
	var profile: Dictionary = SHIFTS[String(rec.shift)]
	var night_hours_week := float(night_hours_per_day(rec) * int(SCHEDULES[String(rec.schedule_id)].days_per_week))
	var night_premium_factor := (night_hours_week / STANDARD_WEEKLY_HOURS) * float(profile.premium)
	return int(round(float(base) * (regular_pay_factor + overtime_pay_factor + night_premium_factor)))

static func schedule_summary(record: Dictionary) -> String:
	var rec := normalize_record(record)
	return "%s · %dh/dia · %dh/semana" % [
		schedule_name(String(rec.schedule_id)), int(rec.hours_per_day), int(round(weekly_hours(rec)))]
