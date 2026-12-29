class_name HudButton
extends Control
## Botão da HUD com estados normal / hover / pressionado / ativo (verde) / desativado.
## Desenhado por código (ícone vetorial + texto). Área de toque mínima garantida por `custom_minimum_size`.

signal pressed()

enum Layout { ICON, ICON_LABEL_BELOW, ICON_LABEL_RIGHT, TEXT, TEXT_LEFT }

var kind: String = ""
var caption: String = ""
var layout: int = Layout.ICON
var active: bool = false : set = set_active
var disabled: bool = false : set = set_disabled
var radius: int = 16
var font_size: int = HudTheme.FS_SMALL
var icon_color: Color = HudTheme.TEXT
var outlined: bool = false
var gold: bool = false          # ação principal do menu
var tag: String = ""             # texto auxiliar à direita (TEXT_LEFT), ex.: "3 regiões"
var text_inset: float = 16.0     # margem esquerda do texto (TEXT_LEFT); aumenta quando há um ícone/bandeira à esquerda
var checked: bool = false : set = set_checked   # marca de seleção (círculo verde com ✓) no canto
var badge: int = 0 : set = set_badge
var _hover: bool = false
var _down: bool = false
var _down_at: Vector2 = Vector2.ZERO   # onde o dedo encostou: se ele andar, é arraste e não clique
var _tween: Tween

static func make(k: String, cap: String, lay: int, min_size: Vector2) -> HudButton:
	var b := HudButton.new()
	b.kind = k
	b.caption = cap
	b.layout = lay
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # o toque continua subindo até a lista, que rola com o arraste
	b.tooltip_text = cap
	return b

func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		_down = false
		queue_redraw())

func set_active(v: bool) -> void:
	if active == v:
		return
	active = v
	queue_redraw()

func set_disabled(v: bool) -> void:
	disabled = v
	queue_redraw()

func set_checked(v: bool) -> void:
	checked = v
	queue_redraw()

func set_badge(v: int) -> void:
	badge = v
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if disabled:
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_down = true
			_down_at = mb.position
			queue_redraw()
			# sem accept_event: a lista por trás precisa ver o toque para poder rolar
		elif _down:
			_down = false
			queue_redraw()
			if Rect2(Vector2.ZERO, size).has_point(mb.position) and not TapSlop.moved(_down_at, mb.position):
				_bump()
				pressed.emit()
				accept_event()
	elif _down and (e is InputEventMouseMotion or e is InputEventScreenDrag):
		var at: Vector2 = (e as InputEventMouse).position if e is InputEventMouseMotion else (e as InputEventScreenDrag).position
		if TapSlop.moved(_down_at, at):
			_down = false      # virou arraste: cancela o clique e tira o realce
			queue_redraw()

## Resposta discreta ao toque (sem animação contínua).
func _bump() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	pivot_offset = size * 0.5
	scale = Vector2(0.93, 0.93)
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if outlined and not active and not gold:
		draw_style_box(HudTheme.chip(radius), r)
	if gold and not disabled:
		draw_style_box(HudTheme.gold_box(radius), r)
	elif active:
		draw_style_box(HudTheme.active_box(radius), r)
	elif _down:
		draw_style_box(HudTheme.pressed_box(radius), r)
	elif _hover:
		draw_style_box(HudTheme.hover_box(radius), r)
	var col := Color(0.10, 0.07, 0.0) if (gold and not disabled) else icon_color
	if disabled:
		col = Color(col.r, col.g, col.b, 0.35)
	var font := get_theme_default_font()
	match layout:
		Layout.ICON:
			var s := minf(size.x, size.y) * 0.46
			HudIcon.paint(self, kind, Rect2((size - Vector2(s, s)) * 0.5, Vector2(s, s)), col)
		Layout.ICON_LABEL_BELOW:
			var s2 := minf(size.x, size.y) * 0.42
			var top := size.y * 0.10
			HudIcon.paint(self, kind, Rect2(Vector2((size.x - s2) * 0.5, top), Vector2(s2, s2)), col)
			# o rótulo encolhe até caber na largura (nunca é cortado), com mínimo legível de 11
			var fs := font_size
			var ts := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
			while ts.x > size.x - 6.0 and fs > 11:
				fs -= 1
				ts = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
			draw_string(font, Vector2((size.x - ts.x) * 0.5, size.y - size.y * 0.14), caption,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		Layout.ICON_LABEL_RIGHT:
			var s3 := minf(size.y * 0.52, 30.0)
			HudIcon.paint(self, kind, Rect2(Vector2(size.y * 0.24, (size.y - s3) * 0.5), Vector2(s3, s3)), col)
			draw_string(font, Vector2(size.y * 0.24 + s3 + 12.0, size.y * 0.5 + font_size * 0.36), caption,
				HORIZONTAL_ALIGNMENT_LEFT, size.x - s3 - size.y * 0.5 - 8.0, font_size, col)
		Layout.TEXT:
			var ts2 := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
			draw_string(font, Vector2((size.x - ts2.x) * 0.5, (size.y + font_size * 0.72) * 0.5), caption,
				HORIZONTAL_ALIGNMENT_LEFT, size.x, font_size, col)
		Layout.TEXT_LEFT:
			# item de lista vertical: texto alinhado à esquerda, até 2 linhas (rótulos longos não são cortados)
			var tag_w := 0.0
			if tag != "":
				var tfs := maxi(11, font_size - 2)
				tag_w = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x + 12.0
				draw_string(font, Vector2(size.x - 14.0 - tag_w + 12.0, (size.y + tfs * 0.72) * 0.5), tag,
					HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, Color(col.r, col.g, col.b, col.a * 0.62))
			var tw := maxf(10.0, size.x - text_inset - 12.0 - tag_w)
			var th := font.get_multiline_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, tw, font_size, 2).y
			var by := (size.y - th) * 0.5 + font.get_ascent(font_size)
			draw_multiline_string(font, Vector2(text_inset, by), caption, HORIZONTAL_ALIGNMENT_LEFT, tw, font_size, 2, col)
	if checked:
		var cc := Vector2(size.x - 16.0, 16.0)
		draw_circle(cc, 11.0, HudTheme.GREEN)
		draw_polyline(PackedVector2Array([cc + Vector2(-5.0, 0.5), cc + Vector2(-1.5, 4.0), cc + Vector2(5.0, -3.5)]), Color.WHITE, 2.4, true)
	if badge > 0:
		var c := Vector2(size.x - 12.0, 12.0)
		draw_circle(c, 10.0, Color(0.95, 0.25, 0.25))
		var t := str(mini(badge, 9))
		draw_string(font, c + Vector2(-4.0, 5.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
