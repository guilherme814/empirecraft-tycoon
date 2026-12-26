class_name WizardStepItem
extends Control
## Item do indicador de etapas do assistente: círculo numerado (✓ quando concluída), nome e destaque verde na etapa atual.
## Etapas ainda não liberadas aparecem esmaecidas e não respondem ao toque.

signal pressed()

var index: int = 0
var caption: String = ""
var current: bool = false : set = _set_current
var done: bool = false : set = _set_done
var enabled: bool = true : set = _set_enabled
var font_size: int = HudTheme.FS_BODY
var _down: bool = false

static func make(i: int, cap: String, h: float) -> WizardStepItem:
	var w := WizardStepItem.new()
	w.index = i
	w.caption = cap
	w.custom_minimum_size = Vector2(0, h)
	w.mouse_filter = Control.MOUSE_FILTER_STOP
	w.focus_mode = Control.FOCUS_NONE
	w.tooltip_text = cap
	return w

func _set_current(v: bool) -> void:
	current = v
	queue_redraw()

func _set_done(v: bool) -> void:
	done = v
	queue_redraw()

func _set_enabled(v: bool) -> void:
	enabled = v
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if not enabled:
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_down = true
			accept_event()
		elif _down:
			_down = false
			if Rect2(Vector2.ZERO, size).has_point(mb.position):
				pressed.emit()
			accept_event()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(HudTheme.active_box(22) if current else HudTheme.chip(22), r)
	var a := 1.0 if (enabled or current) else 0.4
	var col := Color(HudTheme.TEXT.r, HudTheme.TEXT.g, HudTheme.TEXT.b, a)
	var cs := minf(size.y * 0.66, 40.0)
	var c := Vector2(12.0 + cs * 0.5, size.y * 0.5)
	draw_arc(c, cs * 0.5, 0.0, TAU, 40, col, 2.0, true)
	var font := get_theme_default_font()
	if done and not current:
		draw_polyline(PackedVector2Array([c + Vector2(-cs * 0.2, 0.0), c + Vector2(-cs * 0.05, cs * 0.16), c + Vector2(cs * 0.22, -cs * 0.14)]),
			HudTheme.GREEN, 2.8, true)
	else:
		var n := str(index + 1)
		var ns := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size + 2)
		draw_string(font, c + Vector2(-ns.x * 0.5, (font_size + 2) * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size + 2, col)
	var tx := c.x + cs * 0.5 + 12.0
	var fs := font_size
	while font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - tx - 34.0 and fs > 11:
		fs -= 1
	draw_string(font, Vector2(tx, (size.y + fs * 0.72) * 0.5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if done and not current:
		var t := Vector2(size.x - 20.0, size.y * 0.5)
		draw_polyline(PackedVector2Array([t + Vector2(-6.0, 0.0), t + Vector2(-2.0, 4.5), t + Vector2(6.0, -4.5)]), HudTheme.GREEN, 2.6, true)
