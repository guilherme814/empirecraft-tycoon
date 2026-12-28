class_name StudioOptionCard
extends HudButton
## Cartão de uma peça: nome, o que ela entrega, preço por unidade e estado (selecionada, antecipável, travada).
## Reaproveita os estados do HudButton (normal, pressionado, ativo, desativado) e desenha os textos por cima.

var title: String = ""
var sub: String = ""
var price: String = ""
var sub_color: Color = HudTheme.MUTED

static func make_card(t: String, s: String, p: String, h: float) -> StudioOptionCard:
	var b := StudioOptionCard.new()
	b.kind = ""
	b.caption = ""
	b.layout = HudButton.Layout.TEXT_LEFT
	b.custom_minimum_size = Vector2(0, h)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.radius = 14
	b.outlined = true
	b.title = t
	b.sub = s
	b.price = p
	b.tooltip_text = t
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

static func _fit(font: Font, text: String, max_w: float, fs: int, min_fs: int) -> Array:
	var f := fs
	while f > min_fs and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, f).x > max_w:
		f -= 1
	var t := text
	if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, f).x > max_w:
		while t.length() > 2 and font.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, f).x > max_w:
			t = t.substr(0, t.length() - 1)
		t += "…"
	return [t, f]

func _draw() -> void:
	super._draw()
	var font := get_theme_default_font()
	var a := 0.40 if disabled else 1.0
	var inset := 14.0
	var tfs := font_size + 1
	var sfs := maxi(11, font_size - 2)
	var pw := 0.0
	if price != "":
		pw = font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
	var total_h := float(tfs + sfs) + 5.0
	var top := (size.y - total_h) * 0.5
	var tcol := Color(HudTheme.TEXT.r, HudTheme.TEXT.g, HudTheme.TEXT.b, a)
	var t := _fit(font, title, size.x - inset - 38.0, tfs, 12)
	draw_string(font, Vector2(inset, top + font.get_ascent(int(t[1]))), String(t[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(t[1]), tcol)
	var s := _fit(font, sub, size.x - inset * 2.0 - pw - 10.0, sfs, 11)
	var scol := Color(sub_color.r, sub_color.g, sub_color.b, sub_color.a * a)
	var sy := top + float(tfs) + 5.0 + font.get_ascent(int(s[1]))
	draw_string(font, Vector2(inset, sy), String(s[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(s[1]), scol)
	if price != "":
		draw_string(font, Vector2(size.x - inset - pw, sy), price, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, Color(HudTheme.CYAN.r, HudTheme.CYAN.g, HudTheme.CYAN.b, a))
