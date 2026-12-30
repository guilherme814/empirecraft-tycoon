class_name MainMenu
extends Node
## Menu principal: a sede 3D como fundo (VisualDemo em modo menu), marca do jogo, as sete opções e painéis de seção.
## Camada de apresentação: lê saves e preferências, não contém regras de jogo.

const DEMO_SCENE := "res://scenes/demo/visual_demo.tscn"
const GOLD := Color(0.95, 0.78, 0.38)

var force_scale: float = 0.0        # >0 força a escala (capturas e testes)
var saves: SaveManager
var _world: VisualDemo
var _layer: CanvasLayer
var _root: Control
var _shade: TextureRect
var _brand: VBoxContainer
var _title: Label
var _column: VBoxContainer
var _hint: Label
var _badge: PanelContainer
var _badge_name: Label
var _version: Label
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: VBoxContainer
var _release_center: ReleaseCenter
var _btns: Dictionary = {}
var _compact: bool = false
var _scale: float = 1.0
var _latest: Dictionary = {}
var _wizard: NewCompanyWizard
var _catalog: CountryCatalog

func _ready() -> void:
	saves = SaveManager.new()
	_latest = saves.latest_valid()
	_build_world()
	_build_ui()
	get_viewport().size_changed.connect(_layout)
	_apply_scale()
	_layout()
	if not UserSettings.reduce_motion:
		_root.modulate.a = 0.0
		create_tween().tween_property(_root, "modulate:a", 1.0, 0.35)

func _build_world() -> void:
	var sc := load(DEMO_SCENE) as PackedScene
	if sc == null:
		push_warning("MainMenu: cena 3D indisponível, usando fundo liso")
		var bg := ColorRect.new()
		bg.color = Color(0.03, 0.09, 0.11)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
		return
	_world = sc.instantiate() as VisualDemo
	_world.menu_mode = true
	add_child(_world)
	_world.cam.presets["Menu"] = {"target": Vector3(3.0, 4.4, 2.0), "distance": 32.0, "yaw": deg_to_rad(-24.0),
		"pitch": deg_to_rad(3.5), "fov": 50.0}
	_world.cam.go_to("Menu", 0.0)

func _apply_scale() -> void:
	_scale = HudMetrics.device_scale(force_scale)
	get_window().content_scale_factor = _scale

