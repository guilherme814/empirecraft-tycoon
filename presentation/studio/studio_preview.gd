class_name StudioPreview
extends Control
## Prévia 2D do aparelho (frente e traseira) que muda com as escolhas: cor, material da moldura, quantidade de lentes,
## formato dobrável e acabamento. É a prévia da Parte 2; a Parte 3 troca por um modelo 3D com as vistas de verdade.

const HOLE := Color(0.02, 0.02, 0.03)

var body: Color = Color(0.16, 0.17, 0.19)
var frame: Color = Color(0.74, 0.76, 0.79)
var lenses: int = 1
var fold: bool = false
var finish: String = "fn_matte"
var label: String = ""

## Cartão de cor do modelo (círculo com anel quando selecionado).
class Swatch extends Control:
	signal picked(id: String)
	var color_id: String = ""
	var selected: bool = false
	func _init(id: String = "") -> void:
		color_id = id
		custom_minimum_size = Vector2(56, 56)
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		tooltip_text = String(StudioText.COLOR_NAMES.get(id, id))
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not (e as InputEventMouseButton).pressed:
			if Rect2(Vector2.ZERO, size).has_point((e as InputEventMouseButton).position):
				picked.emit(color_id)
				accept_event()
		elif e is InputEventMouseButton:
			accept_event()
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.30
		draw_circle(c, r, StudioText.COLOR_VALUES.get(color_id, Color.GRAY))
		draw_arc(c, r, 0.0, TAU, 32, Color(1, 1, 1, 0.35), 1.5, true)
		if selected:
			draw_arc(c, r + 6.0, 0.0, TAU, 40, HudTheme.GREEN, 3.0, true)

func set_look(d: SmartphoneDraft, cat: SmartphoneCatalog, name_text: String) -> void:
	body = StudioText.COLOR_VALUES.get(d.color, body)
	var mat := String(d.selections.get("material", ""))
	frame = StudioText.FRAME_VALUES.get(mat, frame)
	lenses = clampi(1 + (d.selections.get("camera_extra", []) as Array).size(), 1, 4)
	var fmt := cat.component(String(d.selections.get("format", "")))
	fold = bool(fmt.get("foldable", false))
	finish = String(d.selections.get("finish", "fn_matte"))
	label = name_text
	queue_redraw()

func _ring(c: Vector2, rx: float, ry: float, col: Color, wd: float) -> void:
	var pts := PackedVector2Array()
	for i in 49:
		var a := TAU * float(i) / 48.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, wd, true)

func _body_box(r: Rect2, col: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(int(r.size.x * 0.13))
	s.set_border_width_all(maxi(2, int(r.size.x * 0.028)))
	s.border_color = frame
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 7)
	s.anti_aliasing = true
	draw_style_box(s, r)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 60.0 or h < 60.0:
		return
	var gap := 16.0
	var front_ratio := 0.76 if fold else 0.47
	var hh := minf(h * 0.76, (w - gap - 20.0) / (front_ratio + 0.47))
	var wf := hh * front_ratio
	var wb := hh * 0.47
	var x0 := (w - (wf + gap + wb)) * 0.5
	var y0 := (h - hh) * 0.5 - h * 0.015
	var base := Vector2(w * 0.5, y0 + hh + hh * 0.03)
	var rx := (wf + wb + gap) * 0.66
	draw_colored_polygon(_ellipse(base, rx, rx * 0.16), Color(0.10, 0.70, 0.66, 0.10))
	_ring(base, rx, rx * 0.16, Color(0.30, 0.90, 0.95, 0.55), 2.5)
	_ring(base, rx * 0.82, rx * 0.13, Color(0.30, 0.90, 0.95, 0.25), 1.5)
	_front(Rect2(x0, y0, wf, hh))
	_back(Rect2(x0 + wf + gap, y0, wb, hh))

