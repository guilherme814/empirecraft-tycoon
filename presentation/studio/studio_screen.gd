class_name StudioScreen
extends PanelContainer
## Studio de Smartphone: cabeçalho, abas de dispositivo, lista de configuração, opções, prévia, análise e etapas.
## Tudo rola só com o dedo (sem barras). Não faz contas: lê StudioSession.ev e chama os comandos da sessão.

signal close_requested()
signal draft_saved()

const TABS := ["Smartphone", "Tablet", "Notebook", "Smartwatch", "Acessórios"]
const TEMPLATE_TEXT := {
	"entry": "Peças simples e baratas, para vender muito.",
	"mid": "Equilíbrio entre custo e desempenho.",
	"premium": "Boas peças, boas câmeras e bom acabamento.",
	"flagship": "O melhor que a época permite.",
	"gaming": "Chip, tela e refrigeração no máximo.",
}

var s: StudioSession
var compact: bool = false
var narrow: bool = false   # janela estreita (< ~1160): o desenho do celular some e sobram só as cores
var group_index: int = 0

var _flash: Label
var _flash_tween: Tween
var _subtitle: Label
var _head_buttons: Array = []
var _tab_buttons: Array = []
var _tab_row: Control
var _color_caption: Label
var _cfg_panel: PanelContainer
var _opt_panel: PanelContainer
var _ana_panel: PanelContainer
var _cfg_buttons: Array = []
var _opt_title: Label
var _opt_scroll: ScrollContainer
var _opt_box: VBoxContainer
var _preview: StudioPreview
var _swatches: Array = []
var _analysis: StudioAnalysis
var _stages_bar: StagesBar
var _total_days: Label
var _start_btn: HudButton
var _reason: Label
var _dialog: StudioDialog
var _pending_delete: String = ""
var _built: bool = false

## Linha das 7 etapas com os dias estimados de cada uma.
class StagesBar extends Control:
	var stages: Array = []
	var compact: bool = false
	func _init() -> void:
		custom_minimum_size = Vector2(0, 72)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var font := get_theme_default_font()
		var fs := 13 if compact else HudTheme.FS_SMALL
		if stages.is_empty():
			draw_string(font, Vector2(8, size.y * 0.5), "Complete o projeto para estimar as etapas.", HORIZONTAL_ALIGNMENT_LEFT, size.x, fs, HudTheme.AMBER)
			return
		var n := stages.size()
		var left := 44.0
		var right := size.x - 44.0
		var y := 18.0
		draw_line(Vector2(left, y), Vector2(right, y), Color(HudTheme.CYAN.r, HudTheme.CYAN.g, HudTheme.CYAN.b, 0.35), 3.0, true)
		for i in n:
			var x := left + (right - left) * float(i) / float(n - 1)
			var last := i == n - 1
			var col := HudTheme.AMBER if last else HudTheme.CYAN
			draw_circle(Vector2(x, y), 12.0, Color(0.02, 0.10, 0.12))
			draw_arc(Vector2(x, y), 12.0, 0.0, TAU, 28, col, 2.5, true)
			if last:
				draw_colored_polygon(PackedVector2Array([Vector2(x - 4.0, y + 4.0), Vector2(x + 5.0, y), Vector2(x - 4.0, y - 5.0)]), col)
			else:
				draw_circle(Vector2(x, y), 4.0, Color(col.r, col.g, col.b, 0.8))
			var st: Dictionary = stages[i]
			var t := String(st.label)
			var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2(x - tw * 0.5, y + 14.0 + fs), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HudTheme.TEXT)
			var d := "%d dias" % int(st.days) if int(st.days) > 0 else "—"
			var dw := font.get_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1).x
			draw_string(font, Vector2(x - dw * 0.5, y + 16.0 + fs * 2.0), d, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1, HudTheme.MUTED)

