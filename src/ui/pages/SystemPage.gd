extends Page
## Sistema: ambiente do sistema operacional próprio. Prévia ao vivo da tela do celular, personalização
## (tema, papel de parede, ícones, dock, relógio, widget, notificações), desenvolvimento e recursos.

var _body: HBoxContainer
var _left: VBoxContainer
var _right: VBoxContainer
var _os_bar: ProgressBar
var _os_label: Label
var _os_name: String = "NovaOS"
var _tab: int = 0
const TABS := ["Arquitetura", "Aparência", "Licenças"]
const TAB_ICONS := ["nav_chip", "designer", "nav_market"]

func build() -> void:
	_body = UI.hbox(16)
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_body)
	var lsc := UI.scroll()
	lsc.size_flags_stretch_ratio = 0.62
	_body.add_child(lsc)
	_left = UI.vbox(12)
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lsc.add_child(_left)
	var rsc := UI.scroll()
	_body.add_child(rsc)
	_right = UI.vbox(14)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rsc.add_child(_right)

func signature() -> String:
	var c := company
	var dev: Variant = c.own_os.get("dev", null)
	var last := 0
	if not c.log_entries.is_empty():
		last = int(c.log_entries[-1].get("n", 0))
	return "%d|%s|%d|%s|%s|%d|%d|%d" % [int(c.own_os.get("version", 0)), str(c.own_os.get("focus", {})) + str(c.own_os.get("features", [])) + str(c.research_level("res_software")),
		1 if dev != null else 0, str(c.os_look()) + "|t%d" % _tab + str(c.own_os.get("licensees", [])), c.os_accent(), c.research_level("res_os"), int(c.money / 20000.0), last]

func rebuild() -> void:
	UI.clear(_left)
	UI.clear(_right)
	_os_bar = null
	_os_label = null
	_build_preview(_left)
	_build_hero(_right)
	_build_tabs(_right)
	if _tab == 0:
		_build_arch(_right)
	elif _tab == 1:
		_build_look(_right)
	else:
		_build_license(_right)

func _build_preview(parent: Control) -> void:
	var c := company
	var notes: Array = []
	var ents: Array = c.log_entries.duplicate()
	ents.reverse()
	for e in ents:
		notes.append(e)
		if notes.size() >= 2:
			break
	if notes.is_empty():
		notes = [{"text": "Bem-vindo ao seu sistema!", "kind": "info"}]
	var nm := str(c.own_os.get("name", _os_name)) if c.own_os.has("name") else "Seu sistema"
	var card := UI.blueprint(14)
	parent.add_child(card)
	var v := UI.vbox(8)
	card.add_child(v)
	v.add_child(UI.label("Prévia ao vivo · notificações no sino", 22, Color("bfe0ff")))
	var pv := OSPreview.new().setup(c.os_look(), c.os_accent(), notes, nm)
	pv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pv)

func _look_row(parent: Control, title: String, key: String, items: Array) -> void:
	parent.add_child(UI.label(title, 24, Palette.MUTED))
	var g := GridContainer.new()
	g.columns = mini(4, maxi(items.size(), 1))
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	parent.add_child(g)
	var cur := str(company.os_look().get(key, ""))
	for it in items:
		var b := UI.button(str(it.name), func(): Sfx.play("click"); company.set_os_look(key, str(it.id)); _last_sig = "\u0001"; Game.changed.emit(),
			"primary" if cur == str(it.id) else "normal", 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 0
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 23)
		g.add_child(b)

