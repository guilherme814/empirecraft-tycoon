extends RefCounted
## Estado da empresa, relógio, calendário, cenário inicial e pureza do domínio.

static func _files(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		_files(dir + "/" + sub, out)

static func run(t) -> void:
	var st := CompanyState.new()
	st.start_year = 2027
	st.start_month = 1
	st.start_day = 1
	t.eq(st.day_label(), "Dia 1", "primeiro dia")
	t.eq(st.month_label(), "Jan, 2027", "mês inicial")
	st.day_index = 30
	t.eq(st.date_today(), Vector3i(2027, 1, 31), "31 de janeiro")
	st.day_index = 31
	t.eq(st.date_today(), Vector3i(2027, 2, 1), "virada de mês")
	st.day_index = 365
	t.eq(st.date_today(), Vector3i(2028, 1, 1), "virada de ano")
	t.ok(CompanyState.is_leap(2028) and not CompanyState.is_leap(2100) and CompanyState.is_leap(2000), "anos bissextos")
	t.eq(CompanyState.days_in_month(2028, 2), 29, "fevereiro bissexto")
	t.eq(st.civil_date(365 + 59), Vector3i(2028, 2, 29), "29/02/2028")
	# relógio
	var s := GameSession.new()
	s.seconds_per_day = 2.0
	s.tick(1.9)
	t.eq(s.state.day_index, 0, "ainda no primeiro dia")
	s.tick(0.2)
	t.eq(s.state.day_index, 1, "um dia passou")
	s.cmd_set_speed(3)
	s.tick(2.0)
	t.eq(s.state.day_index, 4, "3x avança 3 dias em 2 s")
	s.cmd_toggle_pause()
	s.tick(10.0)
	t.eq(s.state.day_index, 4, "pausado não avança")
	t.ok(s.state.paused, "estado pausado")
	s.cmd_set_speed(2)
	t.ok(not s.state.paused and s.state.speed == 2, "escolher velocidade retoma")
	s.cmd_set_speed(7)
	t.eq(s.state.speed, 2, "velocidade inválida ignorada")
	# dinheiro só muda por variação diária real
	var m := GameSession.new()
	m.state.money = 1000
	m.state.advance_day()
	t.eq(m.state.money, 1000, "sem economia, o caixa não muda sozinho")
	m.state.daily_delta = 50
	m.state.advance_day()
	t.eq(m.state.money, 1050, "variação diária aplicada")
	# funcionários e notificações
	var e := CompanyState.new()
	e.hire_existing("a", "Ana", "Recepcionista")
	e.hire_existing("a", "Ana", "Recepcionista")
	t.eq(e.employee_count(), 1, "mesmo funcionário não duplica")
	e.notify("T", "x")
	t.eq(e.unread_count(), 1, "uma notificação não lida")
	e.mark_all_read()
	t.eq(e.unread_count(), 0, "lidas")
	# cenário inicial
	var sess := ScenarioLoader.load_session()
	t.eq(sess.state.start_year, 2027, "cenário: ano inicial")
	t.ok(sess.state.money > 0, "cenário: capital inicial")
	t.eq(sess.state.stock_price < 0.0, true, "sem cotação de ações enquanto não houver mercado")
	t.eq(sess.state.research_count, 0, "sem pesquisas inventadas")
	t.eq(sess.state.unread_count(), 1, "notificação de boas-vindas")
	# pureza do domínio
	var files: Array[String] = []
	_files("res://domain", files)
	t.ok(files.size() >= 1, "há código no domínio")
	for f in files:
		var src := FileAccess.get_file_as_string(f)
		for bad in ["extends Node", "extends Control", "extends CanvasLayer", "FileAccess", "DirAccess", "get_tree(", "Input."]:
			t.ok(src.find(bad) == -1, "domínio puro: %s não pode conter '%s'" % [f, bad])
	var app: Array[String] = []
	_files("res://application", app)
	for f in app:
		var src2 := FileAccess.get_file_as_string(f)
		for bad2 in ["presentation/", "res://world", "res://scenes", "extends Control", "extends CanvasLayer"]:
			t.ok(src2.find(bad2) == -1, "aplicação não depende de apresentação/mundo: %s '%s'" % [f, bad2])