func build(session: StudioSession) -> void:
	s = session
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", HudTheme.panel(26, HudTheme.GLASS_DEEP))
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	root.add_child(_build_header())
	_tab_row = _build_tabs()
	root.add_child(_tab_row)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 8)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)
	cols.add_child(_build_config())
	cols.add_child(_build_options())
	cols.add_child(_build_preview())
	cols.add_child(_build_analysis())
	root.add_child(_build_stages())
	_dialog = StudioDialog.new()
	_dialog.name = "Dialogo"
	add_child(_dialog)
	_dialog.build()
	_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog.top_level = false
	_built = true
	s.changed.connect(refresh)
	_apply_metrics()
	refresh()

# ------------------------------------------------------------------ montagem

func _build_header() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var back := HudButton.make("chev_l", "Voltar", HudButton.Layout.ICON, Vector2(52, 52))
	back.name = "Voltar"
	back.pressed.connect(func() -> void: close_requested.emit())
	h.add_child(back)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(tv)
	tv.add_child(HudTheme.label("Criação de Smartphone", HudTheme.FS_TITLE + 2, HudTheme.TEXT))
	_subtitle = HudTheme.label("Projete, customize e desenvolva um novo smartphone.", HudTheme.FS_SMALL, HudTheme.MUTED)
	tv.add_child(_subtitle)
	_flash = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.POS)
	_flash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_flash.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_flash.clip_text = true
	h.add_child(_flash)
	var defs := [["Salvar", "Salvar rascunho", "folder", _do_save], ["Carregar", "Carregar", "list", open_load],
		["Modelos", "Modelos", "layers", open_templates], ["Simular", "Simular", "play", open_report]]
	for d in defs:
		var b := HudButton.make(String(d[2]), String(d[1]), HudButton.Layout.ICON_LABEL_RIGHT, Vector2(160, 52))
		b.name = String(d[0])
		b.outlined = true
		b.radius = 16
		b.font_size = HudTheme.FS_SMALL
		b.active = String(d[0]) == "Simular"
		b.pressed.connect(d[3])
		_head_buttons.append(b)
		h.add_child(b)
	return h

func _build_tabs() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for i in TABS.size():
		var b := HudButton.make("", String(TABS[i]), HudButton.Layout.TEXT, Vector2(120, 48))
		b.name = "Aba" + String(TABS[i])
		b.radius = 14
		b.outlined = true
		b.active = i == 0
		b.disabled = i != 0      # os outros dispositivos chegam depois
		b.font_size = HudTheme.FS_SMALL
		_tab_buttons.append(b)
		h.add_child(b)
	return h

func _column(title: String) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", HudTheme.chip(18))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var l := HudTheme.label(title, HudTheme.FS_BODY, HudTheme.TEXT)
	v.add_child(l)
	return [p, v, l]

func _scroll(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	TouchScroll.apply(sc)
	parent.add_child(sc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box

func _build_config() -> Control:
	var c := _column("Configuração do Produto")
	_cfg_panel = c[0]
	var box := _scroll(c[1])
	for i in StudioText.GROUPS.size():
		var g: Dictionary = StudioText.GROUPS[i]
		var b := HudButton.make("", String(g.label), HudButton.Layout.TEXT_LEFT, Vector2(0, 56))
		b.name = "Grupo_" + String(g.id)
		b.radius = 14
		b.outlined = true
		b.font_size = HudTheme.FS_SMALL
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func() -> void: select_group(idx))
		_cfg_buttons.append(b)
		box.add_child(b)
	return _cfg_panel

func _build_options() -> Control:
	var c := _column("")
	_opt_panel = c[0]
	_opt_title = c[2]
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	TouchScroll.apply(sc)
	(c[1] as Control).add_child(sc)
	_opt_scroll = sc
	_opt_box = VBoxContainer.new()
	_opt_box.add_theme_constant_override("separation", 6)
	_opt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_opt_box)
	return _opt_panel

func _build_preview() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", HudTheme.chip(18))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	_preview = StudioPreview.new()
	_preview.custom_minimum_size = Vector2(200, 150)
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_preview)
	_color_caption = HudTheme.label("Cores do modelo", HudTheme.FS_SMALL, HudTheme.MUTED)
	_color_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_color_caption)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 0)
	v.add_child(row)
	for id in SmartphoneDraft.COLORS:
		var sw := StudioPreview.Swatch.new(String(id))
		sw.picked.connect(func(cid: String) -> void: s.set_color(cid))
		_swatches.append(sw)
		row.add_child(sw)
	return p

