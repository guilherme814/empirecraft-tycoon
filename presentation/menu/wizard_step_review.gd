class_name WizardStepReview
extends VBoxContainer
## Etapa 4 do assistente: resumo de tudo o que foi escolhido. O botão "Fundar empresa" fica no rodapé do assistente.

var state: WizardState
var catalog: CountryCatalog
var _box: VBoxContainer

func setup(st: WizardState, cat: CountryCatalog) -> void:
	state = st
	catalog = cat
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.name = "Corpo"
	TouchScroll.apply(sc)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(sc)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_box)

func set_compact(_c: bool) -> void:
	pass

func _card(title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS   # card dentro de rolagem: o dedo que começa nele precisa poder rolar
	p.add_theme_stylebox_override("panel", HudTheme.chip(18))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(HudTheme.label(title, HudTheme.FS_SMALL, HudTheme.MUTED))
	return v

func _line(parent: Control, k: String, val: String) -> void:
	var r := HudRow.make(k, val, false, 42.0)
	r.value_color = HudTheme.TEXT
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(r)

func refresh() -> void:
	if state == null:
		return
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var cd := catalog.country(state.country_id)
	var rg := catalog.region(state.country_id, state.region_id)
	var tint := BrandCatalog.color(state.color_id if state.color_id != "" else BrandCatalog.default_color())
	# empresa
	var c1 := _card("Empresa")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(LogoView.make(state.logo_id if state.logo_id != "" else BrandCatalog.default_logo(), 84.0, tint, true))
	var hv := VBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(HudTheme.label(state.company_name.strip_edges(), HudTheme.FS_BIG, HudTheme.TEXT))
	if state.slogan != "":
		hv.add_child(HudTheme.label(state.slogan, HudTheme.FS_SMALL + 1, HudTheme.MUTED))
	head.add_child(hv)
	c1.add_child(head)
	_line(c1, "Dono", state.owner_name if state.owner_name != "" else "Você")
	_line(c1, "Logotipo", String(BrandCatalog.logo(state.logo_id).get("name", "—")))
	_line(c1, "Cor da marca", BrandCatalog.color_name(state.color_id))
	# local
	var c2 := _card("Localização")
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 12)
	if not cd.is_empty():
		lh.add_child(FlagView.make(String(cd.code), 66.0))
	var lv := VBoxContainer.new()
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_theme_constant_override("separation", 0)
	lv.add_child(HudTheme.label(String(cd.get("name", "—")), HudTheme.FS_TITLE, HudTheme.TEXT))
	lv.add_child(HudTheme.label("%s — %s" % [String(rg.get("name", "—")), String(rg.get("city", "—"))], HudTheme.FS_BODY, HudTheme.MUTED))
	lh.add_child(lv)
	c2.add_child(lh)
	# partida
	var c3 := _card("Partida")
	var cap := StartOptions.capital(state.capital_id)
	_line(c3, "Época de início", "%s · %s" % [String(StartOptions.era(state.era_id).get("name", "—")), String(StartOptions.era(state.era_id).get("tag", ""))])
	_line(c3, "Capital inicial", "%s  (%s)" % [HudFormat.usd(int(cap.get("amount", 0))), String(cap.get("name", "—"))])
	_line(c3, "Dificuldade", String(StartOptions.difficulty(state.difficulty_id).get("name", "—")))
	_line(c3, "Equipe inicial", "Só você (0 funcionários)")
	var n := HudTheme.label("Ao fundar, a campanha é gravada neste aparelho e você já pode contratar sua primeira equipe.", HudTheme.FS_SMALL, HudTheme.MUTED)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(240, 0)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_child(n)
