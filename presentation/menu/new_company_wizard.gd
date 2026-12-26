class_name NewCompanyWizard
extends Control
## Assistente "Criar Nova Empresa": indicador de etapas à esquerda, conteúdo da etapa no centro, Voltar/Próximo no rodapé.
## A validade das etapas vem do WizardState (domínio); esta tela só desenha e repassa os toques. Voltar nunca apaga escolhas.
## Etapas 2 a 4 ainda não existem e mostram um aviso honesto (entram nas próximas partes do plano de inicialização).

signal closed()

const GOLD := Color(0.95, 0.78, 0.38)
const TITLES := ["Escolha o país e a região", "Identidade da empresa", "Capital e regras", "Revisão final"]
const HINTS := ["Escolha um país e uma região para continuar.", "Esta etapa será construída na próxima parte.",
	"Esta etapa será construída em uma parte futura.", "A criação da empresa será ligada em uma parte futura."]

var state: WizardState
var catalog: CountryCatalog
var compact: bool = false
var steps: Array[WizardStepItem] = []
var back_btn: HudButton
var next_btn: HudButton
var _margin: MarginContainer
var _title: Label
var _hint: Label
var _stepper: VBoxContainer
var _content: PanelContainer
var _views: Array[Control] = []
var _location: WizardStepLocation
var _brand_name: Label

func setup(cat: CountryCatalog, st: WizardState = null) -> void:
	catalog = cat
	state = st if st != null else WizardState.new()
	name = "NewCompanyWizard"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP     # o assistente cobre o menu: toques não vazam para trás
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.05, 0.07, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(v)
	# cabeçalho: marca do jogo à esquerda, título da etapa ao centro
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 10)
	brand.custom_minimum_size = Vector2(260, 0)
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(HudIconView.make("cube", 46, GOLD))
	var bt := VBoxContainer.new()
	bt.add_theme_constant_override("separation", -4)
	bt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand_name = HudTheme.label("EmpireCraft", 30, HudTheme.TEXT)
	bt.add_child(_brand_name)
	bt.add_child(HudTheme.label("— T Y C O O N —", 13, GOLD))
	brand.add_child(bt)
	head.add_child(brand)
	_title = HudTheme.label("", HudTheme.FS_BIG + 4, HudTheme.TEXT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(260, 0)
	balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(balance)
	# corpo
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(body)
	_stepper = VBoxContainer.new()
	_stepper.name = "Etapas"
	_stepper.add_theme_constant_override("separation", 10)
	_stepper.custom_minimum_size = Vector2(250, 0)
	_stepper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_stepper)
	for i in WizardState.STEP_NAMES.size():
		var it := WizardStepItem.make(i, String(WizardState.STEP_NAMES[i]), 66.0)
		var idx := i
		it.pressed.connect(func() -> void: state.go_to(idx, catalog))
		_stepper.add_child(it)
		steps.append(it)
	_content = PanelContainer.new()
	_content.name = "Conteudo"
	_content.add_theme_stylebox_override("panel", HudTheme.panel(28, HudTheme.GLASS))
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_content)
	var stack := Control.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(stack)
	_location = WizardStepLocation.new()
	_location.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(_location)
	_location.setup(state, catalog)
	_views.append(_location)
	for i in range(1, 4):
		var ph := _placeholder(i)
		ph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(ph)
		_views.append(ph)
	# rodapé
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(foot)
	back_btn = HudButton.make("chev_l", "Voltar", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(190, 60))
	back_btn.outlined = true
	back_btn.font_size = HudTheme.FS_BODY
	back_btn.pressed.connect(_on_back)
	foot.add_child(back_btn)
	_hint = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.AMBER)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	foot.add_child(_hint)
	next_btn = HudButton.make("", "Próximo", HudButton.Layout.TEXT, Vector2(330, 60))
	next_btn.font_size = HudTheme.FS_BODY
	next_btn.outlined = true   # desativado ainda mostra o contorno do botão
	next_btn.pressed.connect(func() -> void: state.next(catalog))
	foot.add_child(next_btn)
	state.changed.connect(_refresh)
	_refresh()

func _placeholder(i: int) -> Control:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 10)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(b)
	var t := HudTheme.label(String(WizardState.STEP_NAMES[i]), HudTheme.FS_BIG, HudTheme.TEXT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(t)
	var n := HudTheme.label("Esta etapa ainda não foi construída. Suas escolhas anteriores ficam guardadas: use Voltar à vontade.", HudTheme.FS_BODY, HudTheme.AMBER)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(420, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(n)
	return c

func _on_back() -> void:
	if not state.back():
		closed.emit()

func _refresh() -> void:
	for i in steps.size():
		var it := steps[i]
		it.current = i == state.step
		it.enabled = i <= state.furthest
		it.done = i != state.step and i <= state.furthest and state.step_valid(i, catalog)
	for i in _views.size():
		_views[i].visible = i == state.step
	_location.refresh()
	_title.text = String(TITLES[state.step])
	var can := state.can_next(catalog)
	var nxt: String
	if state.step < WizardState.STEP_REVIEW:
		nxt = "Próximo: %s  →" % String(WizardState.STEP_NAMES[state.step + 1])
	else:
		nxt = "Criar empresa"
	next_btn.caption = nxt
	next_btn.disabled = not can
	next_btn.active = can
	next_btn.queue_redraw()
	back_btn.caption = "Voltar" if state.step > 0 else "Menu"
	back_btn.queue_redraw()
	_hint.text = "" if can else String(HINTS[state.step])

## Ajusta margens (área segura) e tamanhos ao modo compacto.
func apply_layout(vp: Vector2, safe: Vector4, is_compact: bool) -> void:
	compact = is_compact
	var m := 16.0 if compact else 28.0
	_margin.add_theme_constant_override("margin_left", int(m + safe.x))
	_margin.add_theme_constant_override("margin_top", int(m * 0.7 + safe.y))
	_margin.add_theme_constant_override("margin_right", int(m + safe.z))
	_margin.add_theme_constant_override("margin_bottom", int(m * 0.7 + safe.w))
	_stepper.custom_minimum_size.x = 190.0 if compact else 260.0
	for it in steps:
		it.custom_minimum_size.y = 56.0 if compact else 68.0
		it.font_size = HudTheme.FS_SMALL + 1 if compact else HudTheme.FS_BODY
		it.queue_redraw()
	_title.add_theme_font_size_override("font_size", 26 if compact else 32)
	_brand_name.add_theme_font_size_override("font_size", 24 if compact else 30)
	var bw := 200.0 if compact else 260.0
	(_title.get_parent().get_child(0) as Control).custom_minimum_size.x = bw
	(_title.get_parent().get_child(2) as Control).custom_minimum_size.x = bw
	back_btn.custom_minimum_size = Vector2(150 if compact else 190, 56 if compact else 62)
	next_btn.custom_minimum_size = Vector2(300 if compact else 360, 56 if compact else 62)
	_location.set_compact(compact)
	_location.refresh()
