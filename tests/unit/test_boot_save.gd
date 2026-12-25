extends RefCounted
## Arranque (relatório de saúde, verificações), SaveManager (atômico, versionado, tolerante a corrupção) e preferências.

static func _tmpdir() -> String:
	return "user://tests_saves_%d" % (randi() % 1000000)

static func _rm_dir(d: String) -> void:
	var da := DirAccess.open(d)
	if da == null:
		return
	for f in da.get_files():
		da.remove(f)
	DirAccess.remove_absolute(d)

static func run(t) -> void:
	_run_report(t)
	_run_startup(t)
	_run_saves(t)
	_run_settings(t)

static func _run_report(t) -> void:
	t.eq(str(ProjectSettings.get_setting("application/run/main_scene")), "res://scenes/boot/boot.tscn", "o jogo abre pela tela de arranque")
	var r := AssetHealthReport.new()
	t.ok(not r.has_critical(), "relatório vazio não é crítico")
	r.add("res://a", AssetHealthReport.Severity.WARNING, "falta a", "fallback")
	t.ok(not r.has_critical(), "aviso não bloqueia")
	r.add("res://b", AssetHealthReport.Severity.CRITICAL, "falta b", "reinstalar")
	t.ok(r.has_critical() and r.criticals().size() == 1, "crítico bloqueia")
	t.eq(r.count(AssetHealthReport.Severity.WARNING), 1, "contagem de avisos")
	t.eq(r.lines().size(), 2, "linhas de log")
	t.ok(r.summary().contains("1 crítica"), "resumo legível")

static func _run_startup(t) -> void:
	var ok := AssetHealthReport.new()
	StartupCheck.check_resources(ok)
	t.ok(not ok.has_critical(), "recursos reais do projeto presentes: " + ok.summary())
	StartupCheck.check_data(ok)
	t.ok(not ok.has_critical(), "dados reais válidos")
	var bad := AssetHealthReport.new()
	StartupCheck.check_resources(bad, [{"path": "res://nao/existe.tscn", "what": "cena inventada"}],
		[{"path": "res://nao/existe.png", "what": "imagem opcional", "fallback": "sem imagem"}])
	t.ok(bad.has_critical(), "recurso essencial ausente é crítico")
	t.eq(bad.count(AssetHealthReport.Severity.WARNING), 1, "recurso opcional ausente vira aviso com fallback")
	t.ok(String(bad.entries[1].action).contains("sem imagem"), "ação cita o fallback")
	# JSON inválido
	var dir := _tmpdir()
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + "/quebrado.json", FileAccess.WRITE)
	f.store_string("{ isto nao e json")
	f.close()
	var jr := AssetHealthReport.new()
	StartupCheck.check_data(jr, [dir + "/quebrado.json"])
	t.eq(jr.entries.size(), 1, "JSON inválido registrado")
	_rm_dir(dir)

