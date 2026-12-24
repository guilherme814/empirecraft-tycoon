class_name VisualDemo
extends Node3D
## Demonstração visual executável: sede da empresa (fachada, recepção, escritório aberto) com 6 funcionários animados.
## Camada de cena: monta o mundo 3D e liga a interface (DemoOverlay) por sinais.

var level: int = QualityProfile.default_level()
var prof: Dictionary = {}
var building: Building
var humans: Array[Human] = []
var fill: DirectionalLight3D
var cam: OrbitCamera
var overlay: DemoOverlay
var sun: DirectionalLight3D
var env: Environment
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var cut_state: int = 0
var night: float = 0.0
var _night_target: float = 0.0
var _world: Node3D
var _diag_on: bool = false
var _t_diag: float = 0.0
@export var headless_build_only: bool = false

func _ready() -> void:
	_build_world()
	if headless_build_only:
		return
	_build_camera_and_ui()
	cam.go_to("Fachada", 0.0)
	overlay.set_active_preset("Fachada")

func _build_world() -> void:
	prof = QualityProfile.settings(level)
	Mats.tex_size = int(prof.tex_size)
	_world = Node3D.new()
	_world.name = "Mundo"
	add_child(_world)
	_environment()
	building = Building.new()
	building.name = "Sede"
	_world.add_child(building)
	building.build(prof)
	_spawn_humans()
	apply_profile()
	_apply_cut()
	_apply_time(night)

func _environment() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_curve = 0.18
	sky_mat.ground_curve = 0.05
	sky_mat.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_density = 0.0014
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.1
	world_env = WorldEnvironment.new()
	world_env.environment = env
	_world.add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.name = "Sol"
	sun.rotation = Vector3(deg_to_rad(-36.0), deg_to_rad(28.0), 0.0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	_world.add_child(sun)
	# luz de preenchimento só para personagens (camada 2): pessoas continuam legíveis à noite
	# sem clarear o cenário inteiro nem gastar sombra.
	fill = DirectionalLight3D.new()
	fill.name = "Preenchimento_Personagens"
	fill.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(-150.0), 0.0)
	fill.light_cull_mask = 2
	fill.shadow_enabled = false
	fill.light_color = Color(0.82, 0.88, 1.0)
	_world.add_child(fill)

func apply_profile() -> void:
	sun.shadow_enabled = bool(prof.sun_shadow)
	sun.directional_shadow_max_distance = float(prof.shadow_dist)
	env.glow_enabled = bool(prof.glow)
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	if is_inside_tree():
		get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][int(prof.msaa)]