func _build_analysis() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", HudTheme.chip(18))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ana_panel = p
	var sc := ScrollContainer.new()
	TouchScroll.apply(sc)
	p.add_child(sc)
	_analysis = StudioAnalysis.new()
	_analysis.name = "Analise"
	_analysis.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_analysis)
	_analysis.build()
	_analysis.segment_picked.connect(func(id: String) -> void: s.set_segment(id))
	_analysis.price_requested.connect(func(pr: int) -> void: s.set_price(pr))
	_analysis.rename_requested.connect(func(n: String) -> void: s.rename(n))
	return p

func _build_stages() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", HudTheme.chip(18))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	h.add_child(left)
	left.add_child(HudTheme.label("Etapas de desenvolvimento", HudTheme.FS_BODY, HudTheme.TEXT))
	_stages_bar = StagesBar.new()
	_stages_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_stages_bar)
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 0)
	h.add_child(mid)
	var tl := HudTheme.label("Tempo total estimado", HudTheme.FS_SMALL - 1, HudTheme.MUTED)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(tl)
	_total_days = HudTheme.label("—", HudTheme.FS_TITLE, HudTheme.TEXT)
	_total_days.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_total_days)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 2)
	h.add_child(right)
	_start_btn = HudButton.make("play", "Iniciar Desenvolvimento", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(250, 52))
	_start_btn.name = "IniciarDesenvolvimento"
	_start_btn.outlined = true
	_start_btn.radius = 16
	_start_btn.font_size = HudTheme.FS_SMALL
	_start_btn.disabled = true
	_start_btn.pressed.connect(_start_development)
	right.add_child(_start_btn)
	_reason = HudTheme.label("", HudTheme.FS_SMALL - 2, HudTheme.AMBER)
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_reason)
	return p

# ------------------------------------------------------------------ tamanho

func set_compact(c: bool) -> void:
	if c == compact and _built:
		return
	compact = c
	if _built:
		_apply_metrics()
		refresh()

func set_narrow(n: bool) -> void:
	if n == narrow and _built:
		return
	narrow = n
	if _built:
		_apply_metrics()
		refresh()

func _apply_metrics() -> void:
	_cfg_panel.custom_minimum_size.x = 130.0 if narrow else (190.0 if compact else 250.0)
	_opt_panel.custom_minimum_size.x = 260.0 if narrow else (300.0 if compact else 360.0)
	_ana_panel.custom_minimum_size.x = 280.0 if narrow else (330.0 if compact else 440.0)
	_preview.visible = not narrow
	_preview.custom_minimum_size = Vector2(0, 0) if narrow else Vector2(200, 150)
	_subtitle.visible = not compact and not narrow
	_tab_row.visible = not compact and not narrow # em janelas estreitas, evita abas de dispositivos ainda indisponíveis
	_color_caption.visible = not compact and not narrow
	for sw in _swatches:
		(sw as Control).custom_minimum_size = Vector2(44, 50) if compact else Vector2(56, 56)
	for b in _cfg_buttons:
		(b as HudButton).custom_minimum_size.y = 52.0 if compact else 58.0
	for b in _head_buttons:
		var hb := b as HudButton
		if narrow:
			hb.layout = HudButton.Layout.ICON
			hb.custom_minimum_size = Vector2(52, 52)
		else:
			hb.layout = HudButton.Layout.ICON_LABEL_RIGHT
			hb.custom_minimum_size.x = 128.0 if compact else (206.0 if hb.name == &"Salvar" else 168.0)
		if hb.name == &"Salvar":
			hb.caption = "Salvar" if compact or narrow else "Salvar rascunho"
	for b in _tab_buttons:
		(b as HudButton).custom_minimum_size.x = 112.0 if compact else 140.0
	_stages_bar.compact = compact
	_stages_bar.custom_minimum_size.y = 62.0 if compact else 74.0
	_start_btn.custom_minimum_size.x = 190.0 if narrow else (226.0 if compact else 270.0)
	_analysis.compact = compact

