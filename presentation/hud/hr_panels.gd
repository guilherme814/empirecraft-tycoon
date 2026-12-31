class_name HrPanels
extends RefCounted
## Conteúdo das seções de RH do departamento Equipe: lista de funcionários (demitir) e candidatos (contratar).
## Só desenha e devolve toques por Callable; quem executa o comando é a sessão (ver GameSession.cmd_hire / cmd_fire).

static func _tier_color(skill: float) -> Color:
	if skill >= 0.8:
		return HudTheme.GREEN
	return HudTheme.CYAN if skill >= 0.5 else HudTheme.MUTED

static func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func _card(parent: Control, title: String, sub: String, skill: float, money_line: String, btn: HudButton, reason: String = "") -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", HudTheme.chip(14))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(HudTheme.label(title, HudTheme.FS_BODY, HudTheme.TEXT))
	col.add_child(HudTheme.label(sub, HudTheme.FS_SMALL, HudTheme.MUTED))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.add_child(HudTheme.label("Habilidade %d%%" % int(round(skill * 100.0)), HudTheme.FS_SMALL, _tier_color(skill)))
	line.add_child(HudTheme.label(money_line, HudTheme.FS_SMALL, HudTheme.TEXT))
	col.add_child(line)
	h.add_child(col)
	h.add_child(btn)
	if reason != "":
		v.add_child(_wrap(HudTheme.label(reason, HudTheme.FS_SMALL, HudTheme.AMBER)))

## Funcionários da empresa. `pending`: id aguardando o segundo toque para demitir.
static func build_staff(parent: Control, st: CompanyState, pending: String, on_fire: Callable, on_shift: Callable, on_schedule: Callable, on_vacation: Callable) -> void:
	parent.add_child(HudRow.make("Folha mensal", MoneyText.usd(HrRules.monthly_payroll(st)), false, 46.0))
	if st.employees.is_empty():
		parent.add_child(_wrap(HudTheme.label("Você começa sozinho. Abra \"Contratação e demissão\" para formar sua primeira equipe.", HudTheme.FS_BODY, HudTheme.AMBER)))
		return
	for e in st.employees:
		var id := String(e.id)
		if not e.has("salary"):
			parent.add_child(HudRow.make(String(e.name), String(e.role), false, 46.0))
			continue
		var asking := id == pending
		var rec := WorkforceSimulation.employee_record(st, id)
		var b := HudButton.make("", "Confirmar" if asking else "Demitir", HudButton.Layout.TEXT, Vector2(150, 56))
		b.name = "Demitir_" + id
		b.radius = 14
		b.outlined = not asking
		b.active = asking
		b.font_size = HudTheme.FS_SMALL
		b.pressed.connect(func() -> void: on_fire.call(id))
		var effective_salary := WorkSchedule.monthly_salary(e, rec)
		_card(parent, String(e.name), String(e.role), float(e.get("skill", 0.0)), "%s/mês" % MoneyText.usd(effective_salary), b)
		var details := HBoxContainer.new()
		details.add_theme_constant_override("separation", 8)
		var shift := String(rec.get("shift", "morning"))
		var shift_order := ["morning", "evening", "night"]
		var next_shift: String = String(shift_order[(shift_order.find(shift) + 1) % shift_order.size()])
		var shift_btn := HudButton.make("", "Turno: %s" % WorkforceSimulation.shift_name(shift), HudButton.Layout.TEXT, Vector2(0, 48))
		shift_btn.name = "Turno_" + id
		shift_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shift_btn.pressed.connect(func() -> void: on_shift.call(id, next_shift))
		details.add_child(shift_btn)
		var leave := HudButton.make("", "Férias (%.1f d)" % float(rec.get("leave_balance", 0.0)), HudButton.Layout.TEXT, Vector2(0, 48))
		leave.name = "Ferias_" + id
		leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		leave.disabled = float(rec.get("leave_balance", 0.0)) < 5.0 or int(rec.get("vacation_days", 0)) > 0
		leave.pressed.connect(func() -> void: on_vacation.call(id, 5))
		details.add_child(leave)
		parent.add_child(details)
		var schedule_row := HBoxContainer.new()
		schedule_row.add_theme_constant_override("separation", 8)
		var schedule_id := String(rec.get("schedule_id", "5x2"))
		var schedule_index := WorkSchedule.SCHEDULE_ORDER.find(schedule_id)
		var next_schedule := String(WorkSchedule.SCHEDULE_ORDER[(schedule_index + 1) % WorkSchedule.SCHEDULE_ORDER.size()])
		var hours := int(rec.get("hours_per_day", 8))
		var next_hours := 8
		for option in WorkSchedule.HOURS_OPTIONS:
			if int(option) > hours:
				next_hours = int(option)
				break
		if next_hours == hours:
			next_hours = int(WorkSchedule.HOURS_OPTIONS[0])
		var schedule_btn := HudButton.make("", "Escala: %s" % WorkSchedule.schedule_name(schedule_id), HudButton.Layout.TEXT, Vector2(0, 48))
		schedule_btn.name = "Escala_" + id
		schedule_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		schedule_btn.pressed.connect(func() -> void: on_schedule.call(id, next_schedule, hours))
		schedule_row.add_child(schedule_btn)
		var hours_btn := HudButton.make("", "Carga: %dh" % hours, HudButton.Layout.TEXT, Vector2(0, 48))
		hours_btn.name = "Carga_" + id
		hours_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hours_btn.pressed.connect(func() -> void: on_schedule.call(id, schedule_id, next_hours))
		schedule_row.add_child(hours_btn)
		parent.add_child(schedule_row)
		var weekly_hours := int(round(WorkSchedule.weekly_hours(rec)))
		parent.add_child(HudRow.make("Jornada semanal", "%dh/semana · %s" % [weekly_hours, WorkSchedule.shift_window(shift, hours)], false, 40.0))
		parent.add_child(HudRow.make("Satisfação / fadiga", "%d%% / %d%%" % [int(round(float(rec.get("satisfaction", 0.72)) * 100.0)), int(round(float(rec.get("fatigue", 0.0)) * 100.0))], false, 40.0))
	if pending != "":
		parent.add_child(_wrap(HudTheme.label("Toque em Confirmar para demitir. A rescisão custa um salário.", HudTheme.FS_SMALL, HudTheme.MUTED)))

