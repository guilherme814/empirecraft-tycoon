class_name WizardStepLocation
extends HBoxContainer
## Etapa 1 do assistente: país e região. Coluna esquerda: busca, filtro por continente e lista de países. À direita: cartões de
## região e os indicadores da região escolhida, sempre com o aviso de que os valores são regras de jogo provisórias.
## Só rola na vertical; os filtros e os cartões quebram de linha (nada de faixa que se arrasta na horizontal).

var state: WizardState
var catalog: CountryCatalog
var compact: bool = false
var _search: LineEdit
var _filter_box: HFlowContainer
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _detail: VBoxContainer
var _query: String = ""
var _continent: String = "todos"
var _row_btns: Dictionary = {}
var _filter_btns: Dictionary = {}
var _cycle_btn: HudButton

func setup(st: WizardState, cat: CountryCatalog) -> void:
	state = st
	catalog = cat
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	# coluna esquerda
	var left := VBoxContainer.new()
	left.name = "Paises"
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size = Vector2(300, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(left)
	_search = LineEdit.new()
	_search.name = "Busca"
	_search.placeholder_text = "Buscar país ou cidade…"
	_search.clear_button_enabled = true
	_search.custom_minimum_size = Vector2(0, 52)
	_search.add_theme_font_size_override("font_size", HudTheme.FS_BODY)
	_search.text_changed.connect(func(t: String) -> void:
		_query = t
		_rebuild_list())
	left.add_child(_search)
	# tela compacta: um único botão alterna o continente (os filtros em chips ocupariam várias linhas)
	_cycle_btn = HudButton.make("globe", "Continente: Todos", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 48))
	_cycle_btn.outlined = true
	_cycle_btn.font_size = HudTheme.FS_SMALL + 1
	_cycle_btn.visible = false
	_cycle_btn.pressed.connect(func() -> void:
		var ids: Array[String] = ["todos"]
		for k in catalog.continents:
			ids.append(String(k.id))
		_set_continent(ids[(ids.find(_continent) + 1) % ids.size()]))
	left.add_child(_cycle_btn)
	_filter_box = HFlowContainer.new()
	_filter_box.add_theme_constant_override("h_separation", 6)
	_filter_box.add_theme_constant_override("v_separation", 6)
	left.add_child(_filter_box)
	_build_filters()
	_list_scroll = ScrollContainer.new()
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_list_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_scroll.add_child(_list)
	var div := ColorRect.new()
	div.color = HudTheme.EDGE_SOFT
	div.custom_minimum_size = Vector2(2, 0)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(div)
	# coluna direita (detalhe)
	var sc := ScrollContainer.new()
	sc.name = "Detalhe"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(sc)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 10)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_detail)
	_rebuild_list()
	refresh()

func set_compact(c: bool) -> void:
	compact = c
	(get_node("Paises") as Control).custom_minimum_size.x = 270.0 if c else 310.0
	_cycle_btn.visible = c
	_filter_box.visible = not c

func _build_filters() -> void:
	var defs: Array = [{"id": "todos", "label": "Todos"}]
	defs.append_array(catalog.continents)
	for d in defs:
		var b := HudButton.make("", String(d.label), HudButton.Layout.TEXT, Vector2(24.0 + 10.0 * String(d.label).length(), 44))
		b.radius = 14
		b.outlined = true
		b.font_size = HudTheme.FS_SMALL
		b.active = String(d.id) == _continent
		var id := String(d.id)
		b.pressed.connect(func() -> void: _set_continent(id))
		_filter_box.add_child(b)
		_filter_btns[id] = b

func _set_continent(id: String) -> void:
	_continent = id
	for k in _filter_btns:
		(_filter_btns[k] as HudButton).active = k == _continent
	var label := "Todos"
	for k in catalog.continents:
		if String(k.id) == id:
			label = String(k.label)
	_cycle_btn.caption = "Continente: " + label
	_cycle_btn.active = id != "todos"
	_cycle_btn.queue_redraw()
	_rebuild_list()

