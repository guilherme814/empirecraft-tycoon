class_name BuildHud
extends Control
## Tela do modo construção: andares e saída à esquerda, catálogo à direita (categorias sempre visíveis, lista que rola
## com o dedo), e uma barra de ações embaixo (girar, cancelar, vender, colocar). Só desenha e emite sinais: quem manda
## no 3D é o `BuildController`; os dados vêm do catálogo e do `CompanyState` da sessão. Sem barras de rolagem.

signal exit_pressed()
signal item_picked(id: String)
signal rotate_pressed()
signal rot_step_picked(step: int)
signal undo_pressed()
signal redo_pressed()
signal cancel_pressed()
signal confirm_pressed()
signal sell_pressed()
signal color_picked(hex: String)
signal floor_picked(floor_id: String)

const FLOORS := [["ground", "Térreo"], ["upper", "1º andar"]]

var session: GameSession
var compact: bool = false
var thumbs: Object = null            # ItemThumbs (injetado pela cena); sem ele, os cartões mostram o ícone
var floor_id: String = "ground"
var category: String = ""

var left: PanelContainer
var catalog_panel: PanelContainer
var action_panel: PanelContainer
var _cat_buttons: Dictionary = {}
var _floor_buttons: Dictionary = {}
var _grid: GridContainer
var _scroll: ScrollContainer
var _cards: Dictionary = {}
var _stat: Label
var _hint: Label
var _title: Label
var _status: Label
var _msg: Label
var _swatch_row: HBoxContainer
var _btn_row: HBoxContainer
var _rotate: HudButton
var _undo: HudButton
var _redo: HudButton
var _step_row: HBoxContainer
var _step_buttons: Dictionary = {}
var _cancel: HudButton
var _sell: HudButton
var _confirm: HudButton
var _view: Dictionary = {}
var _selected_id: String = ""
var _msg_tween: Tween

func build(s: GameSession) -> void:
	session = s
	name = "BuildHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # áreas vazias deixam o toque chegar ao cenário
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # os painéis se ancoram à tela inteira
	var cat := session.build_catalog
	category = String(cat.categories[0].id) if cat != null and not cat.categories.is_empty() else ""
	_build_left()
	_build_catalog()
	_build_actions()
	_fill_grid()
	refresh({})

# ------------------------------------------------------------------ montagem

func _build_left() -> void:
	left = PanelContainer.new()
	left.name = "PainelEsquerdo"
	left.add_theme_stylebox_override("panel", HudTheme.panel(20))
	add_child(left)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	left.add_child(v)
	v.add_child(HudTheme.label("Construção", HudTheme.FS_TITLE, HudTheme.TEXT))
	var exit_b := HudButton.make("exit", "Sair", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 60))
	exit_b.name = "Sair"
	exit_b.outlined = true
	exit_b.font_size = HudTheme.FS_BODY
	exit_b.pressed.connect(func() -> void: exit_pressed.emit())
	v.add_child(exit_b)
	v.add_child(HudTheme.separator())
	v.add_child(HudTheme.label("Andar", HudTheme.FS_SMALL, HudTheme.MUTED))
	for f in FLOORS:
		var fid: String = f[0]
		var b := HudButton.make("layers", String(f[1]), HudButton.Layout.TEXT, Vector2(0, 58))
		b.name = "Andar_" + fid
		b.outlined = true
		b.font_size = HudTheme.FS_BODY
		b.pressed.connect(func() -> void: floor_picked.emit(fid))
		v.add_child(b)
		_floor_buttons[fid] = b
	v.add_child(HudTheme.separator())
	var hist := HBoxContainer.new()
	hist.name = "Historico"
	hist.add_theme_constant_override("separation", 6)
	v.add_child(hist)
	_undo = _hist_button("undo", "Desfazer", "Desfazer")
	_undo.pressed.connect(func() -> void: undo_pressed.emit())
	hist.add_child(_undo)
	_redo = _hist_button("redo", "Refazer", "Refazer")
	_redo.pressed.connect(func() -> void: redo_pressed.emit())
	hist.add_child(_redo)
	v.add_child(HudTheme.separator())
	_stat = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	_stat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_stat)

