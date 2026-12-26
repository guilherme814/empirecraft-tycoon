class_name FlagView
extends Control
## Bandeira de um país (FlagPainter) com moldura fina. Só desenho, sem entrada. Proporção 3:2.

var code: String = ""

static func make(c: String, width: float) -> FlagView:
	var v := FlagView.new()
	v.code = c
	v.custom_minimum_size = Vector2(width, width / 1.5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	FlagPainter.paint(self, code, r)
	draw_rect(r, Color(0, 0, 0, 0.45), false, 1.0)
