extends Page
## Laboratório de hardware: projete processadores (nó, núcleos, clock, cache, NPU, fundição).
## Mostra área do die, rendimento do wafer (modelo de Murphy), custo por chip bom, desempenho e calor.

var _d: Dictionary = {}
var _left: VBoxContainer
var _right: VBoxContainer
var _wafer: WaferView
var _dev_bar: ProgressBar
var _dev_label: Label
var _name_edit: LineEdit

func build() -> void:
	var sc := UI.scroll()
	add_child(sc)
	var cols := UI.hbox(16)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(cols)
	var panel := UI.blueprint(16)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cols.add_child(panel)
	_left = UI.vbox(10)
	panel.add_child(_left)
	_right = UI.vbox(12)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(_right)
	_d = Chips.default_design(company)
	_d["name"] = "%s C%d" % [company.company_name.split(" ")[0], company.chips.size() + 1]

func _touch() -> void:
	_last_sig = "\u0001"
	refresh()

func signature() -> String:
	var c := company
	return "%s|%d|%d|%d|%d" % [str(_d) + str(c.chips.map(func(x): return [x.get("rev", 0), x.get("licensed", [])])), c.research_level("res_chips"), c.chips.size(), 1 if c.chip_dev != null else 0, int(c.money / 5000.0) + int(c.reputation / 5.0) * 100000]

