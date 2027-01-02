extends RefCounted
## Relógio visual do dia (DayCycle): noite suave, luz dourada, altura do sol, avanço com pausa e velocidade.

static func run(t) -> void:
	_night(t)
	_sun(t)
	_clock(t)
	_fixed_modes(t)

static func _night(t) -> void:
	t.near(DayCycle.night_factor(12.0), 0.0, "meio-dia é dia pleno")
	t.near(DayCycle.night_factor(0.0), 1.0, "meia-noite é noite plena")
	t.near(DayCycle.night_factor(23.5), 1.0, "23:30 é noite plena")
	t.near(DayCycle.night_factor(3.0), 1.0, "03:00 é noite plena")
	var prev := 1.0
	var mono := true
	for i in 21:
		var h := DayCycle.DAWN_FROM + (DayCycle.DAWN_TO - DayCycle.DAWN_FROM) * float(i) / 20.0
		var n := DayCycle.night_factor(h)
		if n > prev + 0.0001:
			mono = false
		prev = n
	t.ok(mono, "o amanhecer só clareia (fator nunca sobe)")
	prev = 0.0
	mono = true
	for i in 21:
		var h2 := DayCycle.DUSK_FROM + (DayCycle.DUSK_TO - DayCycle.DUSK_FROM) * float(i) / 20.0
		var n2 := DayCycle.night_factor(h2)
		if n2 < prev - 0.0001:
			mono = false
		prev = n2
	t.ok(mono, "o anoitecer só escurece (fator nunca desce)")
	var mid := DayCycle.night_factor((DayCycle.DUSK_FROM + DayCycle.DUSK_TO) * 0.5)
	t.ok(mid > 0.3 and mid < 0.7, "no meio do anoitecer o fator fica no meio (%.2f)" % mid)
	t.near(DayCycle.night_factor(36.0), DayCycle.night_factor(12.0), "hora 36 equivale a 12 (volta do relógio)")
	t.near(DayCycle.night_factor(-1.0), DayCycle.night_factor(23.0), "hora negativa equivale a 23")

static func _sun(t) -> void:
	t.ok(DayCycle.sun_elevation(12.5) > 55.0, "sol alto ao meio-dia (%.0f°)" % DayCycle.sun_elevation(12.5))
	t.ok(DayCycle.sun_elevation(7.0) < 25.0, "sol baixo ao amanhecer (%.0f°)" % DayCycle.sun_elevation(7.0))
	t.ok(DayCycle.sun_elevation(12.5) > DayCycle.sun_elevation(16.0) and DayCycle.sun_elevation(16.0) > DayCycle.sun_elevation(18.0), "o sol desce da tarde para o pôr do sol")
	t.near(DayCycle.sun_elevation(23.0), 25.0, "à noite a luz vem de uma lua fixa a 25°")
	t.ok(DayCycle.golden_factor(6.8) > 0.55 and DayCycle.golden_factor(18.2) > 0.55, "luz dourada no nascer e no pôr do sol")
	t.near(DayCycle.golden_factor(12.0), 0.0, "sem luz dourada ao meio-dia")
	t.near(DayCycle.golden_factor(1.0), 0.0, "sem luz dourada de madrugada")
	t.ok(DayCycle.golden_factor(6.8) <= 0.8 + 0.0001, "a luz dourada do ciclo é mais sutil que a do menu (1,0)")

static func _clock(t) -> void:
	# a 1x um dia inteiro leva CYCLE_SECONDS
	var h := DayCycle.START_HOUR
	h = DayCycle.advance(h, DayCycle.CYCLE_SECONDS, 1, false)
	t.near(h, DayCycle.START_HOUR, "um ciclo inteiro a 1x volta à mesma hora")
	t.near(DayCycle.advance(0.0, DayCycle.CYCLE_SECONDS / 24.0, 1, false), 1.0, "CYCLE_SECONDS/24 s a 1x = 1 hora")
	t.near(DayCycle.advance(0.0, DayCycle.CYCLE_SECONDS / 24.0, 4, false), 4.0, "a 4x passa 4 horas")
	t.near(DayCycle.advance(10.0, 100.0, 4, true), 10.0, "pausado, a hora não anda")
	t.ok(DayCycle.advance(23.9, 10.0, 1, false) < 24.0, "a hora sempre fica entre 0 e 24")
	t.ok(DayCycle.label(9.5) == "09:30", "rótulo 09:30")
	t.ok(DayCycle.label(23.99) == "23:59", "rótulo 23:59")
	t.ok(DayCycle.label(0.0) == "00:00", "rótulo 00:00")

static func _fixed_modes(t) -> void:
	t.near(DayCycle.night_factor(DayCycle.HOUR_DAY), 0.0, "a hora do modo Dia é dia pleno")
	t.near(DayCycle.night_factor(DayCycle.HOUR_NIGHT), 1.0, "a hora do modo Noite é noite plena")
	t.near(DayCycle.golden_factor(DayCycle.HOUR_DAY), 0.0, "o modo Dia não tem luz dourada")
	# o time-lapse sempre anda para a frente, passando pela meia-noite se preciso, e termina exatamente na meta
	var h := DayCycle.HOUR_NIGHT
	var steps := 0
	while absf(h - DayCycle.HOUR_DAY) > 0.001 and steps < 2000:
		var before := h
		h = DayCycle.step_toward(h, DayCycle.HOUR_DAY, 0.05)
		t.ok(fposmod(h - before, 24.0) <= 7.0 * 0.05 + 0.0001, "passo do time-lapse não passa da taxa")
		steps += 1
		if steps > 1:
			pass
	t.near(h, DayCycle.HOUR_DAY, "a noite volta ao dia e para na hora exata")
	t.ok(steps < 400, "o time-lapse de 17 h leva poucos segundos (%d passos de 0,05 s)" % steps)
	t.near(DayCycle.step_toward(16.0, 16.0, 1.0), 16.0, "já na meta, não anda")
	t.ok(DayCycle.target_hour(DayCycle.Mode.DAY) == DayCycle.HOUR_DAY and DayCycle.target_hour(DayCycle.Mode.NIGHT) == DayCycle.HOUR_NIGHT, "metas dos modos fixos")
	t.ok(DayCycle.mode_name(DayCycle.Mode.AUTO) == "Auto" and DayCycle.mode_name(DayCycle.Mode.DAY) == "Dia" and DayCycle.mode_name(DayCycle.Mode.NIGHT) == "Noite", "nomes dos modos")
