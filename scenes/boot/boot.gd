extends Control
## Arranque: Verificar recursos -> Carregar dados -> Preparar menu -> Pronto.
## O progresso é real (número de etapas concluídas e progresso do carregamento da cena); nada de porcentagem inventada.
## Falha crítica: mensagem clara com "Tentar novamente" ou "Sair". Nenhum arquivo é alterado.

const MENU := "res://scenes/menu/main_menu.tscn"
const STAGES := ["Verificando recursos", "Carregando dados", "Preparando o menu"]

var _stage: Label
var _bar: ProgressBar
var _err_box: VBoxContainer
var _err_text: Label
var _running: bool = false

func _ready() -> void:
	_build()
	get_window().content_scale_factor = HudMetrics.device_scale()
	_run()

func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.015, 0.06, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(520, 0)
	c.add_child(v)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	row.add_child(HudIconView.make("cube", 64, MainMenu.GOLD))
	row.add_child(HudTheme.label("EmpireCraft", 48, HudTheme.TEXT))
	var t := HudTheme.label("— T Y C O O N —", 22, MainMenu.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(Control.new())
	_stage = HudTheme.label("Iniciando…", HudTheme.FS_BODY, HudTheme.MUTED)
	_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_stage)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.custom_minimum_size = Vector2(0, 10)
	v.add_child(_bar)
	_err_box = VBoxContainer.new()
	_err_box.visible = false
	_err_box.add_theme_constant_override("separation", 10)
	v.add_child(_err_box)
	_err_text = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.NEG)
	_err_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_err_text.custom_minimum_size = Vector2(500, 0)
	_err_box.add_child(_err_text)
	var rb := HBoxContainer.new()
	rb.alignment = BoxContainer.ALIGNMENT_CENTER
	rb.add_theme_constant_override("separation", 12)
	_err_box.add_child(rb)
	var retry := HudButton.make("resume", "Tentar novamente", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(240, 56))
	retry.outlined = true
	retry.pressed.connect(_run)
	rb.add_child(retry)
	var quit := HudButton.make("exit", "Sair", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(160, 56))
	quit.outlined = true
	quit.pressed.connect(func() -> void: get_tree().quit())
	rb.add_child(quit)

func _set_stage(i: int, frac: float = 0.0) -> void:
	_stage.text = "%s… (%d/%d)" % [STAGES[i], i + 1, STAGES.size()]
	_bar.value = (float(i) + clampf(frac, 0.0, 1.0)) / float(STAGES.size())

func _run() -> void:
	if _running:
		return
	_running = true
	_err_box.visible = false
	UserSettings.load_all()
	var report := AssetHealthReport.new()
	_set_stage(0)
	await get_tree().process_frame
	StartupCheck.check_resources(report)
	_set_stage(1)
	await get_tree().process_frame
	StartupCheck.check_data(report)
	StartupCheck.check_saves(report, SaveManager.new())
	for l in report.lines():
		print("[boot] " + l)
	BootContext.report = report
	if report.has_critical():
		_fail(report)
		return
	_set_stage(2)
	ResourceLoader.load_threaded_request(MENU)
	var prog: Array = []
	while true:
		var st := ResourceLoader.load_threaded_get_status(MENU, prog)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_set_stage(2, float(prog[0]) if prog.size() > 0 else 0.0)
			await get_tree().process_frame
			continue
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			break
		report.add(MENU, AssetHealthReport.Severity.CRITICAL, "Não foi possível carregar o menu.", "tentar novamente ou reinstalar")
		_fail(report)
		return
	_bar.value = 1.0
	_stage.text = "Pronto"
	BootContext.ready = true
	_running = false
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(MENU) as PackedScene)

func _fail(report: AssetHealthReport) -> void:
	_running = false
	_stage.text = "Não foi possível iniciar o jogo"
	var lines: Array[String] = []
	for e in report.criticals():
		lines.append("• %s (%s). Sugestão: %s" % [e.message, e.resource, e.action])
	_err_text.text = "\n".join(lines)
	_err_box.visible = true