## Candidatos do mês. Os botões ficam desativados, com o motivo, quando não dá para contratar.
static func build_hiring(parent: Control, st: CompanyState, capacity: int, on_hire: Callable) -> void:
	parent.add_child(HudRow.make("Postos livres", "%d de %d" % [maxi(0, capacity - st.employee_count()), capacity], false, 46.0))
	parent.add_child(HudRow.make("Caixa", MoneyText.usd(st.money), false, 46.0))
	parent.add_child(_wrap(HudTheme.label("Contratar custa um salário mensal de taxa. Os candidatos mudam todo mês.", HudTheme.FS_SMALL, HudTheme.MUTED)))
	var list := HrRules.candidates(st)
	if list.is_empty():
		parent.add_child(_wrap(HudTheme.label("Todos os candidatos deste mês já foram contratados.", HudTheme.FS_BODY, HudTheme.AMBER)))
		return
	for c in list:
		var id := String(c.id)
		var why := HrRules.hire_block(st, c, capacity)
		var b := HudButton.make("", "Contratar", HudButton.Layout.TEXT, Vector2(150, 56))
		b.name = "Contratar_" + id
		b.radius = 14
		b.font_size = HudTheme.FS_SMALL
		b.active = why == ""
		b.disabled = why != ""
		b.pressed.connect(func() -> void: on_hire.call(id))
		_card(parent, String(c.name), String(c.role), float(c.skill), "%s/mês" % MoneyText.usd(int(c.salary)), b, why)