func _hist_button(kind: String, cap: String, nm: String) -> HudButton:
	var b := HudButton.make(kind, cap, HudButton.Layout.ICON_LABEL_BELOW, Vector2(0, 66))
	b.name = nm
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.outlined = true
	b.font_size = 12
	return b

func _build_catalog() -> void:
	catalog_panel = PanelContainer.new()
	catalog_panel.name = "PainelCatalogo"
	catalog_panel.add_theme_stylebox_override("panel", HudTheme.panel(20))
	add_child(catalog_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	catalog_panel.add_child(v)
	v.add_child(HudTheme.label("Catálogo", HudTheme.FS_TITLE, HudTheme.TEXT))
	var row := HBoxContainer.new()
	row.name = "Categorias"
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	var cat := session.build_catalog
	for c in cat.categories:
		var cid: String = String(c.id)
		var b := HudButton.make(String(c.icon), String(c.label), HudButton.Layout.ICON_LABEL_BELOW, Vector2(0, 76))
		b.name = "Cat_" + cid
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.outlined = true
		b.font_size = 12   # um só tamanho para todas as categorias (o maior rótulo, "Decoração", define o limite)
		b.pressed.connect(func() -> void: _set_category(cid))
		row.add_child(b)
		_cat_buttons[cid] = b
	_scroll = ScrollContainer.new()
	_scroll.name = "Lista"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TouchScroll.apply(_scroll)
	v.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_grid)

func _build_actions() -> void:
	action_panel = PanelContainer.new()
	action_panel.name = "BarraDeAcoes"
	action_panel.add_theme_stylebox_override("panel", HudTheme.panel(20))
	add_child(action_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	action_panel.add_child(v)
	_hint = HudTheme.label("Escolha um item no catálogo, ou toque num item colocado para mover, girar ou vender. Arraste o item com o dedo; arraste o resto da tela para girar a câmera.", HudTheme.FS_BODY, HudTheme.MUTED)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(240, 0)
	v.add_child(_hint)
	_title = HudTheme.label("", HudTheme.FS_TITLE, HudTheme.TEXT)
	v.add_child(_title)
	_status = HudTheme.label("", HudTheme.FS_BODY, HudTheme.POS)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# altura fixa de 3 linhas: o aviso muda de tamanho (verde, amarelo, vermelho) e os botões abaixo não podem pular
	_status.custom_minimum_size = Vector2(240, ceilf(HudTheme.FS_BODY * 1.4 * 3.0))
	v.add_child(_status)
	_msg = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.CYAN)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.custom_minimum_size = Vector2(240, 0)
	v.add_child(_msg)
	_swatch_row = HBoxContainer.new()
	_swatch_row.name = "Cores"
	_swatch_row.add_theme_constant_override("separation", 4)
	v.add_child(_swatch_row)
	_step_row = HBoxContainer.new()
	_step_row.name = "PassoDeGiro"
	_step_row.add_theme_constant_override("separation", 6)
	v.add_child(_step_row)
	_step_row.add_child(HudTheme.label("Giro", HudTheme.FS_SMALL, HudTheme.MUTED))
	for st in [15, 45, 90]:
		var sb := HudButton.make("", "%d°" % st, HudButton.Layout.TEXT, Vector2(0, 52))
		sb.name = "Passo_%d" % st
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.outlined = true
		sb.font_size = HudTheme.FS_BODY
		var step: int = st
		sb.pressed.connect(func() -> void: rot_step_picked.emit(step))
		_step_row.add_child(sb)
		_step_buttons[st] = sb
	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 8)
	v.add_child(_btn_row)
	_rotate = _action("rotate", "Girar", "Girar", false)
	_rotate.pressed.connect(func() -> void: rotate_pressed.emit())
	_sell = _action("trash", "Vender", "Vender", false)
	_sell.pressed.connect(func() -> void: sell_pressed.emit())
	_cancel = _action("close", "Cancelar", "Cancelar", false)
	_cancel.pressed.connect(func() -> void: cancel_pressed.emit())
	_confirm = _action("check", "Colocar", "Confirmar", true)
	_confirm.pressed.connect(func() -> void: confirm_pressed.emit())

