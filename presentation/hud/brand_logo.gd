class_name BrandLogo
extends HBoxContainer
## Espaço do logotipo + nome da empresa do jogador (não o nome do jogo). O logotipo oficial ainda não existe: mostra um PLACEHOLDER neutro (caixa tracejada "LOGO").
## Quando existir `res://assets/branding/logo_oficial.png` (registrado em assets/licenses), ele é usado automaticamente.

const OFFICIAL := "res://assets/branding/logo_oficial.png"
var compact: bool = false : set = set_compact
var _name_box: VBoxContainer
var _name: Label
var _sub: Label

class Placeholder extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var c := HudTheme.EDGE
		var d := 6.0
		var x := r.position.x
		while x < r.end.x:
			draw_line(Vector2(x, r.position.y), Vector2(minf(x + d, r.end.x), r.position.y), c, 2.0)
			draw_line(Vector2(x, r.end.y), Vector2(minf(x + d, r.end.x), r.end.y), c, 2.0)
			x += d * 2.0
		var y := r.position.y
		while y < r.end.y:
			draw_line(Vector2(r.position.x, y), Vector2(r.position.x, minf(y + d, r.end.y)), c, 2.0)
			draw_line(Vector2(r.end.x, y), Vector2(r.end.x, minf(y + d, r.end.y)), c, 2.0)
			y += d * 2.0
		var font := get_theme_default_font()
		var ts := font.get_string_size("LOGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(font, (size - ts) * 0.5 + Vector2(0, 11), "LOGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, HudTheme.MUTED)

func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(OFFICIAL):
		var tr := TextureRect.new()
		tr.texture = load(OFFICIAL)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(56, 56)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	else:
		var ph := Placeholder.new()
		ph.name = "LogoPlaceholder"
		ph.custom_minimum_size = Vector2(56, 56)
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ph)
	_name_box = VBoxContainer.new()
	_name_box.add_theme_constant_override("separation", -2)
	_name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_name = HudTheme.label("", 24, HudTheme.TEXT)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.custom_minimum_size = Vector2(200, 0)
	_name_box.add_child(_name)
	_sub = HudTheme.label("", 15, HudTheme.GREEN)
	_name_box.add_child(_sub)
	add_child(_name_box)

func set_compact(v: bool) -> void:
	compact = v
	if _name_box:
		_sub.visible = not v
		_name.add_theme_font_size_override("font_size", 17 if v else 24)
		_name.custom_minimum_size = Vector2(96 if v else 200, 0)

## Logotipo escolhido no assistente (biblioteca de marcas). Sem escolha, mantém o espaço reservado.
func set_brand(logo_id: String, color_id: String) -> void:
	if logo_id == "" or not BrandCatalog.has_logo(logo_id):
		return
	var old := get_node_or_null("LogoPlaceholder")
	if old != null:
		remove_child(old)
		old.queue_free()
	var lv := get_node_or_null("LogoMarca") as LogoView
	if lv == null:
		lv = LogoView.make(logo_id, 56.0, BrandCatalog.color(color_id), true)
		lv.name = "LogoMarca"
		add_child(lv)
		move_child(lv, 0)
	lv.set_logo(logo_id, BrandCatalog.color(color_id))

func set_company(name_s: String, sub_s: String) -> void:
	if _name.text != name_s:
		_name.text = name_s
	if _sub.text != sub_s:
		_sub.text = sub_s