func _build_look(parent: Control) -> void:
	var c := company
	var L: Dictionary = GameData.os_data().look
	var card := UI.blueprint(18)
	parent.add_child(card)
	var v := UI.vbox(10)
	card.add_child(v)
	v.add_child(UI.label("Aparência do sistema", 30, Color("bfe0ff")))
	_look_row(v, "Tema", "theme", L.themes)
	v.add_child(UI.label("Papel de parede", 24, Palette.MUTED))
	var wg := GridContainer.new()
	wg.columns = 3
	wg.add_theme_constant_override("h_separation", 8)
	wg.add_theme_constant_override("v_separation", 8)
	v.add_child(wg)
	var curw := str(c.os_look().wall)
	for w in GameData.designs().wallpapers:
		var b := UI.button(str(w.name), func(): Sfx.play("click"); c.set_os_look("wall", str(w.id)); _last_sig = "\u0001"; Game.changed.emit(),
			"primary" if curw == str(w.id) else "normal", 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 0
		b.add_theme_font_size_override("font_size", 23)
		wg.add_child(b)
	_look_row(v, "Ícones", "icons", L.icons)
	_look_row(v, "Dock", "dock", L.docks)
	_look_row(v, "Relógio", "clock", L.clocks)
	_look_row(v, "Widget da tela inicial", "widget", L.widgets)
	_look_row(v, "Estilo das notificações", "notif", L.notifs)
	v.add_child(UI.label("Cor de destaque (também usada na tela dos aparelhos)", 24, Palette.MUTED))
	var sw := UI.hbox(8)
	v.add_child(sw)
	for col in GameData.designs().colors:
		var hexs := str(col.hex)
		var b2 := Button.new()
		b2.focus_mode = Control.FOCUS_NONE
		b2.custom_minimum_size = Vector2(64, 64)
		var sel := c.os_accent() == hexs
		var sb := Palette.box(Color(hexs), 32, 0)
		sb.border_color = Palette.ACCENT if sel else Color("0e1016")
		sb.set_border_width_all(6 if sel else 2)
		for st in ["normal", "hover", "pressed"]:
			b2.add_theme_stylebox_override(st, sb)
		b2.pressed.connect(func(): Sfx.play("click"); c.set_os_accent(hexs); _last_sig = "\u0001"; Game.changed.emit())
		sw.add_child(b2)

# ── Estúdio de SO ──
## Aba Licenças: vender o sistema para outras marcas em troca de royalties mensais.
func _build_license(parent: Control) -> void:
	var c := company
	var card := UI.blueprint(16)
	parent.add_child(card)
	var v := UI.vbox(10)
	card.add_child(v)
	v.add_child(UI.label("Licenciar o sistema", 30, Color("bfe0ff")))
	v.add_child(UI.wrap("Marcas concorrentes pagam royalties por mês e ajudam o ecossistema de apps a crescer. Em troca, o sistema perde exclusividade: cada licenciada tira %.1f%% da qualidade nos seus aparelhos. Não há limite de licenciadas." % (float(GameData.os_data().licensing.dilution) * 100.0), 22, Color("9fc0e8")))
	v.add_child(UI.kv("Licenciadas", str(OSLicense.count(c)), Palette.ACCENT, 28))
	v.add_child(UI.kv("Royalties por mês", Fmt.money(OSLicense.monthly_income(c)), Palette.GOOD, 28))
	v.add_child(UI.kv("Taxa sobre a receita da marca", "%.1f%%" % (OSLicense.rate(c) * 100.0), Palette.TEXT, 26))
	v.add_child(UI.kv("Perda de exclusividade", "−%.1f%% de qualidade" % (OSLicense.dilution(c) * 100.0), Palette.BAD if OSLicense.count(c) > 0 else Palette.MUTED, 26))
	for n in OSLicense.candidates(c):
		var nm := str(n)
		var lic := OSLicense.is_licensed(c, nm)
		var why := OSLicense.blocker(c, nm)
		var row := UI.hbox(10)
		v.add_child(row)
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tv)
		tv.add_child(UI.label(nm, 26))
		tv.add_child(UI.label("%s / mês" % Fmt.money(OSLicense.income_of(c, nm)), 21, Palette.GOOD if lic else Palette.MUTED))
		var b := UI.button("Encerrar" if lic else "Licenciar", func(): act(OSLicense.cancel(c, nm) if lic else OSLicense.sign(c, nm)), "danger" if lic else "primary", 66, 220)
		b.disabled = why != "" and not lic
		row.add_child(b)
	if OSLicense.candidates(c).is_empty():
		v.add_child(UI.label("Nenhuma marca disponível.", 22, Palette.MUTED))
	var ver := int(c.own_os.get("version", 0))
	if ver < int(GameData.os_data().licensing.min_version):
		v.add_child(UI.label("Lance a v%d do seu sistema para licenciar." % int(GameData.os_data().licensing.min_version), 22, Palette.BAD))