# ------------------------------------------------------------------ construção da interface

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_root = Control.new()
	_root.name = "MenuRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_root)
	# degradê à esquerda: contraste do texto em cenas claras e escuras
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.01, 0.05, 0.07, 0.88), Color(0.01, 0.05, 0.07, 0.55), Color(0.01, 0.05, 0.07, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.38, 0.62])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(1, 0.5)
	_shade = TextureRect.new()
	_shade.texture = gt
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	# marca do jogo
	_brand = VBoxContainer.new()
	_brand.add_theme_constant_override("separation", -4)
	_brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_brand)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(row)
	row.add_child(HudIconView.make("cube", 76, GOLD))
	_title = HudTheme.label("EmpireCraft", 58, HudTheme.TEXT)
	row.add_child(_title)
	var sub := HudTheme.label("— T Y C O O N —", 24, GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brand.add_child(sub)
	# opções
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 10)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_column)
	var has_save := not _latest.is_empty()
	var defs := [
		["new", "Nova Empresa", "play", true, true],
		["load", "Carregar Jogo", "folder", false, true],
		["continue", "Continuar", "resume", false, has_save],
		["updates", "Novidades e atualizações", "bell", false, true],
		["options", "Opções", "gear", false, true],
		["tutorial", "Tutorial", "book", false, true],
		["credits", "Créditos", "info", false, true],
		["quit", "Sair", "exit", false, true],
	]
	for d in defs:
		var b := HudButton.make(String(d[2]), String(d[1]), HudButton.Layout.ICON_LABEL_RIGHT, Vector2(400, 62))
		b.font_size = HudTheme.FS_BODY
		b.radius = 14
		b.outlined = true
		b.gold = bool(d[3])
		b.disabled = not bool(d[4])
		var id := String(d[0])
		b.pressed.connect(func() -> void: _on_option(id))
		_column.add_child(b)
		_btns[id] = b
	_hint = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(380, 0)
	_hint.text = "" if has_save else "Continuar fica disponível depois que você fundar uma empresa."
	_column.add_child(_hint)
	# perfil local (canto superior direito)
	_badge = PanelContainer.new()
	_badge.add_theme_stylebox_override("panel", HudTheme.chip(16))
	_root.add_child(_badge)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	_badge.add_child(bh)
	bh.add_child(HudIconView.make("user", 34, HudTheme.TEXT))
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", -2)
	bh.add_child(bv)
	var owner_name := String(_latest.get("meta", {}).get("owner", "")) if not _latest.is_empty() else ""
	_badge_name = HudTheme.label(owner_name if owner_name != "" else "Jogador", HudTheme.FS_BODY, HudTheme.TEXT)
	bv.add_child(_badge_name)
	bv.add_child(HudTheme.label("● Conta local", HudTheme.FS_SMALL, HudTheme.POS))
	_version = HudTheme.label("v" + String(ProjectSettings.get_setting("application/config/version", "?")), HudTheme.FS_SMALL, HudTheme.MUTED)
	_root.add_child(_version)
	# painel de seção (um por vez)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", HudTheme.panel(26, HudTheme.GLASS_DEEP))
	_panel.visible = false
	_root.add_child(_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	_panel.add_child(pv)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	pv.add_child(ph)
	var back := HudButton.make("chev_l", "Voltar", HudButton.Layout.ICON, Vector2(52, 52))
	back.pressed.connect(close_panel)
	ph.add_child(back)
	_panel_title = HudTheme.label("", HudTheme.FS_BIG, HudTheme.TEXT)
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(_panel_title)
	var x := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(52, 52))
	x.pressed.connect(close_panel)
	ph.add_child(x)
	pv.add_child(HudTheme.separator())
	var sc := ScrollContainer.new()
	TouchScroll.apply(sc)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(sc)
	_panel_body = VBoxContainer.new()
	_panel_body.add_theme_constant_override("separation", 6)
	_panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_panel_body)
	_release_center = ReleaseCenter.new()
	_release_center.name = "ReleaseCenter"
	_root.add_child(_release_center)
	_release_center.build()

# ------------------------------------------------------------------ layout responsivo

func _logical_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func _safe() -> Vector4:
	var win := DisplayServer.window_get_size()
	var lpp := _logical_size().x / maxf(1.0, float(win.x))
	return HudMetrics.safe_insets(DisplayServer.get_display_safe_area(), DisplayServer.screen_get_size(), lpp)

func _layout() -> void:
	if _root == null:
		return
	var vp := _logical_size()
	_compact = HudMetrics.is_compact(vp)
	var sf := _safe()
	var m := 28.0 if not _compact else 18.0
	var col_w := 400.0 if not _compact else 340.0
	var btn_h := 62.0 if not _compact else 50.0
	_title.add_theme_font_size_override("font_size", 58 if not _compact else 40)
	for k in _btns:
		(_btns[k] as HudButton).custom_minimum_size = Vector2(col_w, btn_h)
	_hint.custom_minimum_size.x = col_w - 20.0
	_column.add_theme_constant_override("separation", 10 if not _compact else 6)
	_brand.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_brand.position = Vector2(m + sf.x, m + sf.y)
	_brand.reset_size()
	var col_top := _brand.position.y + _brand.size.y + (28.0 if not _compact else 12.0)
	_column.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_column.position = Vector2(m + sf.x, col_top)
	_column.reset_size()
	_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_badge.reset_size()
	_badge.position = Vector2(vp.x - m - sf.z - _badge.size.x, m + sf.y)
	_version.position = Vector2(m + sf.x, vp.y - m - sf.w - 22.0)
	# painel de seção: à direita da coluna, sem cobrir a marca
	var px := m + sf.x + col_w + 24.0
	var pw := minf(760.0, vp.x - px - m - sf.z)
	_panel.position = Vector2(px, m + sf.y + 64.0)
	_panel.custom_minimum_size = Vector2(pw, 0)
	_panel.size = Vector2(pw, 240.0)
	if _wizard != null and _wizard.visible:
		_wizard.apply_layout(vp, sf, _compact)
	_fit_panel()