func _action(kind: String, cap: String, nm: String, gold: bool) -> HudButton:
	var b := HudButton.make(kind, cap, HudButton.Layout.ICON_LABEL_BELOW, Vector2(0, 76))   # rótulo abaixo do ícone: encolhe até caber
	b.name = nm
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.font_size = HudTheme.FS_BODY
	b.gold = gold
	b.outlined = not gold
	_btn_row.add_child(b)
	return b

# ------------------------------------------------------------------ catálogo

func _set_category(cid: String) -> void:
	category = cid
	_scroll.scroll_vertical = 0
	_fill_grid()
	refresh(_view)

func _fill_grid() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_cards.clear()
	var cat := session.build_catalog
	var card_h := 184.0 if compact else 196.0
	for it in cat.items_in(category):
		var id := String(it.id)
		var card := BuildItemCard.make(id, String(it.name), cat.price_of(id), _category_icon(category), card_h)
		card.name = "Item_" + id
		card.pressed.connect(func(pid: String) -> void: item_picked.emit(pid))
		_grid.add_child(card)
		_cards[id] = card
		var col := cat.default_color(id)
		if thumbs != null:
			card.thumb = thumbs.texture_for(id, col)
			if card.thumb == null:
				thumbs.request(it, col)

func on_thumb_ready(key: String) -> void:
	for id in _cards:
		var cat := session.build_catalog
		if ThumbsKey.of(String(id), cat.default_color(String(id))) == key:
			(_cards[id] as BuildItemCard).thumb = thumbs.texture_for(String(id), cat.default_color(String(id)))

func _category_icon(cid: String) -> String:
	for c in session.build_catalog.categories:
		if String(c.id) == cid:
			return String(c.icon)
	return "cube"

# ------------------------------------------------------------------ estado

## `view`: {mode, item_id, rot, color, valid, reason, floor, count}. Chamada a cada mudança do controlador.
func refresh(view: Dictionary) -> void:
	_view = view
	var mode := String(view.get("mode", "idle"))
	floor_id = String(view.get("floor", floor_id))
	for fid in _floor_buttons:
		(_floor_buttons[fid] as HudButton).active = fid == floor_id
	for cid in _cat_buttons:
		(_cat_buttons[cid] as HudButton).active = cid == category
	var st := session.state
	var cat := session.build_catalog
	_stat.text = "Itens: %s\nInvestido:\n%s" % [HudFormat.count(st.build_items.size()), HudFormat.usd(BuildRules.invested(st, cat))]
	_undo.disabled = not bool(view.get("can_undo", false))
	_redo.disabled = not bool(view.get("can_redo", false))
	_undo.queue_redraw()
	_redo.queue_redraw()
	var rs := int(view.get("rot_step", 90))
	for sv in _step_buttons:
		(_step_buttons[sv] as HudButton).active = int(sv) == rs
	_selected_id = String(view.get("item_id", "")) if mode == "place" else ""
	for id in _cards:
		var c := _cards[id] as BuildItemCard
		c.selected = id == _selected_id
		c.affordable = st.money >= c.price
	var idle := mode == "idle"
	_hint.visible = idle
	_title.visible = not idle
	_status.visible = not idle
	_swatch_row.visible = false
	_btn_row.visible = not idle
	_step_row.visible = not idle
	if idle:
		return
	var it := cat.item(String(view.get("item_id", "")))
	var price := cat.price_of(String(it.get("id", "")))
	var editing := mode == "edit"
	var tilt := int(view.get("tilt", 0))
	var angle := "" if tilt == 0 else " · %d°" % posmod(int(view.get("rot", 0)) * 90 + tilt, 360)
	_title.text = "%s — %s%s" % [String(it.get("name", "")), ("editando" if editing else HudFormat.usd(price)), angle]
	var ok := bool(view.get("valid", false))
	var short := not editing and st.money < price
	if short:
		_status.text = "Dinheiro insuficiente (faltam %s)." % HudFormat.usd(price - st.money)
		_status.add_theme_color_override("font_color", HudTheme.NEG)
	elif ok and bool(view.get("warn", false)):
		_status.text = "Atenção: %s" % String(view.get("warning", ""))
		_status.add_theme_color_override("font_color", HudTheme.AMBER)
	elif ok:
		_status.text = "Pode colocar aqui." if not editing else "Posição livre."
		_status.add_theme_color_override("font_color", HudTheme.POS)
	else:
		_status.text = String(view.get("reason", ""))
		_status.add_theme_color_override("font_color", HudTheme.NEG)
	_fill_swatches(String(it.get("id", "")), String(view.get("color", "")))
	_sell.visible = editing
	if editing and ok:
		_status.text += " Vender devolve %s." % HudFormat.usd(cat.refund_of(String(it.get("id", ""))))
	_sell.queue_redraw()
	_confirm.caption = "Aplicar" if editing else "Colocar"
	_confirm.disabled = not ok or short
	_confirm.queue_redraw()