func _build_tabs(parent: Control) -> void:
	var row := UI.hbox(8)
	parent.add_child(row)
	for i in TABS.size():
		var b := UI.button(TABS[i], func(): Sfx.play("nav"); _tab = i; _last_sig = "\u0001"; Game.changed.emit(),
			"info" if i == _tab else "normal", 70, 0, TAB_ICONS[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)

## Cabeçalho: nome, versão, qualidade e desenvolvimento da próxima versão.
func _build_hero(parent: Control) -> void:
	var c := company
	var d: Dictionary = GameData.os_data().own
	var card := UI.blueprint(18)
	parent.add_child(card)
	var v := UI.vbox(10)
	card.add_child(v)
	var ver := int(c.own_os.get("version", 0))
	var dev: Variant = c.own_os.get("dev", null)
	v.add_child(UI.label("ESTÚDIO DE SISTEMA OPERACIONAL", 34, Color("bfe0ff")))
	if c.research_level(str(d.req)) < 1:
		v.add_child(UI.wrap("Pesquise \"Sistema Operacional Próprio\" para criar o seu. Ele elimina royalties e cresce com o número de aparelhos vendidos. Enquanto isso você já pode experimentar a aparência.", 23, Color("9fc0e8")))
		return
	if ver == 0 and dev == null:
		v.add_child(UI.label("Nome do sistema", 24, Palette.MUTED))
		var le := LineEdit.new()
		le.text = _os_name
		le.custom_minimum_size = Vector2(0, 70)
		le.add_theme_font_size_override("font_size", 28)
		le.text_changed.connect(func(t: String): _os_name = t.strip_edges())
		v.add_child(le)
	else:
		var oi := c.os_info("own")
		v.add_child(UI.kv("Sistema", ("%s v%d" % [oi.name, ver]) if ver > 0 else ("%s (v1 em desenvolvimento)" % oi.name), Palette.ACCENT, 30))
		v.add_child(UI.kv("Qualidade base", "×%.2f" % float(oi.q)))
		v.add_child(UI.kv("Ecossistema", "+%d%%  ·  %s aparelhos" % [int(float(oi.eco) * 100.0), Fmt.thousands(int(c.os_ecosystem()))]))
	if dev != null:
		_os_bar = UI.bar(float(dev.work) / float(dev.req), Palette.ACCENT, 18)
		v.add_child(_os_bar)
		_os_label = UI.label("", 24, Palette.MUTED)
		v.add_child(_os_label)
	else:
		var why := c.os_dev_blocker()
		var btn := UI.button("Desenvolver v%d  —  %s" % [ver + 1, Fmt.money(c.os_dev_cost())],
			func(): act(c.start_os_dev(_os_name)), "primary", 84)
		btn.disabled = why != "" or c.money < c.os_dev_cost()
		v.add_child(btn)
		if why != "":
			v.add_child(UI.label(why, 24, Palette.BAD))

## Aba Arquitetura: 4 camadas com módulos e o efeito real nos aparelhos.
func _build_arch(parent: Control) -> void:
	var c := company
	var ver := int(c.own_os.get("version", 0))
	var dev: Variant = c.own_os.get("dev", null)
	if c.research_level("res_os") < 1:
		return
	var head := UI.hbox(8)
	parent.add_child(head)
	head.add_child(UI.label("Camadas do sistema", 30, Color("bfe0ff")))
	head.add_child(UI.spacer())
	head.add_child(UI.label("Foco %d / %d" % [c.os_focus_used(), c.os_focus_budget()], 26, Palette.ACCENT))
	if ver < 1 and dev == null:
		parent.add_child(UI.wrap("Dê um nome e comece a v1: depois dela você distribui pontos de foco entre as camadas e ativa módulos.", 22, Color("9fc0e8")))
	var f := c.os_focus()
	for L in c.os_layers():
		parent.add_child(_layer_card(L, int(f[str(L.axis)]), ver >= 1))
	_build_effects(parent)

func _layer_card(L: Dictionary, focus: int, live_ok: bool) -> Control:
	var c := company
	var card := UI.blueprint(16)
	var v := UI.vbox(8)
	card.add_child(v)
	var top := UI.hbox(10)
	v.add_child(top)
	var ic := TextureRect.new()
	ic.texture = Icons.tex(str(L.icon))
	ic.custom_minimum_size = Vector2(46, 46)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(ic)
	var tt := UI.vbox(0)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tt)
	tt.add_child(UI.label(str(L.name), 30))
	tt.add_child(UI.label(str(L.tier), 23, Palette.ACCENT))
	top.add_child(UI.label("%d pts" % int(L.pts), 28, Palette.TEXT))
	var nxt := int(L.next_at)
	var frac := 1.0 if nxt < 0 else float(int(L.pts) - int(L.tier_at)) / float(maxi(nxt - int(L.tier_at), 1))
	v.add_child(UI.bar(frac, Palette.ACCENT, 12))
	v.add_child(UI.label("Próximo nível em %d pts" % nxt if nxt >= 0 else "Nível máximo da camada", 20, Palette.MUTED))
	v.add_child(UI.wrap(str(L.desc), 21, Color("9fc0e8")))
	var ax := str(L.axis)
	v.add_child(UI.stepper("Foco", str(focus),
		func(): act(c.set_os_focus(ax, -1)), func(): act(c.set_os_focus(ax, 1)),
		focus > 0, focus < c.os_axis_cap() and c.os_focus_used() < c.os_focus_budget(), 150))
	v.add_child(UI.label("Módulos  (%d / %d espaços no sistema)" % [(c.own_os.get("features", []) as Array).size(), c.os_feature_slots()], 22, Palette.MUTED))
	var fg := GridContainer.new()
	fg.columns = 2
	fg.add_theme_constant_override("h_separation", 8)
	fg.add_theme_constant_override("v_separation", 8)
	v.add_child(fg)
	for ft in L.modules:
		var on: bool = (c.own_os.get("features", []) as Array).has(str(ft.id))
		var owned: bool = (c.own_os.get("owned", []) as Array).has(str(ft.id))
		var why := c.os_feature_blocker(str(ft.id))
		var label := "%s%s  +%d" % ["✓ " if on else "", str(ft.name), int(ft.pts)]
		if not on and not owned:
			label += "  " + Fmt.money(float(ft.cost))
		var lock := why != "" and not on and not why.begins_with("Custa") and not why.begins_with("Sem espaço")
		var fb := UI.button(label, func(): act(c.toggle_os_feature(str(ft.id))), "primary" if on else "normal", 66, 0, "lock" if lock else "")
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.clip_text = true
		fb.disabled = (why != "" and not on) or not live_ok
		fb.add_theme_font_size_override("font_size", 22)
		fb.tooltip_text = "%s\n%s" % [str(ft.desc), why]
		fg.add_child(fb)
	return card

