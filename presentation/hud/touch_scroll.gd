class_name TouchScroll
extends RefCounted
## Rolagem só por toque: sem barras para o jogador "pegar"; o arraste do dedo rola, com inércia.
## Toda ScrollContainer da interface passa por aqui, para o comportamento ser o mesmo em todas as telas.
##
## Por que não usar a rolagem nativa: ela só liga quando o sistema se declara "touchscreen" e é bloqueada por
## qualquer botão sob o dedo (um botão com filtro STOP engole o toque, e quase toda lista da HUD é feita de botões).
## Aqui o arraste é tratado pela própria ScrollContainer; os botões usam filtro PASS e cancelam o clique quando o
## dedo se move (veja HudButton), então arrastar sobre um botão rola e só um toque parado escolhe.

const DEADZONE: float = TapSlop.DISTANCE
const MIN_FLING: float = 220.0      # velocidade mínima (px/s) para a inércia continuar
const FLING_TIME: float = 0.38      # quanto tempo de velocidade o dedo "empurra" depois de soltar

## `vertical`: rola na vertical. A horizontal fica sempre desligada (regra da navegação: sem barras para arrastar).
static func apply(sc: ScrollContainer, vertical: bool = true) -> void:
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if vertical else ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	if vertical and not sc.has_meta("touch_driver"):
		var drv := Driver.new(sc)
		sc.set_meta("touch_driver", drv)
		sc.gui_input.connect(drv.on_input)

class Driver extends RefCounted:
	var _sc: ScrollContainer
	var _active: bool = false
	var _dragging: bool = false
	var _start: Vector2 = Vector2.ZERO
	var _pos: float = 0.0
	var _vel: float = 0.0
	var _last_ms: int = 0
	var _tween: Tween

	func _init(sc: ScrollContainer) -> void:
		_sc = sc

	func _max() -> float:
		var bar := _sc.get_v_scroll_bar()
		return maxf(0.0, bar.max_value - bar.page)

	func on_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			var t := e as InputEventScreenTouch
			if t.index != 0:
				return
			if t.pressed:
				_begin(t.position)
			else:
				_end()
			_sc.accept_event()   # a rolagem nativa não pode somar com esta
		elif e is InputEventScreenDrag:
			var d := e as InputEventScreenDrag
			if d.index == 0:
				_move(d.position, d.relative.y)
			_sc.accept_event()
		elif e is InputEventMouseButton:
			var mb := e as InputEventMouseButton
			# o mouse emulado a partir do toque é ignorado: o toque já chega como ScreenTouch/ScreenDrag
			if mb.device == InputEvent.DEVICE_ID_EMULATION or mb.button_index != MOUSE_BUTTON_LEFT:
				return
			if mb.pressed:
				_begin(mb.position)
			else:
				_end()
		elif e is InputEventMouseMotion:
			var mm := e as InputEventMouseMotion
			if mm.device == InputEvent.DEVICE_ID_EMULATION or not _active:
				return
			if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
				_end()
				return
			_move(mm.position, mm.relative.y)

	func _begin(p: Vector2) -> void:
		_kill_fling()
		_active = true
		_dragging = false
		_start = p
		_vel = 0.0
		_last_ms = Time.get_ticks_msec()
		_pos = float(_sc.scroll_vertical)

	func _move(p: Vector2, rel_y: float) -> void:
		if not _active:
			return
		if not _dragging:
			if absf(p.y - _start.y) < DEADZONE:
				return
			_dragging = true
			_pos = float(_sc.scroll_vertical)
		var now := Time.get_ticks_msec()
		var dt := maxf(0.001, float(now - _last_ms) / 1000.0)
		_last_ms = now
		var inst := -rel_y / dt
		_vel = lerpf(_vel, inst, 0.45)
		_pos = clampf(_pos - rel_y, 0.0, _max())
		_sc.scroll_vertical = int(round(_pos))

	func _end() -> void:
		var was := _dragging
		_active = false
		_dragging = false
		if not was or absf(_vel) < MIN_FLING or not _sc.is_inside_tree():
			return
		var target := clampf(_pos + _vel * FLING_TIME, 0.0, _max())
		if absf(target - _pos) < 2.0:
			return
		_kill_fling()
		_tween = _sc.create_tween()
		_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_method(func(v: float) -> void:
			_pos = v
			_sc.scroll_vertical = int(round(v)), _pos, target, 0.55)

	func _kill_fling() -> void:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_tween = null
