extends Control

var _autosave_label: Label
var _sfx_label: Label
var _music_label: Label
var _upd_label: Label
var _http: HTTPRequest
var _manifest: Dictionary = {}
var _upd_btn: Button
var _upd_download_btn: Button
var _upd_status_label: Label
var _upd_notes_label: Label
var _upd_progress: ProgressBar
const PRIVACY_URL := "https://github.com/guilherme814/empirecraft-tycoon/blob/main/docs/PRIVACY.md"

func _ready() -> void:
	theme = Palette.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UI.background())
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var root := UI.vbox(14)
	root.custom_minimum_size = Vector2(900, 0)
	center.add_child(root)
	root.add_child(UI.heading("Configurações"))
	var sc := UI.scroll()
	sc.custom_minimum_size = Vector2(900, 800)    # lista rolável; o "Voltar" fica sempre visível embaixo
	root.add_child(sc)
	var v := UI.vbox(20)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)

	var card := UI.card()
	v.add_child(card)
	var cv := UI.vbox(14)
	card.add_child(cv)
	cv.add_child(UI.label("Salvamento automático (dias de jogo)", 28))
	var row := UI.hbox(12)
	cv.add_child(row)
	row.add_child(UI.button("−", func(): _change(-10), "normal", 80, 100))
	_autosave_label = UI.label("", 32, Palette.ACCENT)
	_autosave_label.custom_minimum_size = Vector2(260, 0)
	_autosave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_autosave_label)
	row.add_child(UI.button("+", func(): _change(10), "normal", 80, 100))
	cv.add_child(UI.wrap("0 desliga. O jogo também salva ao sair do app."))

	var gcard := UI.card()
	v.add_child(gcard)
	var gv := UI.vbox(10)
	gcard.add_child(gv)
	gv.add_child(UI.label("Gráficos", 28))
	var grow := UI.hbox(10)
	gv.add_child(grow)
	for opt in [["eco", "Econômico"], ["bal", "Equilibrado"], ["high", "Alto"]]:
		var gid: String = opt[0]
		var gb := UI.button(opt[1], func():
			Saves.gfx = gid
			Saves.save_settings()
			get_tree().reload_current_scene(), "primary" if Saves.gfx == gid else "normal", 72)
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grow.add_child(gb)
	gv.add_child(UI.wrap("Econômico poupa bateria (sem efeitos de partículas e sombras de painel). Alto usa mais suavização e brilho.", 21))

	gv.add_child(UI.label("Diagnóstico de desempenho", 24, Palette.MUTED))
	var dbtn := UI.button("", func(): pass, "normal", 72)
	dbtn.text = "Ligado" if Saves.diag else "Desligado"
	dbtn.pressed.connect(func():
		Diag.set_enabled(not Saves.diag)
		dbtn.text = "Ligado" if Saves.diag else "Desligado")
	gv.add_child(dbtn)
	gv.add_child(UI.wrap("Mostra FPS, memória e resolução real do 3D no canto da tela. Útil para me mandar uma captura do seu aparelho.", 21))

	var audio := UI.card()
	v.add_child(audio)
	var av := UI.vbox(14)
	audio.add_child(av)
	av.add_child(UI.label("Áudio", 28))
	_sfx_label = UI.label("", 30, Palette.ACCENT)
	_music_label = UI.label("", 30, Palette.ACCENT)
	av.add_child(_volume_row("Efeitos", _sfx_label, func(d): Sfx.set_sfx_volume(Saves.sfx_volume + d); Sfx.play("click"); _update()))
	av.add_child(_volume_row("Música", _music_label, func(d): Sfx.set_music_volume(Saves.music_volume + d); _update()))

	var up := UI.card()
	v.add_child(up)
	var uv := UI.vbox(14)
	up.add_child(uv)
	var update_head := UI.hbox(12)
	uv.add_child(update_head)
	update_head.add_child(UI.icon("nav_system", 42, Palette.ACCENT))
	var update_title := UI.vbox(2)
	update_head.add_child(update_title)
	update_title.add_child(UI.label("CENTRAL DE ATUALIZAÇÕES", 27, Palette.ACCENT))
	update_title.add_child(UI.wrap("Canal oficial · Device Empire", 21))
	uv.add_child(UI.label("Sua instalação", 24))
	uv.add_child(UI.kv("Versão instalada", "v%s" % Rules.VERSION, Palette.ACCENT, 23))
	uv.add_child(UI.kv("Código Android", str(Rules.VERSION_CODE), Palette.MUTED, 23))
	_upd_status_label = UI.wrap("Pronto para verificar. A consulta é opcional e o jogo continua funcionando offline.", 22, Palette.MUTED)
	uv.add_child(_upd_status_label)
	_upd_progress = UI.bar(0.0, Palette.ACCENT, 10)
	_upd_progress.visible = false
	uv.add_child(_upd_progress)
	_upd_notes_label = UI.wrap("As notas da versão e os requisitos de compatibilidade aparecerão aqui após a verificação.", 21)
	uv.add_child(_upd_notes_label)
	var update_actions := UI.vbox(9)
	uv.add_child(update_actions)
	_upd_btn = UI.button("Verificar atualizações", _check_update, "primary", 82)
	update_actions.add_child(_upd_btn)
	_upd_download_btn = UI.button("Baixar atualização", _open_update_download, "normal", 78)
	_upd_download_btn.disabled = true
	update_actions.add_child(_upd_download_btn)
	update_actions.add_child(UI.button("Abrir página oficial de versões", func(): OS.shell_open(Updater.RELEASE_URL), "normal", 72))
	uv.add_child(UI.label("Instalação segura no Android", 24, Palette.ACCENT))
	uv.add_child(UI.wrap("Depois de baixar, abra o APK. Se o Android bloquear, escolha Configurações no aviso e permita instalações desta fonte para o navegador ou gerenciador de arquivos. Volte ao instalador e confirme.", 21))
	uv.add_child(UI.wrap("O Android só aceita atualização quando o identificador do pacote e a assinatura são os mesmos e o código da nova versão é maior. Não desinstale para contornar um conflito: isso pode apagar os saves.", 21, Palette.WARNING))
	_http = HTTPRequest.new()
	_http.timeout = 25.0
	_http.max_redirects = 5
	add_child(_http)
	_http.request_completed.connect(_on_manifest)

	var about := UI.card()
	v.add_child(about)
	var abv := UI.vbox(10)
	about.add_child(abv)
	abv.add_child(UI.label("Sobre e privacidade", 28))
	abv.add_child(UI.wrap("Device Empire funciona offline. Seus saves ficam só neste aparelho; o jogo não coleta nem envia dados pessoais. A única conexão é a verificação opcional de atualização.", 22))
	abv.add_child(UI.wrap("Feito com Godot Engine (licença MIT) e fonte Poppins (SIL Open Font License).", 21))
	abv.add_child(UI.button("Política de privacidade", func(): OS.shell_open(PRIVACY_URL), "normal", 72))

	var danger := UI.button("Apagar campanha salva", func(): _delete(false), "danger", 84)
	danger.disabled = not Saves.has_save(false)
	v.add_child(danger)
	var danger2 := UI.button("Apagar sandbox salvo", func(): _delete(true), "danger", 84)
	danger2.disabled = not Saves.has_save(true)
	v.add_child(danger2)
	root.add_child(UI.button("Voltar", func(): get_tree().change_scene_to_file("res://src/scenes/MainMenu.tscn"), "primary", 90))
	_update()