## Ajusta a altura do painel ao conteúdo (com limite pela tela), sem esticar um vazio enorme.
func _fit_panel() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if _panel == null or not _panel.visible:
		return
	var avail := _logical_size().y - _panel.position.y - 18.0
	_panel.size.y = clampf(_panel_body.get_combined_minimum_size().y + 130.0, 220.0, maxf(220.0, avail))

# ------------------------------------------------------------------ ações

func _on_option(id: String) -> void:
	match id:
		"new": _open_new_company()
		"load": _open_load()
		"continue": _start_slot(String(_latest.get("slot", "")))
		"updates": _release_center.open_center()
		"options": _open_options()
		"tutorial": _open_tutorial()
		"credits": _open_credits()
		"quit": get_tree().quit()

func close_panel() -> void:
	_panel.visible = false

func _open_panel(title: String) -> VBoxContainer:
	_panel_title.text = title
	for c in _panel_body.get_children():
		_panel_body.remove_child(c)
		c.queue_free()
	_panel.visible = true
	_fit_panel()
	return _panel_body

func _para(text: String, color: Color = HudTheme.MUTED) -> Label:
	var l := HudTheme.label(text, HudTheme.FS_BODY, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(300, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _open_new_company() -> void:
	if _catalog == null:
		_catalog = WorldDataLoader.load_catalog()
	if not _catalog.is_valid():
		var b := _open_panel("Nova Empresa")
		b.add_child(_para("Os dados de países não puderam ser carregados. A criação de empresa está indisponível.", HudTheme.AMBER))
		for e in _catalog.errors.slice(0, 3):
			b.add_child(_para(String(e)))
		return
	close_panel()
	_set_menu_visible(false)
	if _wizard == null:
		_wizard = NewCompanyWizard.new()
		_root.add_child(_wizard)
		_wizard.setup(_catalog)
		_wizard.closed.connect(_close_wizard)
		_wizard.found_requested.connect(_found_company)
	_wizard.visible = true
	_layout()

## Cria a empresa a partir do assistente, grava a campanha e abre o jogo. Se algo falhar, o erro aparece no assistente.
func _found_company() -> void:
	var st := CompanyFounding.create_state(_wizard.state, _catalog)
	if st == null:
		_wizard.show_error("As escolhas estão incompletas. Volte e confira as etapas.")
		return
	var gs := GameSession.new()
	gs.state = st
	var r := SessionStore.save(gs, _catalog, saves)
	if not bool(r.ok):
		_wizard.show_error("Não foi possível gravar a campanha: %s" % String(r.error))
		return
	GameContext.set_pending(gs)
	open_demo()

## Abre uma campanha salva (Carregar Jogo e Continuar).
func _start_slot(slot: String) -> void:
	var r := SessionStore.load_slot(slot, saves)
	if not bool(r.ok):
		var b := _open_panel("Carregar Jogo")
		b.add_child(_para("Não foi possível abrir esta campanha.", HudTheme.AMBER))
		b.add_child(_para(String(r.error)))
		return
	GameContext.set_pending(r.session)
	open_demo()

func _close_wizard() -> void:
	if _wizard != null:
		_wizard.visible = false
	_set_menu_visible(true)

func _set_menu_visible(v: bool) -> void:
	for c in [_shade, _brand, _column, _badge]:
		(c as Control).visible = v

func open_demo() -> void:
	get_tree().change_scene_to_file(DEMO_SCENE)

func _open_load() -> void:
	var b := _open_panel("Carregar Jogo")
	var list := saves.list()
	if list.is_empty():
		b.add_child(_para("Nenhum jogo salvo ainda."))
		b.add_child(_para("As campanhas aparecem aqui depois que você fundar uma empresa."))
		return
	for e in list:
		var meta: Dictionary = e.meta
		var name_s := String(meta.get("company", "Sem nome"))
		var parts: Array[String] = []
		for k in ["country", "region"]:
			if String(meta.get(k, "")) != "":
				parts.append(String(meta[k]))
		var where := " · ".join(parts)
		var when := Time.get_datetime_string_from_unix_time(int(e.saved_at), true) if int(e.saved_at) > 0 else "data desconhecida"
		if bool(e.valid):
			var row := HudButton.make("", "%s\n%s" % [name_s, "%s  ·  %s" % [where, when] if where != "" else when], HudButton.Layout.TEXT_LEFT, Vector2(0, 66))
			row.radius = 14
			row.outlined = true
			row.font_size = HudTheme.FS_BODY
			var slot_id := String(e.slot)
			row.pressed.connect(func() -> void: _start_slot(slot_id))
			b.add_child(row)
		else:
			b.add_child(HudRow.make(String(e.slot), "inválido: " + String(e.error), false, 56.0))

func _open_options() -> void:
	var b := _open_panel("Opções")
	var q := HudButton.make("gauge", "", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 58))
	q.outlined = true
	q.font_size = HudTheme.FS_BODY
	var m := HudButton.make("layers", "", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 58))
	m.outlined = true
	m.font_size = HudTheme.FS_BODY
	var refresh := func() -> void:
		q.caption = "Qualidade gráfica: " + QualityProfile.NAMES[UserSettings.effective_quality()] + ("  (automática)" if UserSettings.quality_level < 0 else "")
		m.caption = "Reduzir movimento: " + ("ligado" if UserSettings.reduce_motion else "desligado")
		q.queue_redraw()
		m.queue_redraw()
	refresh.call()
	q.pressed.connect(func() -> void:
		UserSettings.quality_level = (UserSettings.effective_quality() + 1) % 3
		UserSettings.save_all()
		refresh.call())
	m.pressed.connect(func() -> void:
		UserSettings.reduce_motion = not UserSettings.reduce_motion
		UserSettings.save_all()
		refresh.call())
	b.add_child(q)
	b.add_child(_para("A qualidade vale a partir da próxima vez que a sede 3D for carregada."))
	b.add_child(m)
	b.add_child(_para("Desliga a órbita lenta da câmera e as transições suaves."))
	b.add_child(HudTheme.separator())
	b.add_child(_para("Ainda não disponíveis: áudio, idioma e controles."))

