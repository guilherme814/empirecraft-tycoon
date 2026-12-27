class_name LogoView
extends Control
## Mostra um logotipo da biblioteca na cor da marca, opcionalmente sobre uma placa escura arredondada. Só desenho, sem entrada.

var logo_id: String = ""
var color: Color = Color.WHITE
var tile: bool = false

static func make(id: String, px: float, c: Color, with_tile: bool = false) -> LogoView:
	var v := LogoView.new()
	v.logo_id = id
	v.color = c
	v.tile = with_tile
	v.custom_minimum_size = Vector2(px, px)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func set_logo(id: String, c: Color) -> void:
	logo_id = id
	color = c
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if tile:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.06, 0.08, 0.9)
		sb.set_corner_radius_all(int(minf(size.x, size.y) * 0.18))
		draw_style_box(sb, r)
		r = r.grow(-minf(size.x, size.y) * 0.16)
	LogoPainter.paint(self, logo_id, r, color)
