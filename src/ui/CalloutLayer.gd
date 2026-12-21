class_name CalloutLayer
extends Control
## Legendas 2D da vista técnica: cada peça recebe um ponto, uma linha com cotovelo e o nome/detalhe em colunas
## nas laterais (esquerda e direita), no estilo de desenho técnico. Só desenha; a posição dos pontos vem do 3D.

var data: Array = []        # [{text, sub, p: Vector2}]
var alpha: float = 0.0
var _area: Vector2 = Vector2.ZERO   # tamanho do pai: dentro de um SubViewportContainer a altura própria pode ser 0
const ACCENT := Color("ff9a2e")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _draw() -> void:
	if alpha <= 0.01 or data.is_empty():
		return
	var font := get_theme_default_font()
	_area = (get_parent() as Control).size if get_parent() is Control else size
	var cx := _area.x * 0.5
	var left: Array = []
	var right: Array = []
	for d in data:
		(left if (d.p as Vector2).x < cx else right).append(d)
	# distribui cada coluna de cima para baixo, na ordem das peças
	_column(left, true, font)
	_column(right, false, font)

func _column(items: Array, is_left: bool, font: Font) -> void:
	if items.is_empty():
		return
	items.sort_custom(func(a, b): return (a.p as Vector2).y < (b.p as Vector2).y)
	var top := 28.0
	var bottom := _area.y - 90.0
	var step := minf(64.0, (bottom - top) / maxf(float(items.size()), 1.0))
	var used := step * float(items.size())
	var y0 := clampf(_area.y * 0.5 - used * 0.5, top, maxf(top, bottom - used))
	var col := Color(1, 1, 1, alpha)
	var dim := Color(0.72, 0.78, 0.9, alpha)
	var acc := Color(ACCENT.r, ACCENT.g, ACCENT.b, alpha)
	var line := Color(0.75, 0.85, 1.0, alpha * 0.85)
	for i in items.size():
		var d: Dictionary = items[i]
		var p: Vector2 = d.p
		var ly := y0 + step * (float(i) + 0.5)
		var title := str(d.text)
		var sub := str(d.sub)
		var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var w := maxf(tw, sw)
		var edge: float
		var tx: float
		if is_left:
			tx = 18.0
			edge = tx + w + 10.0
		else:
			tx = _area.x - 18.0 - w
			edge = tx - 10.0
		var elbow := Vector2(edge + (28.0 if is_left else -28.0), ly)
		draw_polyline(PackedVector2Array([Vector2(edge, ly), elbow, p]), line, 1.6, true)
		draw_circle(p, 6.0, Color(0, 0, 0, alpha * 0.6))
		draw_circle(p, 4.5, acc)
		draw_string(font, Vector2(tx, ly - 2.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
		if sub != "":
			draw_string(font, Vector2(tx, ly + 18.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, dim)
