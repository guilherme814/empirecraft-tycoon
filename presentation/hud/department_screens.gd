class_name DepartmentScreens
extends PanelContainer
## Painel padrão de departamento (gaveta acoplada à esquerda), igual para as oito áreas:
## cabeçalho "‹ TÍTULO | Subtítulo" + X, faixa de subnavegação com as seções e conteúdo.
## Quem decide para onde ir é o NavState; este painel só desenha o estado e pede mudanças.

signal back_requested()
signal close_requested()
signal section_requested(idx: int)

const THUMB := "res://assets/ui/sede_miniatura.png"

var dept_id: String = ""
var section: int = 0
var _title: Label
var _sub: Label
var _chips: HBoxContainer
var _content: VBoxContainer
var _st: CompanyState
var _world: Dictionary = {}
var _built_dept: String = ""
var _tween: Tween

func build() -> void:
	add_theme_stylebox_override("panel", HudTheme.panel(26, HudTheme.GLASS_DEEP))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var back := HudButton.make("chev_l", "Voltar", HudButton.Layout.ICON, Vector2(52, 52))
	back.name = "Voltar"
	back.pressed.connect(func() -> void: back_requested.emit())
	head.add_child(back)
	_title = HudTheme.label("", HudTheme.FS_TITLE, HudTheme.TEXT)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	head.add_child(HudTheme.label("|", HudTheme.FS_TITLE, HudTheme.EDGE))
	_sub = HudTheme.label("", HudTheme.FS_BODY, HudTheme.MUTED)
	_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_sub)
	var x := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(52, 52))
	x.name = "Fechar"
	x.pressed.connect(func() -> void: close_requested.emit())
	head.add_child(x)
	v.add_child(HudTheme.separator())
	var sc_t := ScrollContainer.new()
	sc_t.name = "Subnavegacao"
	sc_t.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc_t.custom_minimum_size = Vector2(0, 64)
	v.add_child(sc_t)
	sc_t.get_h_scroll_bar().modulate.a = 0.35
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 6)
	sc_t.add_child(_chips)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_content)
	visible = false

## Desenha o estado de navegação. `animate` faz uma entrada suave quando o painel acabou de abrir.
func render(nav: NavState, st: CompanyState, world: Dictionary) -> void:
	_st = st
	_world = world
	if not nav.is_open:
		visible = false
		return
	var was_hidden := not visible
	dept_id = nav.dept
	section = nav.section
	var d := DepartmentModel.dept(dept_id)
	_title.text = String(d.get("label", dept_id)).to_upper()
	if _built_dept != dept_id:
		_build_chips(d)
		_built_dept = dept_id
	for k in _chips.get_child_count():
		(_chips.get_child(k) as HudButton).active = k == section
	_show_section()
	visible = true
	if was_hidden and is_inside_tree():
		if _tween != null:
			_tween.kill()
		modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", 1.0, 0.16)
	elif not was_hidden:
		modulate.a = 1.0

func _build_chips(d: Dictionary) -> void:
	for c in _chips.get_children():
		_chips.remove_child(c)
		c.queue_free()
	var i := 0
	for s in d.get("sections", []):
		var b := HudButton.make("", String(s), HudButton.Layout.TEXT, Vector2(24.0 + 11.0 * String(s).length(), 54))
		b.radius = 14
		b.outlined = true
		b.font_size = HudTheme.FS_SMALL
		var idx := i
		b.pressed.connect(func() -> void: section_requested.emit(idx))
		_chips.add_child(b)
		i += 1

func _show_section() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	var d := DepartmentModel.dept(dept_id)
	var secs: Array = d.get("sections", [])
	_sub.text = String(secs[section]) if section < secs.size() else ""
	var cnt := DepartmentModel.section_content(dept_id, section, _st, _world)
	if cnt.get("thumb", false) and ResourceLoader.exists(THUMB):
		var tr := TextureRect.new()
		tr.texture = load(THUMB)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(0, 150)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content.add_child(tr)
	for r in cnt.rows:
		_content.add_child(HudRow.make(String(r[0]), String(r[1]), false, 46.0))
	var note: String = cnt.note
	if note != "":
		var l := HudTheme.label(note, HudTheme.FS_BODY, HudTheme.AMBER if cnt.rows.is_empty() else HudTheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(240, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content.add_child(l)
