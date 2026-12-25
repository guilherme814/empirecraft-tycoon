class_name SettingsPanel
extends PanelContainer
## Configurações: qualidade gráfica, câmera, cenário e (opcional) modo desenvolvedor.
## Métricas técnicas (FPS, memória, triângulos) só existem aqui, atrás do modo desenvolvedor, nunca na HUD normal.

signal preset_requested(name: String)
signal cutaway_requested()
signal time_requested()
signal quality_requested()
signal diag_toggled(on: bool)
signal closed()

var dev_mode: bool = false
var _dev_box: VBoxContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _max_h: float = 600.0
var _diag_btn: HudButton
var _diag_on: bool = false
var b_quality: HudButton
var b_cut: HudButton
var b_time: HudButton

func build() -> void:
	add_theme_stylebox_override("panel", HudTheme.panel(26, HudTheme.GLASS_DEEP))
	custom_minimum_size = Vector2(560, 0)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	add_child(outer)
	var head := HBoxContainer.new()
	outer.add_child(head)
	var t := HudTheme.label("Configurações", HudTheme.FS_BIG, HudTheme.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(52, 52))
	x.pressed.connect(func() -> void:
		visible = false
		closed.emit())
	head.add_child(x)
	outer.add_child(HudTheme.separator())
	# o corpo rola na vertical e nunca passa da altura da tela (nada fica escondido atrás de outras barras)
	_scroll = ScrollContainer.new()
	_scroll.name = "Rolagem"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(v)
	_body = v
	v.add_child(HudTheme.label("Gráficos", HudTheme.FS_BODY, HudTheme.MUTED))
	b_quality = HudButton.make("gauge", "Qualidade: Equilibrado", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 54))
	b_quality.outlined = true
	b_quality.font_size = HudTheme.FS_BODY
	b_quality.pressed.connect(func() -> void: quality_requested.emit())
	v.add_child(b_quality)
	v.add_child(HudTheme.label("Câmera", HudTheme.FS_BODY, HudTheme.MUTED))
	var cams := HBoxContainer.new()
	cams.add_theme_constant_override("separation", 6)
	v.add_child(cams)
	for p in ["Fachada", "Recepção", "Escritório", "Aérea"]:
		var b := HudButton.make("", p, HudButton.Layout.TEXT, Vector2(0, 54))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.radius = 12
		b.outlined = true
		b.font_size = HudTheme.FS_BODY
		var pn: String = p
		b.pressed.connect(func() -> void: preset_requested.emit(pn))
		cams.add_child(b)
	v.add_child(HudTheme.label("Cenário", HudTheme.FS_BODY, HudTheme.MUTED))
	b_cut = HudButton.make("layers", "Corte: Fechado", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 54))
	b_cut.outlined = true
	b_cut.font_size = HudTheme.FS_BODY
	b_cut.pressed.connect(func() -> void: cutaway_requested.emit())
	v.add_child(b_cut)
	b_time = HudButton.make("calendar", "Dia", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 54))
	b_time.outlined = true
	b_time.font_size = HudTheme.FS_BODY
	b_time.pressed.connect(func() -> void: time_requested.emit())
	v.add_child(b_time)
	v.add_child(HudTheme.separator())
	var dev := HudButton.make("key", "Modo desenvolvedor: desligado", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 54))
	dev.outlined = true
	dev.font_size = HudTheme.FS_BODY
	v.add_child(dev)
	_dev_box = VBoxContainer.new()
	_dev_box.visible = false
	v.add_child(_dev_box)
	_diag_btn = HudButton.make("gauge", "Diagnóstico de desempenho", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 54))
	_diag_btn.outlined = true
	_diag_btn.font_size = HudTheme.FS_BODY
	_diag_btn.pressed.connect(func() -> void:
		_diag_on = not _diag_on
		_diag_btn.active = _diag_on
		diag_toggled.emit(_diag_on))
	_dev_box.add_child(_diag_btn)
	dev.pressed.connect(func() -> void:
		dev_mode = not dev_mode
		dev.caption = "Modo desenvolvedor: " + ("ligado" if dev_mode else "desligado")
		dev.active = dev_mode
		_dev_box.visible = dev_mode
		if not dev_mode and _diag_on:
			_diag_on = false
			_diag_btn.active = false
			diag_toggled.emit(false)
		fit(_max_h))
	visible = false

func set_label(which: String, text: String) -> void:
	match which:
		"qualidade":
			b_quality.caption = text
			b_quality.queue_redraw()
		"corte":
			b_cut.caption = text
			b_cut.queue_redraw()
		"hora":
			b_time.caption = text
			b_time.queue_redraw()

## Limita a altura da janela ao espaço livre da tela; o excedente rola na vertical.
func fit(max_h: float) -> void:
	_max_h = max_h
	var body_h := _body.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = clampf(body_h, 120.0, maxf(120.0, max_h - 110.0))
	reset_size()
