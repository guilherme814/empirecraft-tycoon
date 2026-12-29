class_name IndicatorGrid
extends RefCounted
## Grade de indicadores de uma região (usada na etapa País e Região e na etapa Capital e Regras).

static func build(cat: CountryCatalog, reg: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS   # card dentro de rolagem: o dedo que começa nele precisa poder rolar
	panel.name = "Indicadores"
	panel.add_theme_stylebox_override("panel", HudTheme.chip(18))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 2)
	panel.add_child(grid)
	var vals: Dictionary = reg.values
	for ind in cat.indicators:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(HudIconView.make(String(ind.icon), 26, HudTheme.CYAN))
		var hr := HudRow.make(String(ind.label), IndicatorFormat.text(cat, ind, float(vals[ind.id])), false, 44.0)
		hr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.custom_minimum_size.x = 240.0
		hr.value_color = HudTheme.TEXT
		row.add_child(hr)
		grid.add_child(row)
	return panel

static func notice(cat: CountryCatalog) -> Label:
	var n := HudTheme.label(cat.notice, HudTheme.FS_SMALL, HudTheme.AMBER)
	n.name = "AvisoProvisorio"
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.custom_minimum_size = Vector2(240, 0)
	return n
