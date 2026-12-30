class_name ReleaseCenter
extends Control
## Centro unificado de releases, avisos oficiais e diários, compartilhado pelo menu e pela HUD.
signal closed()
var _panel: PanelContainer
var _status: Label
var _version: Label
var _feed: VBoxContainer
var _filter := "all"
var _stable_button: HudButton
var _beta_button: HudButton
var _refresh_button: HudButton

func build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.name = "Backdrop"
	shade.color = Color(0.005, 0.018, 0.028, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.name = "ReleasePanel"
	_panel.add_theme_stylebox_override("panel", HudTheme.panel(24, HudTheme.GLASS_DEEP))
	add_child(_panel)
	var outer := MarginContainer.new()
	for pair in [["margin_left",18],["margin_right",18],["margin_top",16],["margin_bottom",16]]:
		outer.add_theme_constant_override(String(pair[0]), int(pair[1]))
	_panel.add_child(outer)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	outer.add_child(v)
	var header := HBoxContainer.new()
	v.add_child(header)
	var heading := HudTheme.label("Novidades e atualizações", HudTheme.FS_TITLE, HudTheme.TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var close := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(52, 52))
	close.pressed.connect(close_center)
	header.add_child(close)
	_version = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	v.add_child(_version)
	_status = HudTheme.label("", HudTheme.FS_BODY, HudTheme.TEXT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status)
	var actions := HBoxContainer.new()
	v.add_child(actions)
	_refresh_button = HudButton.make("resume", "Verificar agora", HudButton.Layout.TEXT, Vector2(0, 48))
	_refresh_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh_button.pressed.connect(_check_updates)
	actions.add_child(_refresh_button)
	var page := HudButton.make("info", "Página oficial", HudButton.Layout.TEXT, Vector2(0, 48))
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.pressed.connect(_open_release_page)
	actions.add_child(page)
	v.add_child(HudTheme.separator())
	var channel_row := HBoxContainer.new()
	v.add_child(channel_row)
	channel_row.add_child(HudTheme.label("Canal:", HudTheme.FS_SMALL, HudTheme.MUTED))
	_stable_button = HudButton.make("", "Estável", HudButton.Layout.TEXT, Vector2(110, 42))
	_stable_button.pressed.connect(func() -> void: _set_channel("stable"))
	channel_row.add_child(_stable_button)
	_beta_button = HudButton.make("", "Beta", HudButton.Layout.TEXT, Vector2(90, 42))
	_beta_button.pressed.connect(func() -> void: _set_channel("beta"))
	channel_row.add_child(_beta_button)
	var filters := HBoxContainer.new()
	v.add_child(filters)
	for spec in [["all","Tudo"],["unread","Não lidas"],["updates","Atualizações"],["devlog","Diários"]]:
		var b := HudButton.make("list", String(spec[1]), HudButton.Layout.TEXT, Vector2(0, 42))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var filter_id := String(spec[0])
		b.pressed.connect(func() -> void:
			_filter = filter_id
			_refresh_feed())
		filters.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.name = "FeedScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TouchScroll.apply(scroll)
	v.add_child(scroll)
	_feed = VBoxContainer.new()
	_feed.add_theme_constant_override("separation", 8)
	_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_feed)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(footer)
	var read_all := HudButton.make("resume", "Marcar tudo como lido", HudButton.Layout.TEXT, Vector2(220, 44))
	read_all.pressed.connect(_mark_all_read)
	footer.add_child(read_all)
	var manager := _manager()
	if manager != null and not manager.is_connected("changed", Callable(self, "_refresh")):
		manager.connect("changed", Callable(self, "_refresh"))
	_refresh()
	_layout()

func open_center() -> void:
	visible = true
	_refresh()

func close_center() -> void:
	visible = false
	closed.emit()

func apply_layout() -> void:
	_layout()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()

func _layout() -> void:
	if _panel == null or not is_inside_tree():
		return
	var vp := get_viewport_rect().size
	var width := minf(860.0, maxf(300.0, vp.x - 24.0))
	var height := minf(760.0, maxf(360.0, vp.y - 24.0))
	_panel.position = (vp - Vector2(width, height)) * 0.5
	_panel.size = Vector2(width, height)

