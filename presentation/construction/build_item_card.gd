class_name BuildItemCard
extends Control
## Cartão de um item do catálogo de construção: miniatura, nome e preço. Toque parado escolhe; arrastar rola a lista.

signal pressed(id: String)

var item_id: String = ""
var caption: String = ""
var price: int = 0
var icon_kind: String = "cube"
var thumb: Texture2D = null : set = set_thumb
var selected: bool = false : set = set_selected
var affordable: bool = true : set = set_affordable
var _down: bool = false
var _down_at: Vector2 = Vector2.ZERO

static func make(id: String, cap: String, p: int, icon: String, h: float) -> BuildItemCard:
	var c := BuildItemCard.new()
	c.item_id = id
	c.caption = cap
	c.price = p
	c.icon_kind = icon
	c.custom_minimum_size = Vector2(0, h)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.focus_mode = Control.FOCUS_NONE
	return c

func set_thumb(t: Texture2D) -> void:
	thumb = t
	queue_redraw()

func set_selected(v: bool) -> void:
	selected = v
	queue_redraw()

func set_affordable(v: bool) -> void:
	affordable = v
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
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
				pressed.emit(item_id)
				accept_event()
	elif _down and (e is InputEventMouseMotion or e is InputEventScreenDrag):
		var at: Vector2 = (e as InputEventMouse).position if e is InputEventMouseMotion else (e as InputEventScreenDrag).position
		if TapSlop.moved(_down_at, at):
			_down = false
			queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if selected:
		draw_style_box(HudTheme.active_box(14), r)
	elif _down:
		draw_style_box(HudTheme.pressed_box(14), r)
	else:
		draw_style_box(HudTheme.chip(14), r)
	var font := get_theme_default_font()
	var pad := 8.0
	var fs := HudTheme.FS_SMALL
	var name_h := font.get_height(fs) * 2.0 + 6.0   # duas linhas inteiras, sem encostar no preço
	var price_h := font.get_height(fs + 1) + 8.0
	var tr := Rect2(pad, pad, size.x - pad * 2.0, size.y - pad * 2.0 - name_h - price_h)
	if thumb != null:
		var ts := thumb.get_size()
		var k := minf(tr.size.x / ts.x, tr.size.y / ts.y)
		var dst := ts * k
		draw_texture_rect(thumb, Rect2(tr.position + (tr.size - dst) * 0.5, dst), false)
	else:
		var s := minf(tr.size.x, tr.size.y) * 0.5
		HudIcon.paint(self, icon_kind, Rect2(tr.position + (tr.size - Vector2(s, s)) * 0.5, Vector2(s, s)), Color(HudTheme.MUTED, 0.55))
	draw_multiline_string(font, Vector2(pad + 2.0, size.y - price_h - name_h + font.get_ascent(fs) + 2.0), caption,
		HORIZONTAL_ALIGNMENT_LEFT, size.x - pad * 2.0 - 4.0, fs, 2, HudTheme.TEXT)
	var pc := HudTheme.AMBER if affordable else HudTheme.NEG
	draw_string(font, Vector2(pad + 2.0, size.y - 11.0), HudFormat.usd(price), HORIZONTAL_ALIGNMENT_LEFT, size.x - pad * 2.0, fs + 1, pc)