# ------------------------------------------------------------------ atualização

func refresh() -> void:
	if not _built or s == null or not s.ready():
		return
	for i in _cfg_buttons.size():
		var b := _cfg_buttons[i] as HudButton
		b.active = i == group_index
		b.badge = StudioText.group_errors(StudioText.GROUPS[i], s)
	_rebuild_options()
	_preview.set_look(s.draft, s.cat, s.draft.name)
	for sw in _swatches:
		var w := sw as StudioPreview.Swatch
		w.selected = w.color_id == s.draft.color
		w.queue_redraw()
	_analysis.refresh(s)
	_update_stages()

func select_group(i: int) -> void:
	group_index = clampi(i, 0, StudioText.GROUPS.size() - 1)
	refresh()
	_opt_scroll.set_deferred("scroll_vertical", 0)

func _update_stages() -> void:
	var plan := s.plan()
	_stages_bar.stages = plan.stages
	_stages_bar.queue_redraw()
	_total_days.text = ("%d dias úteis" % int(plan.total)) if int(plan.total) > 0 else "—"
	var development := s.development_report()
	var active: Dictionary = development.get("active", {})
	if not active.is_empty():
		_start_btn.disabled = true
		_start_btn.caption = "Desenvolvimento em andamento"
		_reason.text = "%s · %d%% · %d dias restantes" % [
			String(active.get("current_stage", "Desenvolvimento")),
			int(round(float(active.get("progress", 0.0)) * 100.0)),
			int(active.get("remaining_days", 0))]
		_reason.add_theme_color_override("font_color", HudTheme.CYAN if String(active.get("status", "")) == "active" else HudTheme.AMBER)
		return
	var completed: Dictionary = development.get("last_completed", {})
	if String(completed.get("draft_id", "")) == String(s.draft.id) and String(completed.get("status", "")) == "released":
		_start_btn.disabled = true
		_start_btn.caption = "Produto lançado"
		_reason.text = "Produto publicado no mercado e disponível para venda."
		_reason.add_theme_color_override("font_color", HudTheme.POS)
		return
	_start_btn.caption = "Iniciar Desenvolvimento"
	var gate := s.can_start_development()
	_start_btn.disabled = not bool(gate.get("ok", false))
	if bool(gate.get("ok", false)):
		var investment := int(s.ev.get("dev", {}).get("rnd_investment", 0))
		_reason.text = "P&D: %s · %d dias úteis" % [MoneyText.usd(investment), int(plan.total)]
		_reason.add_theme_color_override("font_color", HudTheme.MUTED)
	else:
		_reason.text = String(gate.get("error", "Requisitos pendentes."))
		_reason.add_theme_color_override("font_color", HudTheme.AMBER if not s.has_errors() else HudTheme.NEG)

func _start_development() -> void:
	_analysis.commit_name()
	var result := s.start_development()
	if bool(result.get("ok", false)):
		flash("Desenvolvimento iniciado")
	else:
		flash(String(result.get("error", "Não foi possível iniciar o projeto.")), HudTheme.NEG)
	refresh()

func _rebuild_options() -> void:
	var keep := _opt_scroll.scroll_vertical
	for c in _opt_box.get_children():
		_opt_box.remove_child(c)
		c.queue_free()
	var g: Dictionary = StudioText.GROUPS[group_index]
	_opt_title.text = String(g.label)
	if bool(g.get("colors", false)):
		_color_group()
	else:
		for cid in g.cats:
			_opt_box.add_child(_cat_header(String(cid)))
			var multi := s.cat.is_multi(String(cid))
			for comp in s.cat.in_category(String(cid)):
				_opt_box.add_child(_option_card(String(cid), comp, multi))
		_stat_rows(g)
	_opt_scroll.set_deferred("scroll_vertical", keep)

func _cat_label(cid: String) -> String:
	for c in s.cat.categories:
		if String(c.id) == cid:
			return String(c.label)
	return cid