func _open_tutorial() -> void:
	var b := _open_panel("Tutorial")
	b.add_child(_para("Nesta versão você pode explorar a sede 3D:", HudTheme.TEXT))
	for line in ["Arraste com um dedo (ou botão esquerdo) para girar a câmera.",
		"Pinça com dois dedos (ou roda do mouse) para aproximar e afastar.",
		"Dois dedos arrastando (ou botão direito) movem a câmera.",
		"Toque em um funcionário, em uma mesa ou no prédio para ver as informações.",
		"O trilho à esquerda abre os oito departamentos; o botão voltar retorna à subcategoria anterior.",
		"No relógio do topo você pausa e escolhe a velocidade."]:
		b.add_child(_para("•  " + line))
	b.add_child(_para("A economia e os demais sistemas serão explicados aqui quando existirem."))
	var go := HudButton.make("play", "Abrir a demonstração 3D", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 58))
	go.outlined = true
	go.font_size = HudTheme.FS_BODY
	go.pressed.connect(open_demo)
	b.add_child(go)

func _open_credits() -> void:
	var b := _open_panel("Créditos")
	b.add_child(_para("EmpireCraft Tycoon — versão " + String(ProjectSettings.get_setting("application/config/version", "?")), HudTheme.TEXT))
	b.add_child(_para("Motor: Godot Engine 4.8 (licença MIT). godotengine.org"))
	b.add_child(HudTheme.separator())
	b.add_child(_para("Conteúdo e licenças registrados no projeto:", HudTheme.TEXT))
	var reg := _read_registry()
	if reg.is_empty():
		b.add_child(_para("Lista de licenças indisponível nesta instalação."))
	for e in reg:
		b.add_child(HudRow.make(String(e.get("id", "?")), "%s · %s" % [String(e.get("author", "")), String(e.get("license", ""))], false, 50.0))

func _read_registry() -> Array:
	var p := "res://assets/licenses/registry.json"
	if not FileAccess.file_exists(p):
		return []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if typeof(d) == TYPE_DICTIONARY and typeof((d as Dictionary).get("entries")) == TYPE_ARRAY:
		return (d as Dictionary).entries
	return []
