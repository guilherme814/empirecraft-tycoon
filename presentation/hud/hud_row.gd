class_name HudRow
extends Control
## Linha de lista da HUD: rótulo à esquerda, valor à direita, seta se clicável.

signal pressed()

var caption: String = ""
var value: String = ""
var clickable: bool = false
var highlighted: bool = false
var value_color: Color = HudTheme.MUTED
var _hover: bool = false
var _down_at: Vector2 = Vector2.ZERO
var _down: bool = false

static func make(cap: String, val: String = "", is_clickable: bool = false, h: float = 46.0) -> HudRow:
	var r := HudRow.new()
	r.caption = cap
	r.value = val
	r.clickable = is_clickable
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_PASS if is_clickable else Control.MOUSE_FILTER_IGNORE
	r.focus_mode = Control.FOCUS_NONE
	return r

func _ready() -> void:
	if clickable:
		mouse_entered.connect(func() -> void:
			_hover = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_hover = false
			_down = false
			queue_redraw())

func _gui_input(e: InputEvent) -> void:
	if not clickable:
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_down = true
			_down_at = mb.position
			queue_redraw()
		elif _down:
			_down = false
			queue_redraw()
			if Rect2(Vector2.ZERO, size).has_point(mb.position) and not TapSlop.moved(_down_at, mb.position):
				pressed.emit()
				accept_event()
	elif _down and (e is InputEventMouseMotion or e is InputEventScreenDrag):
		var at: Vector2 = (e as InputEventMouse).position if e is InputEventMouseMotion else (e as InputEventScreenDrag).position
		if TapSlop.moved(_down_at, at):
			_down = false
			queue_redraw()

func _draw() -> void:
	var font := get_theme_default_font()
	var fs := HudTheme.FS_BODY
	if highlighted:
		draw_style_box(HudTheme.active_box(14), Rect2(Vector2.ZERO, size))
	elif _down:
		draw_style_box(HudTheme.pressed_box(12), Rect2(Vector2.ZERO, size))
	elif _hover:
		draw_style_box(HudTheme.hover_box(12), Rect2(Vector2.ZERO, size))
	var right_pad := 14.0
	if clickable:
		var s := 20.0
		HudIcon.paint(self, "chev_r", Rect2(Vector2(size.x - s - 8.0, (size.y - s) * 0.5), Vector2(s, s)), HudTheme.MUTED)
		right_pad = s + 14.0
	var baseline := size.y * 0.5 + fs * 0.36
	if value != "":
		var vw := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(size.x - right_pad - vw, baseline), value, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.7, fs, value_color)
	var cap_w := size.x - right_pad - 20.0
	if value != "":
		cap_w = maxf(80.0, size.x - right_pad - 28.0 - font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	draw_string(font, Vector2(14.0, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, cap_w, fs, HudTheme.TEXT)
	if not highlighted:
		draw_line(Vector2(10.0, size.y - 0.5), Vector2(size.x - 10.0, size.y - 0.5), HudTheme.EDGE_SOFT, 1.0)