func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * float(i) / 48.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _front(r: Rect2) -> void:
	_body_box(r, Color(0.03, 0.04, 0.05))
	var inset := r.size.x * 0.05
	var sr := Rect2(r.position + Vector2(inset, inset), r.size - Vector2(inset, inset) * 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.09, 0.10)
	sb.set_corner_radius_all(int(r.size.x * 0.09))
	sb.anti_aliasing = true
	draw_style_box(sb, sr)
	# papel de parede: ondas verdes dentro da tela
	var lim := sr.size.x * 0.12
	for k in 5:
		var pts := PackedVector2Array()
		var base_y := sr.position.y + sr.size.y * (0.55 + 0.08 * float(k))
		for i in 25:
			var t := float(i) / 24.0
			var x := sr.position.x + lim + (sr.size.x - lim * 2.0) * t
			pts.append(Vector2(x, base_y + sin(t * 5.2 + float(k) * 0.9) * sr.size.y * 0.035))
		draw_polyline(pts, Color(0.20, 0.85, 0.50, 0.55 - 0.08 * float(k)), 2.0, true)
	var font := get_theme_default_font()
	var fs := maxi(12, int(r.size.x * 0.20))
	var tt := "10:24"
	var tw := font.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(sr.position.x + (sr.size.x - tw) * 0.5, sr.position.y + sr.size.y * 0.30), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.92))
	draw_circle(Vector2(sr.position.x + sr.size.x * 0.5, sr.position.y + sr.size.y * 0.035), maxf(2.5, r.size.x * 0.022), HOLE)
	if fold:
		var x := r.position.x + r.size.x * 0.5
		draw_line(Vector2(x, sr.position.y + 4.0), Vector2(x, sr.position.y + sr.size.y - 4.0), Color(0, 0, 0, 0.7), 2.5, true)
		draw_line(Vector2(x + 2.0, sr.position.y + 4.0), Vector2(x + 2.0, sr.position.y + sr.size.y - 4.0), Color(1, 1, 1, 0.08), 1.0, true)

func _back(r: Rect2) -> void:
	_body_box(r, body)
	var inner := r.grow(-r.size.x * 0.03)
	match finish:
		"fn_gloss":
			draw_colored_polygon(PackedVector2Array([inner.position + Vector2(inner.size.x * 0.1, 0), inner.position + Vector2(inner.size.x * 0.55, 0),
				inner.position + Vector2(inner.size.x * 0.15, inner.size.y), inner.position + Vector2(0, inner.size.y)]), Color(1, 1, 1, 0.09))
		"fn_brushed":
			var y := inner.position.y + 6.0
			while y < inner.end.y - 4.0:
				draw_line(Vector2(inner.position.x + 3.0, y), Vector2(inner.end.x - 3.0, y), Color(1, 1, 1, 0.045), 1.0)
				y += 5.0
		"fn_texture":
			var y2 := inner.position.y + 10.0
			while y2 < inner.end.y - 8.0:
				var x2 := inner.position.x + 10.0
				while x2 < inner.end.x - 8.0:
					draw_circle(Vector2(x2, y2), 1.2, Color(1, 1, 1, 0.07))
					x2 += 9.0
				y2 += 9.0
	# módulo de câmeras
	var n := lenses
	var cols := 2 if n == 4 else 1
	var rows := int(ceil(float(n) / float(cols)))
	var lr := r.size.x * 0.095
	var pitch := lr * 2.5
	var mw := pitch * float(cols) + lr * 0.5
	var mh := pitch * float(rows) + lr * 0.5
	var mpos := r.position + Vector2(r.size.x * 0.10, r.size.x * 0.10)
	var mb := StyleBoxFlat.new()
	mb.bg_color = Color(body.r * 0.45, body.g * 0.45, body.b * 0.45, 0.96)
	mb.set_corner_radius_all(int(lr * 0.9))
	mb.set_border_width_all(1)
	mb.border_color = Color(1, 1, 1, 0.16)
	mb.anti_aliasing = true
	draw_style_box(mb, Rect2(mpos, Vector2(mw, mh)))
	for i in n:
		var cx := i % cols
		var cy := i / cols
		var c := mpos + Vector2(lr * 0.25 + pitch * (float(cx) + 0.5), lr * 0.25 + pitch * (float(cy) + 0.5))
		draw_circle(c, lr, Color(0.02, 0.02, 0.03))
		draw_arc(c, lr, 0.0, TAU, 28, Color(0.62, 0.65, 0.68), 2.0, true)
		draw_circle(c, lr * 0.55, Color(0.08, 0.16, 0.34))
		draw_circle(c + Vector2(-lr * 0.2, -lr * 0.2), lr * 0.16, Color(1, 1, 1, 0.55))
	draw_circle(mpos + Vector2(mw + lr * 0.9, lr * 0.7), lr * 0.28, Color(0.98, 0.92, 0.70, 0.9))
