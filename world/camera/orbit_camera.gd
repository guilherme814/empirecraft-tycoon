class_name OrbitCamera
extends Camera3D
## Câmera orbital com mouse (arrastar = girar, botão direito/meio = deslocar, roda = zoom) e toque
## (1 dedo = girar, 2 dedos = pinça + deslocar). Predefinições com transição suave.

var target := Vector3(0, 3, -6)
var distance := 40.0
var yaw := 0.4
var pitch := deg_to_rad(15.0)
var min_dist := 2.5
var max_dist := 110.0
var block_provider: Callable = Callable()   # devolve Array[Rect2] atual da HUD
var block_rects: Array[Rect2] = []   # áreas da interface onde o toque não move a câmera
var presets: Dictionary = {}
var _tw: Tween
var _touches: Dictionary = {}
var _drag_mouse := false
var _pan_mouse := false

func _ready() -> void:
	fov = 58.0
	near = 0.08
	far = 600.0
	_apply()

func _apply() -> void:
	pitch = clampf(pitch, deg_to_rad(-4.0), deg_to_rad(86.0))
	distance = clampf(distance, min_dist, max_dist)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	var pos := target + off
	if pos.y < 0.35:
		pos.y = 0.35
	transform = Transform3D(Basis.looking_at(target - pos, Vector3.UP), pos)

func go_to(preset: String, duration: float = 1.4) -> void:
	if not presets.has(preset):
		return
	var p: Dictionary = presets[preset]
	if _tw != null and _tw.is_valid():
		_tw.kill()
	var ty: float = p.yaw
	ty = yaw + wrapf(ty - yaw, -PI, PI)
	if duration <= 0.0:
		target = p.target
		distance = p.distance
		yaw = ty
		pitch = p.pitch
		fov = p.get("fov", 58.0)
		_apply()
		return
	_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(self, "target", p.target, duration)
	_tw.tween_property(self, "distance", p.distance, duration)
	_tw.tween_property(self, "yaw", ty, duration)
	_tw.tween_property(self, "pitch", p.pitch, duration)
	_tw.tween_property(self, "fov", p.get("fov", 58.0), duration)

func _process(_dt: float) -> void:
	_apply()

## Verdadeiro se o ponto está sobre uma área da interface (o toque ali não move a câmera nem a cena).
func is_blocked(pos: Vector2) -> bool:
	return _blocked(pos)

func _blocked(pos: Vector2) -> bool:
	var rects: Array = block_rects
	if block_provider.is_valid():
		rects = block_provider.call()
	for r in rects:
		if r.has_point(pos):
			return true
	return false

func _orbit(rel: Vector2) -> void:
	yaw -= rel.x * 0.0055
	pitch += rel.y * 0.0045

func _pan(rel: Vector2) -> void:
	var right := global_transform.basis.x
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var k := distance * 0.0016
	target += (-right * rel.x + fwd * rel.y) * k
	target.y = clampf(target.y, 0.0, 12.0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			distance *= 0.9
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			distance *= 1.1
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_drag_mouse = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_pan_mouse = mb.pressed
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _drag_mouse:
			_orbit(mm.relative)
		elif _pan_mouse:
			_pan(mm.relative)
	elif e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			if not _blocked(st.position):
				_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
	elif e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		if not _touches.has(sd.index):
			return
		if _touches.size() == 1:
			_orbit(sd.relative)
		elif _touches.size() >= 2:
			var keys := _touches.keys()
			var a: Vector2 = _touches[keys[0]]
			var b: Vector2 = _touches[keys[1]]
			var d0 := a.distance_to(b)
			_touches[sd.index] = sd.position
			a = _touches[keys[0]]
			b = _touches[keys[1]]
			var d1 := a.distance_to(b)
			if d0 > 8.0 and d1 > 8.0:
				distance *= d0 / d1
			_pan(sd.relative * 0.5)
			return
		_touches[sd.index] = sd.position