func _refresh() -> void:
	if _status == null:
		return
	var manager := _manager()
	if manager == null:
		_version.text = "Informações locais de atualização indisponíveis neste contexto."
		_status.text = "A central de novidades será ativada quando o serviço de atualizações estiver carregado."
		_refresh_button.disabled = true
		_refresh_feed()
		return
	var snap: Dictionary = manager.call("snapshot")
	var channel := String(snap.channel)
	_version.text = "Instalada: %s   ·   Disponível: %s   ·   %d novidade(s) não lida(s)" % [String(snap.current_version), String(snap.latest_version), int(snap.unread_count)]
	if bool(snap.update_required):
		_status.text = "ATUALIZAÇÃO OBRIGATÓRIA — " + String(snap.message)
		_status.add_theme_color_override("font_color", HudTheme.NEG)
	elif bool(snap.update_available):
		_status.text = "NOVA VERSÃO DISPONÍVEL — " + String(snap.message)
		_status.add_theme_color_override("font_color", HudTheme.AMBER)
	elif String(snap.network_status) == "offline":
		_status.text = "MODO OFFLINE — " + String(snap.message)
		_status.add_theme_color_override("font_color", HudTheme.MUTED)
	else:
		_status.text = "VERSÃO ATUALIZADA — " + String(snap.message)
		_status.add_theme_color_override("font_color", HudTheme.POS)
	_refresh_button.disabled = bool(snap.checking)
	_refresh_button.caption = "Verificando…" if bool(snap.checking) else "Verificar agora"
	_refresh_button.tooltip_text = _refresh_button.caption
	_stable_button.active = channel == "stable"
	_beta_button.active = channel == "beta"
	_refresh_feed()

func _refresh_feed() -> void:
	if _feed == null:
		return
	for child in _feed.get_children():
		_feed.remove_child(child)
		child.queue_free()
	var manager := _manager()
	if manager == null:
		_feed.add_child(HudTheme.label("O serviço de novidades ainda não está disponível.", HudTheme.FS_BODY, HudTheme.MUTED))
		return
	var rows: Array = manager.call("get_items", _filter, 60)
	if rows.is_empty():
		var empty := HudTheme.label("Não há novidades nesta categoria. As notas locais continuam disponíveis sem conexão.", HudTheme.FS_BODY, HudTheme.MUTED)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_feed.add_child(empty)
		return
	for item in rows:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", HudTheme.chip(14))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_feed.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		card.add_child(box)
		var top := HBoxContainer.new()
		box.add_child(top)
		var meta := HudTheme.label("%s  ·  %s  ·  v%s" % [_kind_label(String(item.kind)), String(item.date), String(item.version)], HudTheme.FS_SMALL, HudTheme.CYAN)
		meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(meta)
		var id := String(item.id)
		var is_read := bool(manager.call("is_item_read", id))
		top.add_child(HudTheme.label("LIDA" if is_read else "NOVA", HudTheme.FS_SMALL, HudTheme.MUTED if is_read else HudTheme.AMBER))
		var title := HudTheme.label(String(item.title), HudTheme.FS_BODY, HudTheme.TEXT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(title)
		var summary := HudTheme.label(String(item.summary), HudTheme.FS_SMALL, HudTheme.MUTED)
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(summary)
		var body := HudTheme.label(String(item.body), HudTheme.FS_SMALL, HudTheme.MUTED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(body)
		var button := HudButton.make("resume", "Marcar como lida", HudButton.Layout.TEXT, Vector2(0, 40))
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.disabled = is_read
		button.pressed.connect(func() -> void: manager.call("mark_read", id))
		box.add_child(button)

func _kind_label(kind: String) -> String:
	match kind:
		"release": return "ATUALIZAÇÃO"
		"devlog": return "DIÁRIO DE DESENVOLVIMENTO"
		"event": return "EVENTO"
		"maintenance": return "MANUTENÇÃO"
		_: return "GUIA"

func _manager() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null("UpdateManager")
	return null

func _check_updates() -> void:
	var manager := _manager()
	if manager != null:
		manager.call("check_for_updates", true)

func _open_release_page() -> void:
	var manager := _manager()
	if manager != null:
		manager.call("open_release_page")

func _set_channel(channel: String) -> void:
	var manager := _manager()
	if manager != null:
		manager.call("set_channel", channel)

func _mark_all_read() -> void:
	var manager := _manager()
	if manager != null:
		manager.call("mark_all_read")
