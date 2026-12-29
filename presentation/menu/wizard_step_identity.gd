class_name WizardStepIdentity
extends HBoxContainer
## Etapa 2 do assistente: nome do dono (opcional), nome da empresa, slogan (opcional), logotipo (biblioteca por categoria) e cor da marca,
## com prévia ao vivo. Rolagem só por toque (sem barras). Os campos de texto não são recriados a cada tecla.

## Bolinha de cor selecionável (toque). Mesma regra dos botões da HUD: o toque passa para a rolagem e só vira
## escolha se o dedo não arrastar.
class Swatch extends Control:
	signal pressed()
	var col: Color = Color.WHITE
	var sel: bool = false
	var _down: bool = false
	var _down_at: Vector2 = Vector2.ZERO
	func _init() -> void:
		custom_minimum_size = Vector2(54, 54)
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := e as InputEventMouseButton
			if mb.pressed:
				_down = true
				_down_at = mb.position
			elif _down:
				_down = false
				if Rect2(Vector2.ZERO, size).has_point(mb.position) and not TapSlop.moved(_down_at, mb.position):
					pressed.emit()
					accept_event()
		elif _down and (e is InputEventMouseMotion or e is InputEventScreenDrag):
			var at: Vector2 = (e as InputEventMouse).position if e is InputEventMouseMotion else (e as InputEventScreenDrag).position
			if TapSlop.moved(_down_at, at):
				_down = false
	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 21.0, col)
		draw_arc(c, 21.0, 0.0, TAU, 40, Color(0, 0, 0, 0.35), 1.5, true)
		if sel:
			draw_arc(c, 25.5, 0.0, TAU, 48, HudTheme.GREEN, 3.0, true)
			var dark := col.get_luminance() > 0.6
			draw_polyline(PackedVector2Array([c + Vector2(-8, 1), c + Vector2(-2.5, 7), c + Vector2(9, -6)]), Color(0.05, 0.1, 0.1) if dark else Color.WHITE, 3.4, true)

var state: WizardState
var catalog: CountryCatalog
var compact: bool = false
var _owner: LineEdit
var _company: LineEdit
var _slogan: LineEdit
var _count: Label
var _chip_box: HFlowContainer
var _logo_grid: GridContainer
var _swatch_box: HFlowContainer
var _chips: Dictionary = {}
var _logo_btns: Dictionary = {}
var _swatches: Dictionary = {}
var _category: String = "tech"
var _prev_logo: LogoView
var _prev_name: Label
var _prev_slogan: Label
var _prev_where: Label
var _prev_bar: ColorRect
var _building := false

func setup(st: WizardState, cat: CountryCatalog) -> void:
	state = st
	catalog = cat
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.name = "Formulario"
	TouchScroll.apply(sc)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(sc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	_owner = _field(col, "Seu nome (opcional)", "Como você quer ser chamado", WizardState.OWNER_MAX, "Dono")
	_owner.text_changed.connect(func(t: String) -> void: state.set_owner_name(t))
	_company = _field(col, "Nome da empresa *", "Ex.: Nova Technologies", WizardState.NAME_MAX, "Empresa")
	_company.text_changed.connect(func(t: String) -> void: state.set_company_name(t))
	_count = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	col.add_child(_count)
	_slogan = _field(col, "Slogan (opcional)", "Ex.: Inovação que conecta o mundo", WizardState.SLOGAN_MAX, "Slogan")
	_slogan.text_changed.connect(func(t: String) -> void: state.set_slogan(t))
	col.add_child(HudTheme.label("Logotipo", HudTheme.FS_SMALL, HudTheme.MUTED))
	_chip_box = HFlowContainer.new()
	_chip_box.add_theme_constant_override("h_separation", 6)
	_chip_box.add_theme_constant_override("v_separation", 6)
	col.add_child(_chip_box)
	for c in BrandCatalog.CATEGORIES:
		var b := HudButton.make("", String(c.label), HudButton.Layout.TEXT, Vector2(32.0 + 11.0 * String(c.label).length(), 46))
		b.radius = 14
		b.outlined = true
		b.font_size = HudTheme.FS_SMALL + 1
		var cid := String(c.id)
		b.pressed.connect(func() -> void: _set_category(cid))
		_chip_box.add_child(b)
		_chips[cid] = b
	_logo_grid = GridContainer.new()
	_logo_grid.columns = 4
	_logo_grid.add_theme_constant_override("h_separation", 8)
	_logo_grid.add_theme_constant_override("v_separation", 8)
	col.add_child(_logo_grid)
	col.add_child(HudTheme.label("Cores da marca", HudTheme.FS_SMALL, HudTheme.MUTED))
	_swatch_box = HFlowContainer.new()
	_swatch_box.add_theme_constant_override("h_separation", 6)
	_swatch_box.add_theme_constant_override("v_separation", 6)
	col.add_child(_swatch_box)
	for c in BrandCatalog.COLORS:
		var sw := Swatch.new()
		sw.col = BrandCatalog.color(String(c.id))
		sw.tooltip_text = String(c.name)
		var cid2 := String(c.id)
		sw.pressed.connect(func() -> void: state.set_color(cid2))
		_swatch_box.add_child(sw)
		_swatches[cid2] = sw
	var div := ColorRect.new()
	div.color = HudTheme.EDGE_SOFT
	div.custom_minimum_size = Vector2(2, 0)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(div)
	add_child(_build_preview())
	_set_category(BrandCatalog.category_of(state.logo_id) if state.logo_id != "" else "tech")

func _field(parent: Control, title: String, hint: String, max_len: int, nm: String) -> LineEdit:
	parent.add_child(HudTheme.label(title, HudTheme.FS_SMALL, HudTheme.MUTED))
	var le := LineEdit.new()
	le.name = nm
	le.placeholder_text = hint
	le.max_length = max_len
	le.clear_button_enabled = true
	le.custom_minimum_size = Vector2(0, 52)
	le.add_theme_font_size_override("font_size", HudTheme.FS_BODY)
	le.text_submitted.connect(func(_t: String) -> void: le.release_focus())   # fecha o teclado do celular
	parent.add_child(le)
	return le

func _build_preview() -> Control:
	var pv := VBoxContainer.new()
	pv.name = "Previa"
	pv.custom_minimum_size = Vector2(300, 0)
	pv.add_theme_constant_override("separation", 10)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(HudTheme.label("Prévia da marca", HudTheme.FS_SMALL, HudTheme.MUTED))
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS   # card dentro de rolagem: o dedo que começa nele precisa poder rolar
	card.add_theme_stylebox_override("panel", HudTheme.panel(24, HudTheme.GLASS_DEEP))
	pv.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(v)
	var lc := CenterContainer.new()
	_prev_logo = LogoView.make("tech_cube", 132.0, Color.WHITE, true)
	lc.add_child(_prev_logo)
	v.add_child(lc)
	_prev_name = HudTheme.label("", HudTheme.FS_BIG, HudTheme.TEXT)
	_prev_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prev_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prev_name.custom_minimum_size = Vector2(260, 0)
	v.add_child(_prev_name)
	_prev_bar = ColorRect.new()
	_prev_bar.custom_minimum_size = Vector2(0, 4)
	_prev_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_prev_bar)
	_prev_slogan = HudTheme.label("", HudTheme.FS_SMALL + 1, HudTheme.MUTED)
	_prev_slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prev_slogan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prev_slogan.custom_minimum_size = Vector2(260, 0)
	v.add_child(_prev_slogan)
	_prev_where = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.CYAN)
	_prev_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_prev_where)
	return pv

