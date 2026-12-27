class_name WizardStepCapital
extends VBoxContainer
## Etapa 3 do assistente: capital inicial, dificuldade e as regras da região escolhida (somente leitura).
## A dificuldade fica registrada na campanha; hoje ela ainda não altera a economia (o aviso na tela diz isso).

var state: WizardState
var catalog: CountryCatalog
var compact: bool = false
var techs: TechCatalog
var _era_btns: Dictionary = {}
var _era_desc: Label
var _era_techs: Label
var _cap_btns: Dictionary = {}
var _dif_btns: Dictionary = {}
var _cap_desc: Label
var _dif_desc: Label
var _rules_box: VBoxContainer
var _rules_sig: String = ""

func setup(st: WizardState, cat: CountryCatalog) -> void:
	state = st
	catalog = cat
	if techs == null:
		techs = TechDataLoader.load_catalog()
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.name = "Corpo"
	TouchScroll.apply(sc)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(sc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	col.add_child(HudTheme.label("Época de início", HudTheme.FS_TITLE, HudTheme.TEXT))
	var erow := HBoxContainer.new()
	erow.add_theme_constant_override("separation", 10)
	col.add_child(erow)
	for e in StartOptions.ERAS:
		var eb := HudButton.make("", "%s\n%s" % [String(e.name), String(e.tag)], HudButton.Layout.TEXT_LEFT, Vector2(0, 84))
		eb.radius = 16
		eb.outlined = true
		eb.font_size = HudTheme.FS_BODY
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var eid := String(e.id)
		eb.pressed.connect(func() -> void: state.set_era(eid))
		erow.add_child(eb)
		_era_btns[eid] = eb
	_era_desc = HudTheme.label("", HudTheme.FS_SMALL + 1, HudTheme.MUTED)
	col.add_child(_era_desc)
	_era_techs = HudTheme.label("", HudTheme.FS_SMALL + 1, HudTheme.CYAN)
	col.add_child(_era_techs)
	var ewarn := HudTheme.label("As tecnologias liberadas dependem do ano. Com ótimos pesquisadores e boas condições de trabalho, você antecipa tecnologias futuras (custam mais).", HudTheme.FS_SMALL, HudTheme.MUTED)
	ewarn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ewarn.custom_minimum_size = Vector2(240, 0)
	ewarn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(ewarn)
	col.add_child(HudTheme.label("Capital inicial", HudTheme.FS_TITLE, HudTheme.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	for c in StartOptions.CAPITALS:
		var b := HudButton.make("", "%s\n%s" % [String(c.name), HudFormat.usd(int(c.amount))], HudButton.Layout.TEXT_LEFT, Vector2(0, 84))
		b.radius = 16
		b.outlined = true
		b.font_size = HudTheme.FS_BODY
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cid := String(c.id)
		b.pressed.connect(func() -> void: state.set_capital(cid))
		row.add_child(b)
		_cap_btns[cid] = b
	_cap_desc = HudTheme.label("", HudTheme.FS_SMALL + 1, HudTheme.MUTED)
	col.add_child(_cap_desc)
	col.add_child(HudTheme.label("Dificuldade econômica", HudTheme.FS_TITLE, HudTheme.TEXT))
	var drow := HFlowContainer.new()
	drow.add_theme_constant_override("h_separation", 10)
	drow.add_theme_constant_override("v_separation", 10)
	col.add_child(drow)
	for d in StartOptions.DIFFICULTIES:
		var b2 := HudButton.make("", String(d.name), HudButton.Layout.TEXT, Vector2(150, 58))
		b2.radius = 16
		b2.outlined = true
		b2.font_size = HudTheme.FS_BODY
		var did := String(d.id)
		b2.pressed.connect(func() -> void: state.set_difficulty(did))
		drow.add_child(b2)
		_dif_btns[did] = b2
	_dif_desc = HudTheme.label("", HudTheme.FS_SMALL + 1, HudTheme.MUTED)
	col.add_child(_dif_desc)
	var warn := HudTheme.label("A dificuldade fica registrada na sua campanha. O sistema de economia, que vai usá-la, ainda está em desenvolvimento.", HudTheme.FS_SMALL, HudTheme.AMBER)
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.custom_minimum_size = Vector2(240, 0)
	warn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(warn)
	for l in [_cap_desc, _dif_desc, _era_desc, _era_techs]:
		(l as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(l as Label).custom_minimum_size = Vector2(240, 0)
	col.add_child(HudTheme.label("Regras e ambiente da região", HudTheme.FS_TITLE, HudTheme.TEXT))
	_rules_box = VBoxContainer.new()
	_rules_box.add_theme_constant_override("separation", 8)
	_rules_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_rules_box)

func set_compact(c: bool) -> void:
	compact = c

func refresh() -> void:
	if state == null:
		return
	for eid in _era_btns:
		(_era_btns[eid] as HudButton).active = eid == state.era_id
		(_era_btns[eid] as HudButton).checked = eid == state.era_id
	_era_desc.text = String(StartOptions.era(state.era_id).get("desc", ""))
	_era_techs.text = _era_tech_text()
	for cid in _cap_btns:
		var b := _cap_btns[cid] as HudButton
		b.active = cid == state.capital_id
		b.checked = cid == state.capital_id
	for did in _dif_btns:
		(_dif_btns[did] as HudButton).active = did == state.difficulty_id
	_cap_desc.text = String(StartOptions.capital(state.capital_id).get("desc", ""))
	_dif_desc.text = String(StartOptions.difficulty(state.difficulty_id).get("desc", ""))
	var sig := "%s/%s" % [state.country_id, state.region_id]
	if sig == _rules_sig:
		return
	_rules_sig = sig
	for c in _rules_box.get_children():
		_rules_box.remove_child(c)
		c.queue_free()
	var reg := catalog.region(state.country_id, state.region_id)
	if reg.is_empty():
		_rules_box.add_child(HudTheme.label("Volte à etapa Localização e escolha uma região.", HudTheme.FS_BODY, HudTheme.AMBER))
		return
	var cd := catalog.country(state.country_id)
	_rules_box.add_child(HudTheme.label("%s — %s, %s" % [String(reg.name), String(reg.city), String(cd.name)], HudTheme.FS_BODY, HudTheme.CYAN))
	_rules_box.add_child(IndicatorGrid.build(catalog, reg))
	if catalog.is_provisional():
		_rules_box.add_child(IndicatorGrid.notice(catalog))

## "Em 2013: 6 tecnologias disponíveis · 42 chegam depois" (dados reais do catálogo de tecnologias).
func _era_tech_text() -> String:
	if techs == null or not techs.is_valid() or StartOptions.era(state.era_id).is_empty():
		return ""
	var c := techs.counts(StartOptions.era_year(state.era_id), 0.0)
	return "Em %d: %d tecnologias disponíveis · %d chegam nos anos seguintes" % [StartOptions.era_year(state.era_id), int(c.available), int(c.early) + int(c.locked)]
