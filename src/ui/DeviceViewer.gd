class_name DeviceViewer
extends SubViewportContainer
## Visualizador 3D: gira sozinho e responde a arrasto. Só renderiza enquanto está visível
## (economiza bateria). Use set_device() para mostrar uma categoria com suas especificações.

var spin_speed: float = 0.45
var _vp: SubViewport
var _ring: MeshInstance3D
var _t: float = 0.0
var _cam: Camera3D
var _pivot: Node3D
var _model: DeviceModel
var _exploded: DeviceExploded
var _internals: bool = false     # visão técnica ligada
var _e: float = 0.0              # 0 = montado, 1 = explodido (anima)
var _cat_now: String = "phone"
var _tech_btn: Button
var _cam_base: Vector3 = Vector3(0, 0.15, 4.0)
var _shadow: MeshInstance3D
var _sweep: OmniLight3D
var _key: String = ""
var _yaw: float = 0.55
var _pitch: float = 0.16
var _idle: float = 0.0
var _dragging: bool = false
var _zoom: float = 1.0
var _fit_zoom: float = 1.0
var _reset_btn: Button
var _touch_points: Dictionary = {}
var _pinch_distance: float = 0.0

func _ready() -> void:
	stretch = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = maxf(custom_minimum_size.y, 360.0)   # respeita um mínimo maior definido por quem usa
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = {"eco": Viewport.MSAA_DISABLED, "bal": Viewport.MSAA_2X, "high": Viewport.MSAA_4X}.get(Saves.gfx, Viewport.MSAA_2X)
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.42, 0.68)
	sky_mat.sky_horizon_color = Color(0.85, 0.88, 0.95)
	sky_mat.ground_horizon_color = Color(0.5, 0.52, 0.6)
	sky_mat.ground_bottom_color = Color(0.1, 0.1, 0.14)
	sky_mat.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_cam = Camera3D.new()
	_cam.environment = env
	_cam.fov = 32.0
	_vp.add_child(_cam)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_energy = 1.25
	_vp.add_child(sun)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-2.4, 1.6, -2.2)
	rim.light_color = Color("ff9a2e")
	rim.light_energy = 1.6
	rim.omni_range = 9.0
	_vp.add_child(rim)

	# luz de varredura: gira em volta e faz o brilho passear pelo metal e pelo vidro
	if Saves.gfx != "eco":
		_sweep = OmniLight3D.new()
		_sweep.light_color = Color(1.0, 0.97, 0.9)
		_sweep.light_energy = 1.4
		_sweep.omni_range = 7.0
		_vp.add_child(_sweep)
		var sp := CPUParticles3D.new()
		sp.amount = 26 if Saves.gfx == "bal" else 48
		sp.lifetime = 4.0
		sp.preprocess = 4.0
		sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sp.emission_sphere_radius = 1.5
		sp.direction = Vector3.UP
		sp.spread = 30.0
		sp.initial_velocity_min = 0.08
		sp.initial_velocity_max = 0.22
		sp.gravity = Vector3.ZERO
		sp.scale_amount_min = 0.4
		sp.scale_amount_max = 1.2
		var sq := QuadMesh.new()
		sq.size = Vector2(0.035, 0.035)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		smat.albedo_color = Color(1.0, 0.86, 0.6, 0.9)
		var sg := Gradient.new()
		sg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		sg.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		var st := GradientTexture2D.new()
		st.gradient = sg
		st.fill = GradientTexture2D.FILL_RADIAL
		st.fill_from = Vector2(0.5, 0.5)
		st.fill_to = Vector2(1.0, 0.5)
		st.width = 32
		st.height = 32
		smat.albedo_texture = st
		sq.material = smat
		sp.mesh = sq
		_vp.add_child(sp)
	# sombra de contato (fixa; não gira com o aparelho)
	_shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	_shadow.mesh = q
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 0.85])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.12), Color(0, 0, 0, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	sm.albedo_texture = gt
	_shadow.material_override = sm
	_shadow.rotation_degrees = Vector3(-90, 0, 0)
	_vp.add_child(_shadow)
	# palco: anel de luz da cor de destaque que pulsa devagar sob o aparelho
	if Saves.gfx != "eco":
		_ring = MeshInstance3D.new()
		var rq := QuadMesh.new()
		rq.size = Vector2(3.4, 3.4)
		_ring.mesh = rq
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var rg := Gradient.new()
		rg.offsets = PackedFloat32Array([0.0, 0.55, 0.70, 0.80, 1.0])
		rg.colors = PackedColorArray([Color(1, 0.6, 0.18, 0.16), Color(1, 0.6, 0.18, 0.05), Color(1, 0.62, 0.2, 0.55), Color(1, 0.6, 0.18, 0.05), Color(0, 0, 0, 0)])
		var rt := GradientTexture2D.new()
		rt.gradient = rg
		rt.fill = GradientTexture2D.FILL_RADIAL
		rt.fill_from = Vector2(0.5, 0.5)
		rt.fill_to = Vector2(1.0, 0.5)
		rt.width = 256
		rt.height = 256
		rm.albedo_texture = rt
		_ring.material_override = rm
		_ring.rotation_degrees = Vector3(-90, 0, 0)
		_vp.add_child(_ring)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_model = DeviceModel.new()
	_pivot.add_child(_model)
	_exploded = DeviceExploded.new()
	_exploded.visible = false
	_pivot.add_child(_exploded)
	_place_camera("phone")
	gui_input.connect(_on_gui_input)
	resized.connect(_update_camera_fit)
	_reset_btn = UI.button("Recentrar", _reset_camera, "normal", 64, 160)
	_reset_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_reset_btn.offset_left = 16.0
	_reset_btn.offset_top = -84.0
	_reset_btn.offset_right = 176.0
	_reset_btn.offset_bottom = -16.0
	add_child(_reset_btn)
	_tech_btn = UI.button("Visão técnica", _toggle_internals, "normal", 64, 280)
	_tech_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_tech_btn.offset_left = -300.0
	_tech_btn.offset_top = -84.0
	_tech_btn.offset_right = -16.0
	_tech_btn.offset_bottom = -16.0
	_tech_btn.visible = false
	add_child(_tech_btn)

func _toggle_internals() -> void:
	set_internals(not _internals)

## Liga/desliga a visão explodida (só smartphone). A transição é animada em _process.
func set_internals(on: bool) -> void:
	_internals = on and _cat_now == "phone"
	if _tech_btn != null:
		_tech_btn.text = "Ver aparelho" if _internals else "Visão técnica"

func _place_camera(cat: String) -> void:
	var dist := DeviceModel.camera_distance(cat)
	_cam_base = Vector3(0, 0.15, dist)
	_update_camera_fit()

## Mantém o produto enquadrado quando o painel muda de proporção (celular/tablet/desktop).
func _update_camera_fit() -> void:
	if _cam == null:
		return
	var aspect := size.x / maxf(size.y, 1.0)
	_fit_zoom = clampf(1.08 / maxf(aspect, 0.55), 1.0, 1.32)
	_apply_camera_position()

func _apply_camera_position() -> void:
	if _cam == null:
		return
	_cam.position = _cam_base * (_zoom * _fit_zoom * (1.0 + 0.55 * _e))
	_cam.look_at(Vector3.ZERO, Vector3.UP)

func _reset_camera() -> void:
	_yaw = 0.55
	_pitch = 0.16
	_zoom = 1.0
	_idle = 2.5
	_apply_camera_position()

## quality_ratio = qualidade / expectativa do mercado (define o acabamento).
func set_device(cat: String, specs: Dictionary, quality_ratio: float, design: Dictionary = {}) -> void:
	var tier := DeviceModel.tier_for(quality_ratio)
	var k := "%s|%s|%d|%s" % [cat, str(specs), tier, str(design)]
	if k == _key:
		return
	_key = k
	_model.build(cat, specs, quality_ratio, design)
	_cat_now = cat
	if _tech_btn != null:
		_tech_btn.visible = cat == "phone"
	if cat != "phone":
		_internals = false
	else:
		_exploded.build(specs, design)
	_shadow.position = Vector3(0, _model.floor_y - 0.05, 0)
	if _ring != null:
		_ring.position = Vector3(0, _model.floor_y - 0.045, 0)
	_place_camera(cat)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if _sweep != null:
		var a := _t * 0.7
		_sweep.position = Vector3(cos(a) * 2.6, 1.2 + 0.5 * sin(_t * 0.4), sin(a) * 2.6 + 1.0)
	if _ring != null:
		var k := 1.0 + 0.04 * sin(_t * 1.6)
		_ring.scale = Vector3(k, k, k)
	if _idle > 0.0:
		_idle -= delta
	elif spin_speed != 0.0:
		_yaw += delta * spin_speed
	var target := 1.0 if _internals else 0.0
	if not is_equal_approx(_e, target):
		_e = move_toward(_e, target, delta * 1.6)
		_exploded.set_explode(_e)
		_model.visible = _e <= 0.001
		_exploded.visible = _e > 0.001
		_apply_camera_position()
		if _tech_btn != null:
			_tech_btn.text = "Ver aparelho" if _internals else "Visão técnica"
	_pivot.rotation = Vector3(_pitch + 0.22 * _e, _yaw, 0)

func _on_gui_input(event: InputEvent) -> void:
	# Desktop: arrastar para girar e roda para aproximar/afastar.
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_rotate_by(event.relative)
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_zoom - 0.07)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom + 0.07)
			accept_event()
	# Android: um dedo gira; dois dedos fazem pinch-to-zoom.
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_points[event.index] = event.position
			if _touch_points.size() == 2:
				var pts: Array = _touch_points.values()
				_pinch_distance = Vector2(pts[0]).distance_to(Vector2(pts[1]))
		else:
			_touch_points.erase(event.index)
			if _touch_points.size() < 2:
				_pinch_distance = 0.0
			accept_event()
	elif event is InputEventScreenDrag:
		if _touch_points.has(event.index):
			_touch_points[event.index] = event.position
		if _touch_points.size() >= 2:
			var pts: Array = _touch_points.values()
			var current_distance := Vector2(pts[0]).distance_to(Vector2(pts[1]))
			if _pinch_distance > 1.0 and current_distance > 1.0:
				_set_zoom(_zoom * (_pinch_distance / current_distance))
			_pinch_distance = current_distance
		else:
			_rotate_by(event.relative)
		accept_event()

func _rotate_by(delta: Vector2) -> void:
	_yaw += delta.x * 0.012
	_pitch = clampf(_pitch + delta.y * 0.006, -0.5, 0.7)
	_idle = 2.5

func _set_zoom(value: float) -> void:
	_zoom = clampf(value, 0.72, 1.55)
	_idle = 2.5
	_apply_camera_position()