func _fill_swatches(item_id: String, current: String) -> void:
	var cols := session.build_catalog.colors_of(item_id)
	for c in _swatch_row.get_children():
		_swatch_row.remove_child(c)
		c.queue_free()
	_swatch_row.visible = not cols.is_empty()
	for hx in cols:
		var d := BuildColorDot.make(String(hx), String(hx) == current)
		d.pressed.connect(func(h: String) -> void: color_picked.emit(h))
		_swatch_row.add_child(d)

func show_message(text: String, good: bool) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", HudTheme.CYAN if good else HudTheme.AMBER)
	_msg.modulate.a = 1.0
	if _msg_tween != null and _msg_tween.is_valid():
		_msg_tween.kill()
	if is_inside_tree():
		_msg_tween = create_tween()
		_msg_tween.tween_interval(3.0)
		_msg_tween.tween_property(_msg, "modulate:a", 0.0, 0.6)

# ------------------------------------------------------------------ layout

## Posiciona os três painéis. `below`: topo livre (abaixo da barra superior); `bottom`: margem inferior.
func layout(vp: Vector2, m: float, sf: Vector4, below: float, bottom: float, is_compact: bool) -> void:
	if is_compact != compact:
		compact = is_compact
		_fill_grid()
	var lw := 188.0 if compact else 214.0
	var cw := 360.0 if compact else 430.0
	_anchor(left, Vector2(0, 0), Vector2(0, 0), m + sf.x, below, m + sf.x + lw, below + 10.0)
	_anchor(catalog_panel, Vector2(1, 0), Vector2(1, 1), -(m + sf.z) - cw, below, -(m + sf.z), -bottom)
	var ax0 := m + sf.x + lw + 12.0
	var ax1 := -(m + sf.z) - cw - 12.0
	action_panel.anchor_left = 0.0
	action_panel.anchor_right = 1.0
	action_panel.anchor_top = 1.0
	action_panel.anchor_bottom = 1.0
	action_panel.offset_left = ax0
	action_panel.offset_right = ax1
	action_panel.offset_bottom = -bottom
	action_panel.offset_top = -bottom - 10.0
	action_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for c in [left, action_panel]:
		(c as Control).reset_size()

func _anchor(c: Control, a0: Vector2, a1: Vector2, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = a0.x
	c.anchor_top = a0.y
	c.anchor_right = a1.x
	c.anchor_bottom = a1.y
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b

## Retângulos da interface (a câmera e o controlador não reagem a toques dentro deles).
func blocked_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not visible:
		return out
	for c in [left, catalog_panel, action_panel]:
		var ctl := c as Control
		if ctl.visible:
			out.append(ctl.get_global_rect())
	return out