static func _run_saves(t) -> void:
	var dir := _tmpdir()
	var m := SaveManager.new(dir)
	t.eq(m.list().size(), 0, "sem pasta, lista vazia")
	t.ok(m.latest_valid().is_empty(), "sem saves, nada para continuar")
	t.ok(SaveManager.valid_slot("c123_ab-9") and not SaveManager.valid_slot("../x") and not SaveManager.valid_slot("a/b")
		and not SaveManager.valid_slot("") and not SaveManager.valid_slot("a.b"), "validação do identificador")
	var meta := {"company": "Nova Tech", "country": "Brasil", "region": "São Paulo", "owner": "Luis"}
	var data := {"money": 200000, "day": 12, "employees": [], "ratio": 0.5}
	var w := m.write("c1_aaaa", meta, data, 1000)
	t.ok(w.ok, "grava: " + str(w.error))
	var r := m.read("c1_aaaa")
	t.ok(r.ok, "lê de volta: " + str(r.error))
	t.eq(r.meta.company, "Nova Tech", "metadados preservados")
	t.eq(int(r.data.money), 200000, "dados preservados (número convertido com int)")
	t.eq(int(r.saved_at), 1000, "data do save")
	# regravar substitui sem deixar .tmp/.bak
	t.ok(m.write("c1_aaaa", meta, {"money": 150000, "day": 13, "employees": [], "ratio": 0.5}, 2000).ok, "regrava")
	t.eq(int(m.read("c1_aaaa").data.money), 150000, "regravação vale")
	var d := DirAccess.open(dir)
	var leftovers := 0
	for fn in d.get_files():
		if fn.ends_with(".tmp") or fn.ends_with(".bak"):
			leftovers += 1
	t.eq(leftovers, 0, "sem restos temporários após gravar")
	# mais recente primeiro
	t.ok(m.write("c2_bbbb", {"company": "Outra"}, {"money": 1}, 3000).ok, "segundo save")
	var l := m.list()
	t.eq(l.size(), 2, "dois saves listados")
	t.eq(String(l[0].slot), "c2_bbbb", "ordenados do mais recente")
	t.eq(String(m.latest_valid().slot), "c2_bbbb", "Continuar usa o mais recente válido")
	# corrompido: não derruba, é listado como inválido e o arquivo permanece intacto
	var cp := dir + "/c3_cccc.json"
	var cf := FileAccess.open(cp, FileAccess.WRITE)
	cf.store_string("{\"format_version\": 1, \"meta\": {")
	cf.close()
	var before := FileAccess.get_file_as_string(cp)
	var l2 := m.list()
	t.eq(l2.size(), 3, "corrompido aparece na lista")
	var found := false
	for e in l2:
		if e.slot == "c3_cccc":
			found = true
			t.ok(not e.valid and String(e.error) != "", "marcado inválido com motivo")
	t.ok(found, "entrada do corrompido")
	t.eq(String(m.latest_valid().slot), "c2_bbbb", "corrompido não vira 'mais recente'")
	t.eq(FileAccess.get_file_as_string(cp), before, "arquivo corrompido não foi alterado")
	# adulterado: soma de verificação
	var tp := dir + "/c1_aaaa.json"
	var txt := FileAccess.get_file_as_string(tp).replace("150000", "999999")
	var tf := FileAccess.open(tp, FileAccess.WRITE)
	tf.store_string(txt)
	tf.close()
	var tr := m.read("c1_aaaa")
	t.ok(not tr.ok and String(tr.error).contains("soma"), "adulteração detectada pela soma de verificação")
	# versão mais nova
	var nv := FileAccess.open(dir + "/c4_dddd.json", FileAccess.WRITE)
	nv.store_string("{\"format_version\": 99, \"meta\": {}, \"data\": {}}")
	nv.close()
	var nr := m.read("c4_dddd")
	t.ok(not nr.ok and String(nr.error).contains("mais nova"), "versão futura recusada com mensagem clara")
	# interrompido: um .tmp solto não é save
	var tmpf := FileAccess.open(dir + "/c5_eeee.json.tmp", FileAccess.WRITE)
	tmpf.store_string("meio")
	tmpf.close()
	var names: Array = []
	for e in m.list():
		names.append(e.slot)
	t.ok(not names.has("c5_eeee.json") and not names.has("c5_eeee"), ".tmp de gravação interrompida é ignorado")
	# relatório de arranque: saves inválidos viram avisos
	var rep := AssetHealthReport.new()
	StartupCheck.check_saves(rep, m)
	t.ok(rep.count(AssetHealthReport.Severity.WARNING) >= 2 and not rep.has_critical(), "saves ruins são avisos, não bloqueiam")
	# identificador malicioso
	t.ok(not m.write("../fora", {}, {}).ok, "não grava fora da pasta")
	t.ok(m.delete("c2_bbbb") and m.read("c2_bbbb").error == "arquivo não encontrado", "apagar um save")
	_rm_dir(dir)

static func _run_settings(t) -> void:
	var p := "user://tests_settings_%d.cfg" % (randi() % 1000000)
	var q0 := UserSettings.quality_level
	var m0 := UserSettings.reduce_motion
	UserSettings.quality_level = 2
	UserSettings.reduce_motion = true
	t.ok(UserSettings.save_all(p), "grava preferências")
	UserSettings.quality_level = -1
	UserSettings.reduce_motion = false
	UserSettings.load_all(p)
	t.eq(UserSettings.quality_level, 2, "qualidade restaurada")
	t.ok(UserSettings.reduce_motion, "reduzir movimento restaurado")
	t.eq(UserSettings.effective_quality(), 2, "nível efetivo")
	UserSettings.quality_level = -1
	t.eq(UserSettings.effective_quality(), QualityProfile.default_level(), "automático usa o padrão do aparelho")
	DirAccess.remove_absolute(p)
	UserSettings.load_all("user://nao_existe.cfg")   # ausência não quebra
	UserSettings.quality_level = q0
	UserSettings.reduce_motion = m0