func rebuild() -> void:
	var c := company
	UI.clear(_left)
	UI.clear(_right)
	_dev_bar = null
	_left.add_child(UI.label("Projeto de processador", 36, Color("bfe0ff")))
	if c.research_level("res_chips") < 1:
		_left.add_child(UI.wrap("Pesquise \"Projeto de Chips\" na aba Pesquisa para criar seus próprios processadores. Chips próprios melhoram desempenho e margem, mas esquentam e podem ter bugs.", 24, Color("9fc0e8")))
		_right_side()
		return
	_name_edit = LineEdit.new()
	_name_edit.text = str(_d.name)
	_name_edit.custom_minimum_size = Vector2(0, 66)
	_name_edit.add_theme_font_size_override("font_size", 26)
	_name_edit.text_changed.connect(func(t: String): _d.name = t)
	_left.add_child(_name_edit)
	_left.add_child(UI.label("Nó de fabricação", 22, Palette.MUTED))
	var ng := GridContainer.new()
	ng.columns = 3
	ng.add_theme_constant_override("h_separation", 8)
	ng.add_theme_constant_override("v_separation", 8)
	for n in GameData.chips().nodes:
		var ok := Chips.node_unlocked(c, n)
		var b := UI.button(str(n.name), func(): _d.node = str(n.id); _touch(), "primary" if str(n.id) == str(_d.node) else "normal", 58, 0, "" if ok else "lock")
		b.disabled = not ok
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ng.add_child(b)
	_left.add_child(ng)
	_left.add_child(UI.label("Fundição", 22, Palette.MUTED))
	var fg := GridContainer.new()
	fg.columns = 3
	fg.add_theme_constant_override("h_separation", 8)
	for f in GameData.chips().foundries:
		var ok2 := c.reputation >= float(f.rep)
		var b2 := UI.button(str(f.name).split(" ")[0], func(): _d.foundry = str(f.id); _touch(), "primary" if str(f.id) == str(_d.foundry) else "normal", 58, 0, "" if ok2 else "lock")
		b2.disabled = not ok2
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fg.add_child(b2)
	_left.add_child(fg)
	_left.add_child(UI.wrap(str(Chips.foundry(str(_d.foundry)).desc), 20, Color("9fc0e8")))
	_left.add_child(UI.stepper("Núcleos", str(int(_d.cores)), func(): _d.cores = maxi(1, int(_d.cores) - 1); _touch(), func(): _d.cores = mini(Chips.MAX_CORES, int(_d.cores) + 1); _touch(), int(_d.cores) > 1, int(_d.cores) < Chips.MAX_CORES, 200))
	_left.add_child(UI.stepper("Clock", "%.1f GHz" % float(_d.clock), func(): _d.clock = snappedf(maxf(Chips.CLOCK_MIN, float(_d.clock) - 0.1), 0.1); _touch(), func(): _d.clock = snappedf(minf(Chips.CLOCK_MAX, float(_d.clock) + 0.1), 0.1); _touch(), float(_d.clock) > Chips.CLOCK_MIN + 0.01, float(_d.clock) < Chips.CLOCK_MAX - 0.01, 200))
	_left.add_child(UI.stepper("Cache", "%d MB" % int(_d.cache), func(): _d.cache = maxi(1, int(_d.cache) / 2); _touch(), func(): _d.cache = mini(Chips.MAX_CACHE, int(_d.cache) * 2); _touch(), int(_d.cache) > 1, int(_d.cache) < Chips.MAX_CACHE, 200))
	_left.add_child(UI.stepper("NPU (IA)", str(int(_d.npu)), func(): _d.npu = maxi(0, int(_d.npu) - 1); _touch(), func(): _d.npu = mini(Chips.MAX_NPU, int(_d.npu) + 1); _touch(), int(_d.npu) > 0, int(_d.npu) < Chips.MAX_NPU, 200))
	_left.add_child(UI.stepper("Núcleos eficientes", str(int(_d.get("ecores", 0))), func(): _d.ecores = maxi(0, int(_d.get("ecores", 0)) - 1); _touch(), func(): _d.ecores = mini(Chips.MAX_ECORES, int(_d.get("ecores", 0)) + 1); _touch(), int(_d.get("ecores", 0)) > 0, int(_d.get("ecores", 0)) < Chips.MAX_ECORES, 200))
	_left.add_child(UI.stepper("Canais de memória", str(int(_d.get("mem", 2))), func(): _d.mem = maxi(1, int(_d.get("mem", 2)) / 2); _touch(), func(): _d.mem = mini(Chips.MAX_MEM, int(_d.get("mem", 2)) * 2); _touch(), int(_d.get("mem", 2)) > 1, int(_d.get("mem", 2)) < Chips.MAX_MEM, 200))
	_left.add_child(UI.stepper("GPU (unidades)", str(int(_d.get("gpu", 0))), func(): _d.gpu = maxi(0, int(_d.get("gpu", 0)) - 1); _touch(), func(): _d.gpu = mini(Chips.MAX_GPU, int(_d.get("gpu", 0)) + 1); _touch(), int(_d.get("gpu", 0)) > 0, int(_d.get("gpu", 0)) < Chips.MAX_GPU, 200))
	if int(_d.get("gpu", 0)) > 0:
		var rt_on: bool = bool(_d.get("rt", false))
		_left.add_child(UI.button("Ray tracing: " + ("incluído" if rt_on else "sem"), func(): _d.rt = not rt_on; _touch(), "primary" if rt_on else "normal", 62))
	var isp_on: bool = bool(_d.get("isp", false))
	var ib := UI.button("ISP de câmera: " + ("incluído" if isp_on else "sem"), func(): _d.isp = not isp_on; _touch(), "primary" if isp_on else "normal", 62)
	_left.add_child(ib)
	_left.add_child(UI.label("Arquitetura", 22, Palette.MUTED))
	var ar := UI.hbox(8)
	for k in Chips.ARCHS:
		var kid: String = k
		var ab := UI.button(str(Chips.ARCHS[k].name), func(): _d.arch = kid; _touch(), "primary" if str(_d.get("arch", "bal")) == kid else "normal", 58)
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ar.add_child(ab)
	_left.add_child(ar)
	var salv_on: bool = str(_d.get("bin", "full")) == "salv"
	_left.add_child(UI.button("Aproveitar dies defeituosos (1 núcleo off): " + ("sim" if salv_on else "não"), func(): _d.bin = "full" if salv_on else "salv"; _touch(), "primary" if salv_on else "normal", 62))
	_left.add_child(UI.stepper("Validação", ["básica", "reforçada", "completa"][clampi(int(_d.get("valid", 0)), 0, 2)], func(): _d.valid = maxi(0, int(_d.get("valid", 0)) - 1); _touch(), func(): _d.valid = mini(2, int(_d.get("valid", 0)) + 1); _touch(), int(_d.get("valid", 0)) > 0, int(_d.get("valid", 0)) < 2, 200))
	_left.add_child(UI.wrap(_unlock_hint(_d), 20, Color("9fc0e8")))
	var st := Chips.stats(_d)
	var box := UI.card(Color("0b1830"), 14)
	_left.add_child(box)
	var gv := UI.vbox(2)
	box.add_child(gv)
	gv.add_child(UI.kv("Transistores", "%.1f bi" % float(st.transistors), Palette.TEXT, 24))
	gv.add_child(UI.kv("Área do die", "%.0f mm²" % float(st.area), Palette.TEXT, 24))
	gv.add_child(UI.kv("Dies por wafer", "%d" % int(st.dpw), Palette.TEXT, 24))
	gv.add_child(UI.kv("Rendimento (Murphy)", "%d%%" % int(float(st.yield) * 100.0), Palette.GOOD if float(st.yield) > 0.7 else (Palette.WARN if float(st.yield) > 0.45 else Palette.BAD), 24))
	gv.add_child(UI.kv("Custo por chip bom", Fmt.money(float(st.unit_cost)), Palette.ACCENT, 26))
	gv.add_child(UI.kv("Desempenho", "%.2f× referência" % float(st.index), Palette.INFO, 24))
	var mf := float(st.mem_factor)
	gv.add_child(UI.kv("Gargalo de memória", "sem gargalo" if mf >= 0.999 else "-%d%% do desempenho" % int((1.0 - mf) * 100.0), Palette.GOOD if mf >= 0.999 else (Palette.WARN if mf > 0.8 else Palette.BAD), 24))
	gv.add_child(UI.kv("Vazamento (leakage)", "%.1f W" % float(st.leak_w), Palette.TEXT, 24))
	if float(st.sell_frac) > float(st.yield) + 0.001:
		gv.add_child(UI.kv("Dies vendáveis (com binning)", "%d%%" % int(float(st.sell_frac) * 100.0), Palette.GOOD, 24))
	gv.add_child(UI.kv("Gráficos (GPU)", "%.2f× referência" % float(st.gfx), Palette.INFO, 24))
	gv.add_child(UI.kv("Consumo (TDP)", "%.1f W" % float(st.tdp), Palette.TEXT, 24))
	gv.add_child(UI.kv("Risco de bug no tape-out", "%d%%" % int(float(st.bug) * 100.0), Palette.WARN if float(st.bug) > 0.12 else Palette.TEXT, 24))
	var caps := ""
	for cat in GameData.categories():
		caps += "%s %.0fW · " % [str(cat.name), Chips.thermal_cap(str(cat.id), {"thermal": 25})]
	gv.add_child(UI.wrap("Calor suportado (térmica padrão): " + caps.trim_suffix(" · "), 19, Color("9fc0e8")))
	_wafer = WaferView.new()
	_wafer.seed_v = int(_d.cores) * 31 + int(_d.cache) + int(float(_d.clock) * 10.0)
	_wafer.set_chip(float(st.area), float(st.yield))
	_left.add_child(_wafer)
	var why := Chips.blocker(c, _d)
	var btn := UI.button("Desenvolver  —  %s · %d trabalho" % [Fmt.money(Chips.dev_cost(_d)), int(Chips.dev_work(_d))], func(): act(Chips.start(c, _d)), "good", 84)
	btn.disabled = why != ""
	_left.add_child(btn)
	if why != "":
		_left.add_child(UI.label(why, 22, Palette.BAD))
	_right_side()

