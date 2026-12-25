class_name BrandLogo
extends HBoxContainer
## Espaço do logotipo + nome do jogo. O logotipo oficial ainda não existe: mostra um PLACEHOLDER neutro (caixa tracejada "LOGO").
## Quando existir `res://assets/branding/logo_oficial.png` (registrado em assets/licenses), ele é usado automaticamente.

const OFFICIAL := "res://assets/branding/logo_oficial.png"
var compact: bool = false : set = set_compact
var _name_box: VBoxContainer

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
	_name_box.add_child(HudTheme.label("EMPIRECRAFT", 24, HudTheme.TEXT))
	_name_box.add_child(HudTheme.label("T Y C O O N", 15, HudTheme.GREEN))
	add_child(_name_box)

func set_compact(v: bool) -> void:
	compact = v
	if _name_box:
		_name_box.visible = not v