func _spawn_humans() -> void:
	var hi: float = prof.human_hi_range
	var specs: Array[Dictionary] = [
		{"name": "Ana_Recepcao", "female": true, "skin": "E8B796", "hair": "3B2314", "hair_style": "long", "jacket": "1E2A44", "top": "F2F2F0", "pants": "1E2A44", "height": 0.97},
		{"name": "Carlos_Visitante", "skin": "C68E6B", "hair": "1C1410", "hair_style": "short", "beard": true, "jacket": "2B3B55", "top": "F4F4F2", "tie": "8C1D2B", "pants": "2B3B55", "briefcase": true, "height": 1.04},
		{"name": "Marina_Gerente", "female": true, "skin": "8D5A3C", "hair": "120C0A", "hair_style": "bun", "top": "B9433A", "pants": "2C2F36", "tablet": true, "height": 1.0},
		{"name": "Pedro_Dev", "skin": "F0C6A5", "hair": "7A4B22", "hair_style": "short", "glasses": true, "top": "DCE3EC", "rolled": true, "pants": "3A3F4B", "lanyard": true, "height": 1.02},
		{"name": "Julia_Dev", "female": true, "skin": "E3AE8B", "hair": "A5622E", "hair_style": "long", "top": "5C7A5A", "pants": "262A31", "height": 0.98},
		{"name": "Rafael_Dev", "skin": "6B4430", "hair": "0A0707", "hair_style": "short", "top": "3B3F46", "pants": "20242B", "glasses": false, "height": 1.0},
	]
	for s in specs:
		var h := Human.new()
		_world.add_child(h)
		h.setup(s, hi)
		humans.append(h)
	# recepcionista sentada atrás do balcão, de frente para quem chega
	humans[0].place_at(Vector3(-14.2, 0.02, -8.55), 0.2, "idle", 0.6)
	# visitante: entra pela porta, conversa na recepção, vai até a sala de reunião e volta
	humans[1].speed = 1.25
	humans[1].start_route([
		{"p": Vector3(-11.0, 0.02, 9.0)},
		{"p": Vector3(-11.0, 0.02, 0.8)},
		{"p": Vector3(-12.6, 0.02, -4.6), "wait": 12.0, "anim": "talk", "face": Vector3(-14.4, 0, -8.2)},
		{"p": Vector3(-9.2, 0.02, -5.4), "wait": 3.0, "anim": "idle", "face": Vector3(-5.0, 0, -7.0)},
		{"p": Vector3(-10.8, 0.02, -2.0)},
		{"p": Vector3(-11.0, 0.02, 3.0)},
		{"p": Vector3(-11.0, 0.02, 9.0)},
	], true)
	# gerente circula pelo escritório
	humans[2].speed = 1.15
	humans[2].start_route([
		{"p": Vector3(7.0, 0.02, -3.0)},
		{"p": Vector3(7.0, 0.02, -9.0), "wait": 6.0, "anim": "talk", "face": Vector3(10.0, 0, -9.6)},
		{"p": Vector3(7.0, 0.02, -15.5)},
		{"p": Vector3(7.0, 0.02, -21.5), "wait": 5.0, "anim": "talk", "face": Vector3(3.5, 0, -21.5)},
		{"p": Vector3(7.0, 0.02, -15.5)},
		{"p": Vector3(7.0, 0.02, -9.0)},
	], true)
	# três desenvolvedores sentados
	var seats := building.bench_seats
	var pick := [0, 7, 14]
	for k in 3:
		var sd: Dictionary = seats[pick[k] % seats.size()]
		var fwd := Vector3(sin(float(sd.yaw)), 0, cos(float(sd.yaw)))
		humans[3 + k].sit_at(sd.pos + fwd * 0.10, float(sd.yaw), "sit_type", 0.4 * float(k))
	for h in humans:
		if building.doors.size() > 0:
			building.doors[0].targets.append(h)

func _build_camera_and_ui() -> void:
	cam = OrbitCamera.new()
	cam.name = "Camera"
	cam.presets = {
		"Fachada": {"target": Vector3(-4, 3.6, 0), "distance": 40.0, "yaw": deg_to_rad(-30.0), "pitch": deg_to_rad(6.0), "fov": 52.0},
		"Recepção": {"target": Vector3(-14, 1.5, -8), "distance": 8.0, "yaw": deg_to_rad(22.0), "pitch": deg_to_rad(4.0), "fov": 66.0},
		"Escritório": {"target": Vector3(11, 1.3, -8), "distance": 17.5, "yaw": deg_to_rad(-149.0), "pitch": deg_to_rad(4.0), "fov": 62.0},
		"Aérea": {"target": Vector3(0, 2.0, -13), "distance": 62.0, "yaw": deg_to_rad(24.0), "pitch": deg_to_rad(52.0), "fov": 48.0},
	}
	add_child(cam)
	cam.current = true
	overlay = DemoOverlay.new()
	add_child(overlay)
	overlay.preset_requested.connect(_on_preset)
	overlay.cutaway_requested.connect(cycle_cutaway)
	overlay.time_requested.connect(toggle_time)
	overlay.quality_requested.connect(cycle_quality)
	overlay.diag_toggled.connect(func(on: bool) -> void: _diag_on = on)
	await get_tree().process_frame
	cam.block_rects = overlay.blocked_rects()

func _on_preset(name: String) -> void:
	cam.go_to(name)
	overlay.set_active_preset(name)
	if name == "Aérea" and cut_state == 0:
		set_cutaway(2)

