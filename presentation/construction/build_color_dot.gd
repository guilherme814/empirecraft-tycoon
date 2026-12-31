class_name BuildColorDot
extends Control
## Bolinha de cor do modo construção. Toque parado escolhe; arrastar não escolhe (a área toda é uma só lista de toque).

signal pressed(hex: String)

var hex: String = "FFFFFF"
var selected: bool = false : set = set_selected
var _down: bool = false
var _down_at: Vector2 = Vector2.ZERO

static func make(h: String, sel: bool) -> BuildColorDot:
	var d := BuildColorDot.new()
	d.hex = h
	d.selected = sel
	d.custom_minimum_size = Vector2(56, 56)
	d.mouse_filter = Control.MOUSE_FILTER_PASS
	d.focus_mode = Control.FOCUS_NONE
	return d

func set_selected(v: bool) -> void:
	selected = v
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_down = true
			_down_at = mb.position
		elif _down:
			_down = false
			if Rect2(Vector2.ZERO, size).has_point(mb.position) and not TapSlop.moved(_down_at, mb.position):
				pressed.emit(hex)
				accept_event()

func _draw() -> void:
	var c := size * 0.5
	var rad := minf(size.x, size.y) * 0.34
	draw_circle(c, rad, Color.from_string("#" + hex, Color.GRAY))
	draw_arc(c, rad, 0.0, TAU, 28, Color(1, 1, 1, 0.28), 1.5, true)
	if selected:
		draw_arc(c, rad + 6.0, 0.0, TAU, 32, HudTheme.GREEN, 3.0, true)
