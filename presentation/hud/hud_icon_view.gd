class_name HudIconView
extends Control
## Ícone vetorial simples (só desenho, sem entrada).

var kind: String = ""
var color: Color = HudTheme.TEXT

static func make(k: String, px: float, col: Color = HudTheme.TEXT) -> HudIconView:
	var v := HudIconView.new()
	v.kind = k
	v.color = col
	v.custom_minimum_size = Vector2(px, px)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func _draw() -> void:
	HudIcon.paint(self, kind, Rect2(Vector2.ZERO, size), color)