func cycle_cutaway() -> void:
	set_cutaway((cut_state + 1) % 3)

func set_cutaway(s: int) -> void:
	cut_state = s
	_apply_cut()

func _apply_cut() -> void:
	building.roof.visible = cut_state == 0
	building.upper.visible = cut_state < 2
	if overlay:
		overlay.set_label("corte", ["Corte: Fechado", "Corte: Sem telhado", "Corte: Térreo aberto"][cut_state])

func toggle_time() -> void:
	_night_target = 0.0 if _night_target > 0.5 else 1.0
	if overlay:
		overlay.set_label("hora", "Noite" if _night_target > 0.5 else "Dia")

func _apply_time(n: float) -> void:
	night = n
	var d := Color(0.30, 0.52, 0.86)
	var nt := Color(0.015, 0.03, 0.09)
	sky_mat.sky_top_color = d.lerp(nt, n)
	sky_mat.sky_horizon_color = Color(0.70, 0.80, 0.93).lerp(Color(0.10, 0.15, 0.27), n)
	sky_mat.ground_horizon_color = Color(0.66, 0.72, 0.80).lerp(Color(0.07, 0.10, 0.18), n)
	sky_mat.ground_bottom_color = Color(0.25, 0.3, 0.32).lerp(Color(0.02, 0.03, 0.05), n)
	sun.light_energy = lerpf(1.3, 0.12, n)
	sun.light_color = Color(1.0, 0.96, 0.88).lerp(Color(0.55, 0.65, 1.0), n)
	env.ambient_light_energy = lerpf(1.0, 0.55, n)
	fill.light_energy = lerpf(0.18, 0.75, n)
	env.fog_light_color = Color(0.75, 0.84, 0.95).lerp(Color(0.05, 0.08, 0.16), n)
	env.glow_intensity = lerpf(0.5, 1.0, n)
	Mats.set_emissive_scale(lerpf(1.0, 1.7, n))
	building.set_interior_energy(lerpf(1.0, 1.5, n))

func cycle_quality() -> void:
	level = (level + 1) % 3
	prof = QualityProfile.settings(level)
	if overlay:
		overlay.set_label("qualidade", "Qualidade: " + String(prof.name))
	# reconstrói o mundo com o novo perfil (texturas, luzes, árvores e alcances de detalhe mudam)
	_world.queue_free()
	humans.clear()
	Mats.clear()
	Props.clear()
	await get_tree().process_frame
	_build_world()

var _t_lod: float = 0.0

## LOD de comportamento: só anima quem está no quadro e perto o bastante.
func _update_human_lod() -> void:
	if cam == null:
		return
	var camera: Camera3D = cam.get_viewport().get_camera_3d()
	if camera == null:
		return
	var rng: float = float(prof.human_anim_range)
	for h in humans:
		var p := h.global_position + Vector3(0, 1.0, 0)
		var near := camera.global_position.distance_to(p) < rng
		h.set_animating(near and camera.is_position_in_frustum(p))

func _process(delta: float) -> void:
	_t_lod += delta
	if _t_lod > 0.3:
		_t_lod = 0.0
		_update_human_lod()
	if absf(night - _night_target) > 0.001:
		_apply_time(move_toward(night, _night_target, delta * 0.8))
	if overlay and _diag_on:
		_t_diag += delta
		if _t_diag > 0.4:
			_t_diag = 0.0
			overlay.set_diag_text(diagnostics())

func diagnostics() -> String:
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var obj := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var prim := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vm := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	return "FPS %d\nAnimados %d/%d\nChamadas de desenho %d\nObjetos %d\nTriângulos %s\nMemória %.0f MB · Vídeo %.0f MB\nPerfil: %s" % [fps, _animating_count(), humans.size(), dc, obj, _fmt(int(prim)), mem, vm, prof.name]

func _animating_count() -> int:
	var n := 0
	for h in humans:
		if h.animating:
			n += 1
	return n

static func _fmt(n: int) -> String:
	if n >= 1000:
		return "%.1f mil" % (float(n) / 1000.0)
	return str(n)