func _rebuild_list() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_row_btns.clear()
	var found := catalog.search(_query, _continent)
	if found.is_empty():
		var l := HudTheme.label("Nenhum país encontrado.", HudTheme.FS_BODY, HudTheme.AMBER)
		_list.add_child(l)
		return
	for c in found:
		var n := (c.regions as Array).size()
		var b := HudButton.make("", String(c.name), HudButton.Layout.TEXT_LEFT, Vector2(0, 56))
		b.radius = 14
		b.outlined = true
		b.font_size = HudTheme.FS_BODY
		b.tag = "%d região" % n if n == 1 else "%d regiões" % n
		b.text_inset = 74.0
		var fl := FlagView.make(String(c.code), 44.0)
		fl.position = Vector2(14.0, 15.0)
		b.add_child(fl)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.active = String(c.id) == state.country_id
		var cid := String(c.id)
		b.pressed.connect(func() -> void: _choose_country(cid))
		_list.add_child(b)
		_row_btns[cid] = b

func _choose_country(id: String) -> void:
	state.select_country(id, catalog)
	# país com uma única região: já seleciona (poupa um toque)
	var regs: Array = catalog.country(id).get("regions", [])
	if regs.size() == 1:
		state.select_region(String(regs[0].id), catalog)
	refresh()

## Atualiza destaques da lista e reconstrói o detalhe (chamado quando o estado muda).
func refresh() -> void:
	for k in _row_btns:
		(_row_btns[k] as HudButton).active = k == state.country_id
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var cdata := catalog.country(state.country_id)
	if cdata.is_empty():
		_detail.add_child(_empty_hint())
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hf := FlagView.make(String(cdata.code), 84.0)
	hf.name = "BandeiraPais"
	head.add_child(hf)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_child(HudTheme.label(String(cdata.name), HudTheme.FS_BIG, HudTheme.TEXT))
	var reg := catalog.region(state.country_id, state.region_id)
	var sub := "Escolha uma região" if reg.is_empty() else "%s — %s" % [String(reg.name), String(reg.city)]
	names.add_child(HudTheme.label(sub, HudTheme.FS_BODY, HudTheme.MUTED if not reg.is_empty() else HudTheme.AMBER))
	head.add_child(names)
	_detail.add_child(head)
	_detail.add_child(HudTheme.label("Região", HudTheme.FS_SMALL, HudTheme.MUTED))
	var flow := HFlowContainer.new()
	flow.name = "Regioes"
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_detail.add_child(flow)
	for r in cdata.regions:
		var b := HudButton.make("", "%s\n%s" % [String(r.city), String(r.name)], HudButton.Layout.TEXT_LEFT, Vector2(210, 64))
		b.radius = 14
		b.outlined = true
		b.font_size = HudTheme.FS_SMALL
		var is_sel := String(r.id) == state.region_id
		b.active = is_sel
		b.checked = is_sel
		var rid := String(r.id)
		b.pressed.connect(func() -> void:
			state.select_region(rid, catalog)
			refresh())
		flow.add_child(b)
	if reg.is_empty():
		var hint := HudTheme.label("Escolha uma região para ver os indicadores.", HudTheme.FS_BODY, HudTheme.MUTED)
		_detail.add_child(hint)
		return
	_detail.add_child(HudTheme.label("Indicadores da região", HudTheme.FS_SMALL, HudTheme.MUTED))
	var panel := PanelContainer.new()
	panel.name = "Indicadores"
	panel.add_theme_stylebox_override("panel", HudTheme.chip(18))
	_detail.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 2)
	panel.add_child(grid)
	var vals: Dictionary = reg.values
	for ind in catalog.indicators:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(HudIconView.make(String(ind.icon), 26, HudTheme.CYAN))
		var hr := HudRow.make(String(ind.label), IndicatorFormat.text(catalog, ind, float(vals[ind.id])), false, 44.0)
		hr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.custom_minimum_size.x = 240.0
		hr.value_color = HudTheme.TEXT
		row.add_child(hr)
		grid.add_child(row)
	if catalog.is_provisional():
		var n := HudTheme.label(catalog.notice, HudTheme.FS_SMALL, HudTheme.AMBER)
		n.name = "AvisoProvisorio"
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.custom_minimum_size = Vector2(240, 0)
		_detail.add_child(n)

func _empty_hint() -> Control:
	var b := VBoxContainer.new()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 12)
	var ic := HudIconView.make("globe", 96, Color(HudTheme.CYAN.r, HudTheme.CYAN.g, HudTheme.CYAN.b, 0.55))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_child(ic)
	var l := HudTheme.label("Selecione um país na lista para ver as regiões e os indicadores.", HudTheme.FS_BODY, HudTheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(260, 0)
	b.add_child(l)
	return b
