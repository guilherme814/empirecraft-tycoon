class_name HudIcon
extends RefCounted
## Ícones vetoriais da HUD desenhados por código (obra própria, sem arquivos). Grade de 24x24.
## Cada função de departamento tem um ícone único.

const KINDS := ["home", "building", "people", "cube", "flask", "factory", "store", "globe", "coins", "chart", "pause", "play",
	"ff", "calendar", "wallet", "user", "bell", "gear", "menu", "close", "chev_r", "chev_l", "list", "gauge", "layers", "key", "tag",
	"folder", "resume", "book", "info", "exit", "rotate", "check", "trash", "palette", "undo", "redo"]

static func _pt(r: Rect2, x: float, y: float) -> Vector2:
	return r.position + Vector2(x, y) / 24.0 * r.size

static func _line(ci: CanvasItem, r: Rect2, pts: Array, col: Color, w: float, closed: bool = false) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(_pt(r, p[0], p[1]))
	if closed:
		arr.append(arr[0])
	ci.draw_polyline(arr, col, w, true)

static func _ellipse(ci: CanvasItem, r: Rect2, cx: float, cy: float, rx: float, ry: float, col: Color, w: float) -> void:
	var arr := PackedVector2Array()
	for i in 25:
		var a := TAU * float(i) / 24.0
		arr.append(_pt(r, cx + cos(a) * rx, cy + sin(a) * ry))
	ci.draw_polyline(arr, col, w, true)

static func _arc(ci: CanvasItem, r: Rect2, cx: float, cy: float, rad: float, a0: float, a1: float, col: Color, w: float) -> void:
	ci.draw_arc(_pt(r, cx, cy), rad / 24.0 * r.size.x, a0, a1, 20, col, w, true)

