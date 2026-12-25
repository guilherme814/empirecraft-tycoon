class_name HudMetrics
extends RefCounted
## Escala e modo compacto da HUD. Calculado só com dados de tela (DPI e tamanho), sem depender da cena.
## Celulares têm pixels pequenos: sem escala, um botão de 64 px teria ~4 mm. A escala deixa o toque confortável.

const COMPACT_LOGICAL_HEIGHT := 760.0

## Fator de escala para o tamanho físico da tela. Desktop (~96-140 dpi) fica em 1.0.
static func scale_for(dpi: float, screen_h_px: float) -> float:
	var d := dpi if dpi > 0.0 else 96.0
	var s := clampf(d / 220.0, 1.0, 1.75)
	# nunca deixa a altura lógica abaixo de 560 (sobraria pouco cenário)
	if screen_h_px > 0.0:
		s = minf(s, screen_h_px / 560.0)
	return maxf(1.0, s)

static func is_compact(logical_size: Vector2) -> bool:
	return logical_size.y < COMPACT_LOGICAL_HEIGHT or logical_size.x < 1100.0

## Margens seguras (esq, topo, dir, base) em unidades lógicas, a partir da área segura da tela (px físicos).
static func safe_insets(safe: Rect2i, screen: Vector2i, logical_per_px: float) -> Vector4:
	if safe.size.x <= 0 or screen.x <= 0:
		return Vector4.ZERO
	var l := float(maxi(0, safe.position.x)) * logical_per_px
	var t := float(maxi(0, safe.position.y)) * logical_per_px
	var r := float(maxi(0, screen.x - (safe.position.x + safe.size.x))) * logical_per_px
	var b := float(maxi(0, screen.y - (safe.position.y + safe.size.y))) * logical_per_px
	return Vector4(l, t, r, b)

## Escala a aplicar na janela neste aparelho (1.0 no PC). `force` > 0 sobrepõe (capturas e testes).
static func device_scale(force: float = 0.0) -> float:
	if force > 0.0:
		return force
	if not (OS.has_feature("mobile") or OS.get_name() == "Android"):
		return 1.0
	return scale_for(float(DisplayServer.screen_get_dpi()), float(DisplayServer.screen_get_size().y))
