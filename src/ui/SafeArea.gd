class_name SafeArea
extends RefCounted
## Margens da área segura (entalhe, câmera, barras do sistema), em unidades do canvas.
## Lógica pura, sem autoloads: quem chama passa os dados da janela e da tela.

## win_pos/win_size: janela em px; safe: retângulo seguro em px da tela; scale: px por unidade do canvas.
## Devolve (esquerda, topo, direita, base). Nunca negativo e nunca passa de 12% da tela por lado.
static func insets(win_pos: Vector2, win_size: Vector2, safe: Rect2, scale: float) -> Vector4:
	if win_size.x <= 1.0 or win_size.y <= 1.0 or scale <= 0.0 or safe.size.x <= 1.0 or safe.size.y <= 1.0:
		return Vector4.ZERO
	var l := maxf(0.0, safe.position.x - win_pos.x)
	var t := maxf(0.0, safe.position.y - win_pos.y)
	var r := maxf(0.0, (win_pos.x + win_size.x) - (safe.position.x + safe.size.x))
	var b := maxf(0.0, (win_pos.y + win_size.y) - (safe.position.y + safe.size.y))
	var cap_x := win_size.x * 0.12
	var cap_y := win_size.y * 0.12
	return Vector4(minf(l, cap_x), minf(t, cap_y), minf(r, cap_x), minf(b, cap_y)) / scale

## Lê a tela atual e devolve as margens em unidades do canvas.
static func current(vp: Viewport) -> Vector4:
	var win := DisplayServer.window_get_size()
	var vs := vp.get_visible_rect().size
	if vs.x <= 1.0 or vs.y <= 1.0:
		return Vector4.ZERO
	var scale := minf(float(win.x) / vs.x, float(win.y) / vs.y)
	return insets(Vector2(DisplayServer.window_get_position()), Vector2(win), Rect2(DisplayServer.get_display_safe_area()), scale)