func _check_update() -> void:
	if _http == null or _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	_manifest = {}
	_upd_download_btn.disabled = true
	_upd_btn.disabled = true
	_upd_btn.text = "Verificando…"
	_upd_status_label.text = "Conectando ao servidor oficial e validando o manifesto…"
	_upd_notes_label.text = "Nenhum arquivo será instalado durante esta verificação."
	_upd_progress.visible = true
	_upd_progress.value = 0.0
	var err := _http.request(Updater.MANIFEST_URL, ["Cache-Control: no-cache"])
	if err != OK:
		_set_update_error("Não foi possível iniciar a consulta (código %d)." % err)

func _on_manifest(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_upd_btn.disabled = false
	_upd_btn.text = "Verificar novamente"
	_upd_progress.visible = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_set_update_error("Servidor indisponível ou sem conexão. Você pode continuar jogando normalmente.")
		return
	if body.size() > 16384:
		_set_update_error("O manifesto excedeu o limite de segurança e foi recusado.")
		return
	var m := Updater.parse_manifest(body.get_string_from_utf8())
	if m.is_empty():
		_set_update_error("Manifesto inválido. Nenhum download foi iniciado.")
		return
	if not Updater.is_newer(str(m.version), Rules.VERSION):
		if int(m.code) <= Rules.VERSION_CODE:
			_upd_status_label.text = "Seu jogo já está atualizado."
		else:
			_set_update_error("O código da versão remota não corresponde à sequência de versões. A atualização foi bloqueada.")
		_upd_notes_label.text = "Instalado: v%s (%d) · Canal: %s" % [Rules.VERSION, Rules.VERSION_CODE, str(m.channel).to_upper()]
		return
	if not Updater.is_newer_build(int(m.code), Rules.VERSION_CODE):
		_set_update_error("A versão informada não possui um código Android superior. Por segurança, não será oferecida.")
		return
	if not Updater.is_hex_digest(str(m.signer_sha256)):
		_set_update_error("Esta publicação não informa o certificado de assinatura. A atualização foi bloqueada por segurança.")
		return
	_manifest = m
	_upd_status_label.text = "Nova versão disponível · v%s" % str(m.version)
	_upd_notes_label.text = "CANAL: %s\nCÓDIGO: %d\nPACOTE: %s\nTAMANHO: %s\n\nNOVIDADES\n%s\n\nAssinatura oficial (SHA-256): %s" % [
		str(m.channel).to_upper(), int(m.code), str(m.package_name),
		_format_apk_size(int(m.apk_size)) if int(m.apk_size) > 0 else "Informado na página de versões",
		str(m.notes), str(m.sha256), str(m.signer_sha256).substr(0, 24) + "…"]
	_upd_download_btn.disabled = false
	_upd_download_btn.text = "Baixar v%s" % str(m.version)

func _open_update_download() -> void:
	if _manifest.is_empty():
		return
	OS.shell_open(str(_manifest.apk_url))
	_upd_status_label.text = "Download encaminhado ao navegador. Após concluir, abra o APK e confirme a instalação no Android."

func _set_update_error(message: String) -> void:
	_upd_status_label.text = message
	_upd_notes_label.text = "Nenhuma alteração foi feita no aplicativo ou nos seus arquivos salvos."
	_upd_progress.visible = false
	_upd_btn.disabled = false
	_upd_btn.text = "Tentar novamente"
	_upd_download_btn.disabled = true

func _format_apk_size(size_bytes: int) -> String:
	if size_bytes >= 1073741824:
		return "%.2f GB" % (float(size_bytes) / 1073741824.0)
	return "%.1f MB" % (float(size_bytes) / 1048576.0)

func _change(delta: int) -> void:
	Saves.autosave_days = clampi(Saves.autosave_days + delta, 0, 360)
	Saves.save_settings()
	_update()

func _volume_row(title: String, value_label: Label, change: Callable) -> HBoxContainer:
	var row := UI.hbox(12)
	var l := UI.label(title, 28, Palette.MUTED)
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	row.add_child(UI.button("−", func(): change.call(-1), "normal", 72, 100, "", ""))
	value_label.custom_minimum_size = Vector2(110, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value_label)
	row.add_child(UI.button("+", func(): change.call(1), "normal", 72, 100, "", ""))
	return row

func _update() -> void:
	_autosave_label.text = "desligado" if Saves.autosave_days == 0 else "a cada %d dias" % Saves.autosave_days
	_sfx_label.text = "%d / 10" % Saves.sfx_volume
	_music_label.text = "%d / 10" % Saves.music_volume

func _delete(sandbox: bool) -> void:
	Saves.delete_save(sandbox)
	get_tree().change_scene_to_file("res://src/scenes/MainMenu.tscn")