func set_compact(c: bool) -> void:
	compact = c
	_logo_grid.columns = 4 if c else 6
	(get_node("Previa") as Control).custom_minimum_size.x = 250.0 if c else 330.0
	_prev_logo.custom_minimum_size = Vector2(104, 104) if c else Vector2(132, 132)

func _set_category(cid: String) -> void:
	_category = cid
	_rebuild_logos()
	refresh()

func _rebuild_logos() -> void:
	for c in _logo_grid.get_children():
		_logo_grid.remove_child(c)
		c.queue_free()
	_logo_btns.clear()
	var tint := BrandCatalog.color(state.color_id if state.color_id != "" else BrandCatalog.default_color())
	for l in BrandCatalog.logos_in(_category):
		var b := HudButton.make("", "", HudButton.Layout.TEXT, Vector2(82, 82))
		b.radius = 16
		b.outlined = true
		b.tooltip_text = String(l.name)
		var lv := LogoView.make(String(l.id), 56.0, tint)
		lv.position = Vector2(13, 13)
		b.add_child(lv)
		var lid := String(l.id)
		b.pressed.connect(func() -> void: state.set_logo(lid))
		_logo_grid.add_child(b)
		_logo_btns[lid] = b

## Atualiza destaques e prévia. NÃO recria os campos de texto (senão o teclado do celular fecharia a cada letra).
func refresh() -> void:
	if state == null:
		return
	_sync(_owner, state.owner_name)
	_sync(_company, state.company_name)
	_sync(_slogan, state.slogan)
	var tint := BrandCatalog.color(state.color_id if state.color_id != "" else BrandCatalog.default_color())
	for cid in _chips:
		(_chips[cid] as HudButton).active = cid == _category
	for lid in _logo_btns:
		var b := _logo_btns[lid] as HudButton
		b.active = lid == state.logo_id
		b.checked = lid == state.logo_id
		for ch in b.get_children():
			if ch is LogoView:
				(ch as LogoView).set_logo(lid, tint)
	for cid in _swatches:
		var sw := _swatches[cid] as Swatch
		var sel: bool = cid == state.color_id
		if sw.sel != sel:
			sw.sel = sel
			sw.queue_redraw()
	var n := state.company_name.strip_edges().length()
	_count.text = "%d/%d letras" % [n, WizardState.NAME_MAX]
	_count.add_theme_color_override("font_color", HudTheme.MUTED if n == 0 or n >= WizardState.NAME_MIN else HudTheme.AMBER)
	_prev_logo.set_logo(state.logo_id if state.logo_id != "" else BrandCatalog.default_logo(), tint)
	_prev_name.text = state.company_name.strip_edges() if n > 0 else "Nome da empresa"
	_prev_name.add_theme_color_override("font_color", HudTheme.TEXT if n > 0 else HudTheme.MUTED)
	_prev_bar.color = tint
	_prev_slogan.text = state.slogan
	_prev_slogan.visible = state.slogan != ""
	var cd := catalog.country(state.country_id)
	var rg := catalog.region(state.country_id, state.region_id)
	_prev_where.text = "%s · %s" % [String(rg.get("city", "")), String(cd.get("name", ""))] if not rg.is_empty() else ""

func _sync(le: LineEdit, v: String) -> void:
	if le.text != v and not le.has_focus():
		le.text = v
