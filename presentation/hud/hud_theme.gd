class_name HudTheme
extends RefCounted
## Identidade visual da HUD (Liquid Glass verde-azulado). Cores e estilos num só lugar.
## Sem blur: vidro translúcido com borda fina e brilho sutil (barato em celular).

const GLASS := Color(0.030, 0.125, 0.145, 0.82)
const GLASS_DEEP := Color(0.020, 0.085, 0.105, 0.97)
const EDGE := Color(0.27, 0.80, 0.76, 0.50)
const EDGE_SOFT := Color(0.27, 0.80, 0.76, 0.22)
const TEXT := Color(0.94, 0.98, 0.98)
const MUTED := Color(0.62, 0.79, 0.79)
const GREEN := Color(0.20, 0.82, 0.45)
const GREEN_FILL := Color(0.07, 0.50, 0.27, 0.95)
const CYAN := Color(0.30, 0.88, 0.95)
const POS := Color(0.32, 0.90, 0.52)
const NEG := Color(1.00, 0.48, 0.42)
const AMBER := Color(1.00, 0.72, 0.28)

# Tamanhos em unidades lógicas; multiplicados pelo fator de escala do dispositivo (HudMetrics).
const FS_SMALL := 15
const FS_BODY := 18
const FS_TITLE := 22
const FS_BIG := 26

static func panel(radius: int = 22, fill: Color = GLASS, glow: bool = true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.set_border_width_all(2)
	s.border_color = EDGE
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	if glow:
		s.shadow_color = Color(0.15, 0.95, 0.85, 0.14)
		s.shadow_size = 7
	s.anti_aliasing = true
	return s

static func chip(radius: int = 16) -> StyleBoxFlat:
	var s := panel(radius, Color(0.02, 0.10, 0.12, 0.62), false)
	s.set_border_width_all(1)
	s.border_color = EDGE_SOFT
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

static func active_box(radius: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = GREEN_FILL
	s.set_corner_radius_all(radius)
	s.set_border_width_all(2)
	s.border_color = Color(0.45, 1.0, 0.65, 0.85)
	s.anti_aliasing = true
	return s

## Ação principal do menu (dourado discreto).
static func gold_box(radius: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.80, 0.58, 0.14, 0.96)
	s.set_corner_radius_all(radius)
	s.set_border_width_all(2)
	s.border_color = Color(1.0, 0.86, 0.48, 0.95)
	s.shadow_color = Color(1.0, 0.75, 0.25, 0.22)
	s.shadow_size = 8
	s.anti_aliasing = true
	return s

static func hover_box(radius: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.25, 0.85, 0.80, 0.14)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	return s

static func pressed_box(radius: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.25, 0.85, 0.80, 0.26)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	return s

static func label(text: String, size: int = FS_BODY, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func separator() -> ColorRect:
	var r := ColorRect.new()
	r.color = EDGE_SOFT
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