func _cat_header(cid: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.add_child(HudTheme.label(_cat_label(cid), HudTheme.FS_BODY, HudTheme.CYAN))
	if s.cat.is_multi(cid):
		var n := (s.draft.selections.get(cid, []) as Array).size()
		v.add_child(HudTheme.label("Até 3 · %d escolhida%s" % [n, "" if n == 1 else "s"], HudTheme.FS_SMALL - 2, HudTheme.MUTED))
	return v

func _option_card(cid: String, comp: Dictionary, multi: bool) -> StudioOptionCard:
	var id := String(comp.id)
	var selected := false
	var count := 0
	if multi:
		var list: Array = s.draft.selections.get(cid, [])
		selected = list.has(id)
		count = list.size()
	else:
		selected = String(s.draft.selections.get(cid, "")) == id
	var note := StudioText.availability_note(comp, s)
	var card := StudioOptionCard.make_card(String(comp.name), StudioText.describe(cid, comp), MoneyText.usd(int(round(float(comp.cost)))), 58.0 if compact else 64.0)
	card.name = "Opcao_" + id
	card.font_size = HudTheme.FS_SMALL
	card.active = selected
	card.checked = selected
	match String(note.state):
		"locked":
			card.disabled = true
			card.sub = String(note.text)
		"early":
			card.sub = String(note.text)
			card.sub_color = HudTheme.AMBER
	if multi and not selected and count >= 3:
		card.disabled = true
		card.sub = "Limite de 3 câmeras extras"
	card.pressed.connect(func() -> void:
		if card.disabled:
			return   # peça travada ou limite de extras: o sinal não pode escolher
		if multi:
			s.toggle_extra(id)
		else:
			s.choose(cid, id))
	return card

func _stat_rows(g: Dictionary) -> void:
	if not bool(s.ev.get("complete", false)) or (g.stats as Array).is_empty():
		return
	var st: Dictionary = s.ev.stats
	var rows := {
		"thickness": ["Espessura estimada", "%s mm" % StudioText.f1(float(st.thickness_mm))],
		"weight": ["Peso estimado", "%d g" % int(round(float(st.weight_g)))],
		"thermal": ["Desempenho sustentado (calor)", "%d%%" % int(round(float(st.thermal_factor) * 100.0))],
		"autonomy": ["Autonomia estimada", "%s h" % StudioText.f1(float(st.autonomy_h))],
		"charge": ["Carga rápida", "%d W" % int(st.charge_w)],
	}
	var head := HudTheme.label("Leituras calculadas do projeto", HudTheme.FS_SMALL - 1, HudTheme.MUTED)
	_opt_box.add_child(head)
	for k in g.stats:
		_opt_box.add_child(StudioAnalysis.Row.new(String(rows[k][0]), String(rows[k][1])))

func _color_group() -> void:
	_opt_box.add_child(HudTheme.label("Cor do modelo", HudTheme.FS_BODY, HudTheme.CYAN))
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 6)
	fl.add_theme_constant_override("v_separation", 6)
	_opt_box.add_child(fl)
	for id in SmartphoneDraft.COLORS:
		var b := HudButton.make("", String(StudioText.COLOR_NAMES[id]), HudButton.Layout.TEXT, Vector2(112, 52))
		b.outlined = true
		b.radius = 14
		b.active = s.draft.color == id
		var cid: String = id
		b.pressed.connect(func() -> void: s.set_color(cid))
		fl.add_child(b)
	var l := HudTheme.label("O material e o acabamento são escolhidos em Design & Estrutura. A cor aparece na prévia ao lado.", HudTheme.FS_SMALL, HudTheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(120, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opt_box.add_child(l)

# ------------------------------------------------------------------ ações do cabeçalho

func flash(text: String, col: Color = HudTheme.POS) -> void:
	_flash.text = text
	_flash.add_theme_color_override("font_color", col)
	_flash.modulate.a = 1.0
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if is_inside_tree():
		_flash_tween = create_tween()
		_flash_tween.tween_interval(2.4)
		_flash_tween.tween_property(_flash, "modulate:a", 0.0, 0.5)

func _do_save() -> void:
	_analysis.commit_name()
	var r := s.save()
	if bool(r.ok):
		flash("Rascunho salvo")
		draft_saved.emit()
	else:
		flash(String(r.error), HudTheme.NEG)

func open_load() -> void:
	var box := _dialog.open("Carregar projeto")
	var list := s.drafts()
	if list.is_empty():
		var l := HudTheme.label("Nenhum rascunho salvo ainda. Use Salvar rascunho para guardar o projeto atual.", HudTheme.FS_BODY, HudTheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(200, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(l)
		return
	for d in list:
		var draft := d as SmartphoneDraft
		var ev := SmartphoneEval.evaluate(draft, s.cat, s.ctx())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var load_b := StudioOptionCard.make_card(draft.name, "%s · %s" % [SmartphoneDraft.SEGMENT_NAMES[draft.segment], "nota %d" % int(round(float(ev.get("overall", 0.0)))) if bool(ev.get("complete", false)) else "incompleto"], "", 64.0)
		load_b.name = "Carregar_" + draft.id
		load_b.font_size = HudTheme.FS_SMALL
		var id := draft.id
		load_b.pressed.connect(func() -> void:
			if s.load_draft(id):
				_dialog.close()
				flash("Projeto carregado"))
		row.add_child(load_b)
		var del := HudButton.make("", "Confirmar" if _pending_delete == id else "Apagar", HudButton.Layout.TEXT, Vector2(112, 64))
		del.name = "Apagar_" + draft.id
		del.outlined = true
		del.radius = 14
		del.font_size = HudTheme.FS_SMALL
		del.icon_color = HudTheme.NEG
		del.pressed.connect(func() -> void:
			if _pending_delete == id:
				_pending_delete = ""
				s.delete_draft(id)
			else:
				_pending_delete = id
			open_load())
		row.add_child(del)
		box.add_child(row)

func open_templates() -> void:
	var box := _dialog.open("Modelos prontos")
	var l := HudTheme.label("Troca as peças do projeto por um conjunto pronto, só com tecnologias já disponíveis na época. O nome e a cor ficam.", HudTheme.FS_SMALL, HudTheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(l)
	for kind in SmartphoneTemplates.KINDS:
		var k: String = kind
		var c := StudioOptionCard.make_card(String(SmartphoneDraft.SEGMENT_NAMES[k]), String(TEMPLATE_TEXT[k]), "", 64.0)
		c.name = "Modelo_" + k
		c.font_size = HudTheme.FS_SMALL
		c.pressed.connect(func() -> void:
			s.apply_template(k)
			_dialog.close()
			flash("Modelo %s aplicado" % String(SmartphoneDraft.SEGMENT_NAMES[k])))
		box.add_child(c)

func open_report() -> void:
	var box := _dialog.open("Simulação do projeto")
	var v := StudioReport.verdict(s)
	box.add_child(_wrap(String(v.text), HudTheme.POS if bool(v.ok) else HudTheme.NEG, HudTheme.FS_BODY))
	box.add_child(_wrap("Simulação sem custo: nada é gasto ao simular.", HudTheme.MUTED, HudTheme.FS_SMALL))
	if not bool(s.ev.get("complete", false)):
		return
	for i in s.ev.issues:
		var is_err := String(i.level) == "error"
		box.add_child(_wrap(("● " if is_err else "▲ ") + String(i.text), HudTheme.NEG if is_err else HudTheme.AMBER, HudTheme.FS_SMALL))
	box.add_child(HudTheme.label("Nota por perfil de cliente", HudTheme.FS_BODY, HudTheme.CYAN))
	for p in StudioReport.PROFILE_NAMES:
		box.add_child(StudioAnalysis.ScoreRow.new(String(StudioReport.PROFILE_NAMES[p]), float(s.ev.profile_scores[p])))
	box.add_child(HudTheme.label("Por que cada nota", HudTheme.FS_BODY, HudTheme.CYAN))
	for e in StudioReport.explain(s):
		box.add_child(StudioAnalysis.ScoreRow.new(String(e.name), float(e.score)))
		box.add_child(_wrap(String(e.text), HudTheme.MUTED, HudTheme.FS_SMALL))

func _wrap(text: String, col: Color, fs: int) -> Label:
	var l := HudTheme.label(text, fs, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func dialog_visible() -> bool:
	return _dialog.visible