## Resume quais componentes o projeto atual libera no estúdio de produtos.
func _unlock_hint(d: Dictionary) -> String:
	var caps := Chips.caps(d)
	var out: Array = []
	for axis in ["performance", "display", "camera", "storage", "sensors", "graphics", "audio"]:
		for p in Components.parts(axis):
			var need: Dictionary = p.get("chip", {})
			if need.is_empty():
				continue
			var ok := true
			if need.has("node") and int(caps.node) < int(need.node):
				ok = false
			if need.has("npu") and int(caps.npu) < int(need.npu):
				ok = false
			if need.has("isp") and bool(need.isp) and not bool(caps.isp):
				ok = false
			if need.has("gpu") and int(caps.gpu) < int(need.gpu):
				ok = false
			if ok:
				out.append(str(p.name))
	return "Libera peças: " + (", ".join(out) if not out.is_empty() else "nenhuma peça avançada") + "."

func _right_side() -> void:
	var c := company
	# planta do chip ao vivo + barras de atributos
	var vc := UI.card(Palette.PANEL_DEEP, 8)
	_right.add_child(vc)
	var vv := UI.vbox(6)
	vc.add_child(vv)
	var cv := ChipView.new(380)
	cv.set_design(_d)
	vv.add_child(cv)
	var stt := Chips.stats(_d)
	var bars := [["Desempenho", clampf(float(stt.index) / 6.0, 0.0, 1.0), Palette.ACCENT],
		["Eficiência", clampf((float(stt.index) / maxf(float(stt.tdp), 0.1)) / 2.0, 0.0, 1.0), Palette.GOOD],
		["Resfriamento (menos calor)", clampf(1.0 - float(stt.tdp) / 25.0, 0.0, 1.0), Palette.INFO],
		["Gráficos", clampf(float(stt.gfx) / 6.0, 0.0, 1.0), Color("ff9a2e")],
		["IA (NPU)", clampf(float(int(_d.get("npu", 0))) / float(Chips.MAX_NPU), 0.0, 1.0), Color("b46bff")]]
	for b in bars:
		var row := UI.hbox(10)
		var lb := UI.label(str(b[0]), 22, Palette.MUTED)
		lb.custom_minimum_size = Vector2(360, 0)
		lb.clip_text = true
		row.add_child(lb)
		var pb := UI.bar(float(b[1]), b[2], 16)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(220, 16)
		pb.show_percentage = false
		row.add_child(pb)
		vv.add_child(row)
	if c.chip_dev != null:
		var card := UI.card(Palette.PANEL, 18)
		_right.add_child(card)
		var v := UI.vbox(8)
		card.add_child(v)
		v.add_child(UI.heading("Em desenvolvimento: %s" % str(c.chip_dev.design.name)))
		_dev_bar = UI.bar(0.0, Palette.ACCENT, 18)
		v.add_child(_dev_bar)
		_dev_label = UI.label("", 22, Palette.MUTED)
		v.add_child(_dev_label)
	var lst := UI.card(Palette.PANEL, 18)
	_right.add_child(lst)
	var lv := UI.vbox(10)
	lst.add_child(lv)
	lv.add_child(UI.heading("Seus processadores"))
	if c.chips.is_empty():
		lv.add_child(UI.wrap("Nenhum chip ainda. Escolha um chip no passo Hardware do estúdio de produtos."))
	for ch in c.chips:
		var st := Chips.chip_stats(ch)
		var thr := ""
		for cat in GameData.categories():
			thr += "%s %d%%  " % [str(cat.name), int(Chips.throttle(c, ch, str(cat.id), {"thermal": 25}) * 100.0)]
		var box := UI.card(Palette.PANEL_ALT, 14)
		lv.add_child(box)
		var outer := UI.hbox(14)
		box.add_child(outer)
		var cbx := ChipBox.new()
		cbx.set_chip(ch)
		outer.add_child(cbx)
		var bv := UI.vbox(4)
		bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer.add_child(bv)
		var h := UI.hbox(8)
		h.add_child(UI.label(str(ch.name), 28, Palette.ACCENT))
		h.add_child(UI.spacer())
		h.add_child(UI.button("Descartar", func(): act(Chips.delete_chip(c, int(ch.id))), "danger", 54, 160))
		bv.add_child(h)
		bv.add_child(UI.wrap("%s · %d núcleos · %.1f GHz · %d MB · NPU %d · GPU %d%s · %d núcleos efic. · %d canais · %s" % [str(Chips.node(str(ch.node)).name), int(ch.cores), float(ch.clock), int(ch.cache), int(ch.npu), int(ch.get("gpu", 0)), " · ISP" if bool(ch.get("isp", false)) else "", int(ch.get("ecores", 0)), int(ch.get("mem", 4)), str(Chips.ARCHS.get(str(ch.get("arch", "bal")), Chips.ARCHS.bal).name)], 22, Palette.MUTED))
		bv.add_child(UI.wrap("custo %s · rendimento %d%% · %.1f W · desempenho %.2f×" % [Fmt.money(float(st.unit_cost)), int(float(st.yield) * 100.0), float(st.tdp), float(st.index)], 22, Palette.TEXT))
		bv.add_child(UI.wrap("Desempenho sustentado: " + thr, 20, Palette.MUTED))
		bv.add_child(UI.label("Bug no tape-out: %d%%  ·  revisão %d" % [int(float(ch.bug) * 100.0), int(ch.get("rev", 0))], 20, Palette.WARN if float(ch.bug) > 0.12 else Palette.MUTED))
		var rwhy := Chips.revision_blocker(c, int(ch.id))
		var rb := UI.button("Nova revisão  —  %s" % Fmt.money(Chips.revision_cost(ch)), func(): act(Chips.revise(c, int(ch.id))), "info", 60)
		rb.disabled = rwhy != ""
		rb.tooltip_text = rwhy
		bv.add_child(rb)
		bv.add_child(UI.wrap("Licenciar para outras marcas (royalties por mês; −%d%% de qualidade nos seus produtos por licenciada):" % int(Chips.LICENSE_DILUTION * 100.0), 20, Palette.MUTED))
		var lf := HFlowContainer.new()
		lf.add_theme_constant_override("h_separation", 8)
		lf.add_theme_constant_override("v_separation", 8)
		bv.add_child(lf)
		for rv in c.market.rivals:
			var rn := str(rv.name)
			if Acquisitions.owns(c, rn):
				continue
			var lic: bool = Chips.licensees(ch).has(rn)
			var license_item := UI.hbox(4)
			license_item.add_child(LogoView.new().setup(Identity.brand_logo(rn), 28.0))
			var lb := UI.button("%s%s  +%s" % ["✓ " if lic else "", rn, Fmt.money(Chips.license_income(c, ch, rn))], func(): act(Chips.license_to(c, int(ch.id), rn, not lic)), "primary" if lic else "normal", 54)
			lb.add_theme_font_size_override("font_size", 20)
			license_item.add_child(lb)
			lf.add_child(license_item)
	lv.add_child(UI.wrap("Chips grandes têm rendimento menor e custo explosivo; clock alto esquenta e estrangula em aparelhos pequenos. Equilibre!", 21))

func live() -> void:
	var c := company
	if c.chip_dev != null and _dev_bar != null:
		_dev_bar.value = float(c.chip_dev.work) / float(c.chip_dev.req)
		_dev_label.text = "%d%% — engenheiros trabalham no projeto" % int(100.0 * float(c.chip_dev.work) / float(c.chip_dev.req))