## Efeito nos aparelhos: bônus de qualidade que o sistema dá a cada categoria.
func _build_effects(parent: Control) -> void:
	var c := company
	var card := UI.blueprint(16)
	parent.add_child(card)
	var v := UI.vbox(8)
	card.add_child(v)
	v.add_child(UI.label("Efeito nos aparelhos", 30, Color("bfe0ff")))
	v.add_child(UI.wrap("Bônus de qualidade que as camadas dão a cada categoria. Celulares e relógios valorizam a Interface; notebooks e consoles, o Kernel.", 21, Color("9fc0e8")))
	for e in c.os_category_effects():
		var row := UI.hbox(10)
		v.add_child(row)
		var nm := UI.label(str(e.name), 24)
		nm.custom_minimum_size = Vector2(190, 0)
		row.add_child(nm)
		row.add_child(UI.bar(minf(float(e.bonus) / 0.12, 1.0), Palette.ACCENT, 14))
		var tx := UI.label("+%.1f%%" % (float(e.bonus) * 100.0), 24, Palette.GOOD if float(e.bonus) > 0.0 else Palette.MUTED)
		tx.custom_minimum_size = Vector2(110, 0)
		tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(tx)


func live() -> void:
	var c := company
	var dev: Variant = c.own_os.get("dev", null)
	if dev != null and _os_bar != null:
		_os_bar.value = float(dev.work) / float(dev.req)
		_os_label.text = "Desenvolvendo v%d: %d%%" % [int(c.own_os.get("version", 0)) + 1, int(100.0 * float(dev.work) / float(dev.req))]