static func paint(ci: CanvasItem, kind: String, r: Rect2, col: Color) -> void:
	var w := maxf(1.6, r.size.x / 11.0)
	match kind:
		"home":
			_line(ci, r, [[3, 12], [12, 4], [21, 12]], col, w)
			_line(ci, r, [[6, 10.5], [6, 20], [18, 20], [18, 10.5]], col, w)
			_line(ci, r, [[10, 20], [10, 14.5], [14, 14.5], [14, 20]], col, w)
		"building":
			_line(ci, r, [[6, 21], [6, 3], [18, 3], [18, 21]], col, w)
			_line(ci, r, [[3, 21], [21, 21]], col, w)
			for yy in [7.0, 11.0]:
				_line(ci, r, [[9.5, yy], [10.5, yy]], col, w)
				_line(ci, r, [[13.5, yy], [14.5, yy]], col, w)
			_line(ci, r, [[10.5, 21], [10.5, 16], [13.5, 16], [13.5, 21]], col, w)
		"people":
			ci.draw_arc(_pt(r, 9, 8), 3.2 / 24.0 * r.size.x, 0, TAU, 20, col, w, true)
			_arc(ci, r, 9, 20, 6.0, PI * 1.08, PI * 1.92, col, w)
			ci.draw_arc(_pt(r, 17, 9), 2.6 / 24.0 * r.size.x, 0, TAU, 20, col, w, true)
			_arc(ci, r, 17.5, 20, 4.4, PI * 1.1, PI * 1.9, col, w)
		"cube":
			_line(ci, r, [[12, 3], [20, 7.5], [20, 16.5], [12, 21], [4, 16.5], [4, 7.5]], col, w, true)
			_line(ci, r, [[4, 7.5], [12, 12], [20, 7.5]], col, w)
			_line(ci, r, [[12, 12], [12, 21]], col, w)
		"flask":
			_line(ci, r, [[9, 3], [15, 3]], col, w)
			_line(ci, r, [[10, 3], [10, 10], [4.5, 19.5], [19.5, 19.5], [14, 10], [14, 3]], col, w)
			_line(ci, r, [[7.4, 15], [16.6, 15]], col, w)
		"factory":
			_line(ci, r, [[3, 20], [3, 10], [9, 14], [9, 10], [15, 14], [15, 7], [18, 7], [18, 20], [3, 20]], col, w)
			_line(ci, r, [[6, 17], [7, 17]], col, w)
			_line(ci, r, [[11, 17], [12, 17]], col, w)
		"store":
			_line(ci, r, [[3, 9], [5, 4], [19, 4], [21, 9], [3, 9]], col, w)
			_line(ci, r, [[5, 9], [5, 20], [19, 20], [19, 9]], col, w)
			_line(ci, r, [[10, 20], [10, 14], [14, 14], [14, 20]], col, w)
		"globe":
			ci.draw_arc(_pt(r, 12, 12), 9.0 / 24.0 * r.size.x, 0, TAU, 32, col, w, true)
			_line(ci, r, [[3, 12], [21, 12]], col, w)
			_ellipse(ci, r, 12, 12, 4.2, 9.0, col, w)
		"coins":
			ci.draw_arc(_pt(r, 12, 12), 9.0 / 24.0 * r.size.x, 0, TAU, 32, col, w, true)
			var f := ThemeDB.fallback_font
			var fs := int(r.size.x * 0.62)
			var ts := f.get_string_size("$", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			ci.draw_string(f, r.position + Vector2((r.size.x - ts.x) * 0.5, r.size.y * 0.5 + fs * 0.35), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		"chart":
			_line(ci, r, [[3, 20], [3, 4]], col, w)
			_line(ci, r, [[3, 20], [21, 20]], col, w)
			_line(ci, r, [[5, 16], [10, 10.5], [13.5, 13.5], [20, 6]], col, w)
			_line(ci, r, [[15.5, 6], [20, 6], [20, 10.5]], col, w)
		"pause":
			ci.draw_rect(Rect2(_pt(r, 6.5, 5), Vector2(3.8, 14) / 24.0 * r.size), col)
			ci.draw_rect(Rect2(_pt(r, 13.7, 5), Vector2(3.8, 14) / 24.0 * r.size), col)
		"play":
			ci.draw_colored_polygon(PackedVector2Array([_pt(r, 7, 4.5), _pt(r, 19, 12), _pt(r, 7, 19.5)]), col)
		"ff":
			ci.draw_colored_polygon(PackedVector2Array([_pt(r, 3, 5), _pt(r, 12, 12), _pt(r, 3, 19)]), col)
			ci.draw_colored_polygon(PackedVector2Array([_pt(r, 12, 5), _pt(r, 21, 12), _pt(r, 12, 19)]), col)
		"calendar":
			_line(ci, r, [[4, 6], [20, 6], [20, 20], [4, 20]], col, w, true)
			_line(ci, r, [[4, 10.5], [20, 10.5]], col, w)
			_line(ci, r, [[8, 3], [8, 7.5]], col, w)
			_line(ci, r, [[16, 3], [16, 7.5]], col, w)
			for p in [[8.0, 14.0], [12.0, 14.0], [16.0, 14.0], [8.0, 17.4], [12.0, 17.4]]:
				ci.draw_circle(_pt(r, p[0], p[1]), w * 0.42, col)
		"wallet":
			_line(ci, r, [[3, 8], [3, 19], [21, 19], [21, 8], [3, 8]], col, w)
			_line(ci, r, [[3, 8], [4, 5], [18, 5], [18, 8]], col, w)
			ci.draw_circle(_pt(r, 16.5, 13.5), w * 0.6, col)
		"user":
			ci.draw_arc(_pt(r, 12, 8), 4.0 / 24.0 * r.size.x, 0, TAU, 24, col, w, true)
			_arc(ci, r, 12, 21, 8.0, PI * 1.12, PI * 1.88, col, w)
		"bell":
			_line(ci, r, [[5, 17], [7, 15], [7, 10], [12, 4.5], [17, 10], [17, 15], [19, 17], [5, 17]], col, w)
			_line(ci, r, [[10, 20], [14, 20]], col, w)
		"gear":
			ci.draw_arc(_pt(r, 12, 12), 3.4 / 24.0 * r.size.x, 0, TAU, 20, col, w, true)
			ci.draw_arc(_pt(r, 12, 12), 7.0 / 24.0 * r.size.x, 0, TAU, 28, col, w, true)
			for i in 8:
				var a := TAU * float(i) / 8.0
				_line(ci, r, [[12 + cos(a) * 7.0, 12 + sin(a) * 7.0], [12 + cos(a) * 10.0, 12 + sin(a) * 10.0]], col, w * 1.25)
		"menu":
			for yy in [6.0, 12.0, 18.0]:
				_line(ci, r, [[4, yy], [20, yy]], col, w * 1.15)
		"close":
			_line(ci, r, [[6, 6], [18, 18]], col, w * 1.2)
			_line(ci, r, [[18, 6], [6, 18]], col, w * 1.2)
		"chev_r":
			_line(ci, r, [[9, 5], [16, 12], [9, 19]], col, w * 1.2)
		"chev_l":
			_line(ci, r, [[15, 5], [8, 12], [15, 19]], col, w * 1.2)
		"list":
			for yy in [6.0, 12.0, 18.0]:
				ci.draw_circle(_pt(r, 5, yy), w * 0.5, col)
				_line(ci, r, [[9, yy], [20, yy]], col, w)
		"gauge":
			_arc(ci, r, 12, 15, 9.0, PI, TAU, col, w)
			_line(ci, r, [[12, 15], [17, 9]], col, w)
			_line(ci, r, [[3, 15], [21, 15]], col, w * 0.7)
		"layers":
			_line(ci, r, [[12, 4], [21, 9], [12, 14], [3, 9], [12, 4]], col, w)
			_line(ci, r, [[3, 13], [12, 18], [21, 13]], col, w)
		"key":
			ci.draw_arc(_pt(r, 8, 12), 4.0 / 24.0 * r.size.x, 0, TAU, 20, col, w, true)
			_line(ci, r, [[12, 12], [21, 12]], col, w)
			_line(ci, r, [[18, 12], [18, 16]], col, w)
		"tag":
			_line(ci, r, [[3, 4], [12, 4], [21, 13], [13, 21], [3, 11], [3, 4]], col, w)
			ci.draw_circle(_pt(r, 7.5, 8.5), w * 0.55, col)
		"folder":
			_line(ci, r, [[3, 19], [3, 6], [9, 6], [11, 8.5], [21, 8.5], [21, 19], [3, 19]], col, w)
			_line(ci, r, [[3, 12], [21, 12]], col, w * 0.7)
		"resume":
			_arc(ci, r, 12, 12, 8.0, PI * 0.15, PI * 1.85, col, w)
			_line(ci, r, [[9.5, 8.5], [16, 12], [9.5, 15.5], [9.5, 8.5]], col, w)
		"book":
			_line(ci, r, [[2, 9], [12, 4], [22, 9], [12, 14], [2, 9]], col, w)
			_line(ci, r, [[6, 11.5], [6, 16], [12, 19], [18, 16], [18, 11.5]], col, w)
			_line(ci, r, [[22, 9], [22, 15]], col, w)
		"info":
			ci.draw_arc(_pt(r, 12, 12), 9.0 / 24.0 * r.size.x, 0, TAU, 28, col, w, true)
			_line(ci, r, [[12, 11], [12, 17]], col, w * 1.15)
			ci.draw_circle(_pt(r, 12, 7.6), w * 0.62, col)
		"rotate":
			_arc(ci, r, 12, 12, 7.5, PI * 0.15, PI * 1.65, col, w)
			_line(ci, r, [[13.6, 2.4], [16.4, 5.4], [12.6, 6.6]], col, w)
		"undo":
			_line(ci, r, [[9, 5], [4.5, 9.5], [9, 14]], col, w)
			_line(ci, r, [[4.5, 9.5], [14.5, 9.5], [19.5, 12.5], [19.5, 16.5], [15.5, 19.5], [8, 19.5]], col, w)
		"redo":
			_line(ci, r, [[15, 5], [19.5, 9.5], [15, 14]], col, w)
			_line(ci, r, [[19.5, 9.5], [9.5, 9.5], [4.5, 12.5], [4.5, 16.5], [8.5, 19.5], [16, 19.5]], col, w)
		"check":
			_line(ci, r, [[4.5, 12.5], [10, 18], [19.5, 6.5]], col, w * 1.35)
		"trash":
			_line(ci, r, [[4, 7], [20, 7]], col, w)
			_line(ci, r, [[9, 7], [9, 4], [15, 4], [15, 7]], col, w)
			_line(ci, r, [[6, 7], [7, 20], [17, 20], [18, 7]], col, w)
			_line(ci, r, [[10.2, 10.5], [10.2, 17]], col, w * 0.8)
			_line(ci, r, [[13.8, 10.5], [13.8, 17]], col, w * 0.8)
		"palette":
			_arc(ci, r, 12, 12, 9.0, PI * 0.1, PI * 1.9, col, w)
			_line(ci, r, [[21, 12], [17, 12]], col, w)
			for pt in [[8.0, 9.0], [12.5, 7.0], [16.0, 9.5], [7.5, 14.0]]:
				ci.draw_circle(_pt(r, pt[0], pt[1]), w * 0.55, col)
		"exit":
			_line(ci, r, [[10, 4], [4, 4], [4, 20], [10, 20]], col, w)
			_line(ci, r, [[9, 12], [20, 12]], col, w)
			_line(ci, r, [[16, 8], [20, 12], [16, 16]], col, w)
