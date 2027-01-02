class_name VisualDemo
extends Node3D
## Demonstração visual executável: sede da empresa (fachada, recepção, escritório aberto) com 6 funcionários animados.
## Camada de cena: monta o mundo 3D, cria a sessão de jogo e liga a HUD (HudRoot) por sinais. Não contém regras de jogo.

var level: int = UserSettings.effective_quality()
var prof: Dictionary = {}
var building: Building
var humans: Array[Human] = []
var fill: DirectionalLight3D
var cam: OrbitCamera
var hud: HudRoot
var session: GameSession
var _sel_kind: String = ""
var _sel_target: Variant = null
var _ring: MeshInstance3D
var _press_pos: Vector2 = Vector2.ZERO
var _press_t: int = 0
var _press_ok: bool = false
var sun: DirectionalLight3D
var env: Environment
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var cut_state: int = 0
var build_layer: BuildLayer
var build_ctl: BuildController
var _thumbs: ItemThumbs
var _pre_build_cut: int = 0
var night: float = 0.0
## Relógio visual do dia (0–24 h). AUTO anda com o tempo do jogo; DAY e NIGHT levam a hora até a meta fixa.
var hour: float = DayCycle.HOUR_DAY
var time_mode: int = DayCycle.Mode.DAY
var _glass_t: float = 0.0
var _world: Node3D
var _diag_on: bool = false
var _t_diag: float = 0.0
@export var headless_build_only: bool = false
## Modo menu: só o mundo 3D como fundo (sem HUD, sem toque na cena) com órbita lenta da câmera.
@export var menu_mode: bool = false
var _last_save_day: int = -1
var golden: float = 0.0   # 1 = luz de fim de tarde (menu principal)

func _ready() -> void:
	session = ScenarioLoader.load_session() if menu_mode else GameContext.take(ScenarioLoader.load_session())
	_build_world()
	if headless_build_only:
		return
	_build_camera_and_ui()
	cam.go_to("Fachada", 0.0)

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
	golden = 1.0 if menu_mode else 0.0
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
	env.adjustment_contrast = LightingProfile.CONTRAST
	env.adjustment_saturation = LightingProfile.SATURATION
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
	fill.light_color = LightingProfile.kelvin_color(6500.0)
	_world.add_child(fill)

func apply_profile() -> void:
	sun.shadow_enabled = bool(prof.sun_shadow)
	sun.directional_shadow_max_distance = float(prof.shadow_dist)
	var sh := LightingProfile.shadows(level)   # sombras suaves: filtro, desfoque e opacidade por perfil
	sun.shadow_blur = float(sh.blur)
	sun.shadow_opacity = float(sh.opacity)
	RenderingServer.directional_soft_shadow_filter_set_quality(int(sh.filter))
	env.glow_enabled = bool(prof.glow)
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	if is_inside_tree():
		get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][int(prof.msaa)]

func _spawn_humans() -> void:
	var hi: float = prof.human_hi_range
	var specs: Array[Dictionary] = [
		{"name": "Ana_Recepcao", "display": "Ana", "role": "Recepcionista", "female": true, "skin": "E8B796", "hair": "3B2314", "hair_style": "long", "jacket": "1E2A44", "top": "F2F2F0", "pants": "1E2A44", "height": 0.97},
		{"name": "Carlos_Visitante", "display": "Carlos", "role": "Visitante", "employee": false, "skin": "C68E6B", "hair": "1C1410", "hair_style": "short", "beard": true, "jacket": "2B3B55", "top": "F4F4F2", "tie": "8C1D2B", "pants": "2B3B55", "briefcase": true, "height": 1.04},
		{"name": "Marina_Gerente", "display": "Marina", "role": "Gerente", "female": true, "skin": "8D5A3C", "hair": "120C0A", "hair_style": "bun", "jacket": "15171C", "top": "F2F2F0", "pants": "15171C", "tablet": true, "freckles": true, "height": 1.0},
		{"name": "Pedro_Dev", "display": "Pedro", "role": "Desenvolvedor", "skin": "F0C6A5", "hair": "7A4B22", "hair_style": "short", "glasses": true, "top": "1A1F2E", "rolled": true, "pants": "15171C", "lanyard": true, "logo": true, "height": 1.02},
		{"name": "Julia_Dev", "display": "Julia", "role": "Desenvolvedora", "female": true, "skin": "E3AE8B", "hair": "A5622E", "hair_style": "long", "top": "D8C7B0", "pants": "4A2E22", "earrings": true, "height": 0.98},
		{"name": "Rafael_Dev", "display": "Rafael", "role": "Desenvolvedor", "skin": "6B4430", "hair": "0A0707", "hair_style": "short", "top": "5A6B3A", "pants": "15171C", "glasses": false, "stubble": true, "height": 1.0},
	]
	var founded := session != null and session.state.founded
	for s in specs:
		# empresa fundada pelo assistente: começa só com o jogador, então nenhum funcionário aparece (só o visitante)
		if founded and bool(s.get("employee", true)):
			continue
		var h := Human.new()
		_world.add_child(h)
		h.setup(s, hi)
		humans.append(h)
	if founded:
		_visitor_route(humans[0])
		for h in humans:
			if building.doors.size() > 0:
				building.doors[0].targets.append(h)
		for e in session.state.employees:
			_spawn_hired(e)
		session.state.employee_added.connect(_spawn_hired)
		session.state.employee_removed.connect(_remove_hired)
		_publish_world_info()
		return
	# recepcionista sentada atrás do balcão, de frente para quem chega
	humans[0].place_at(Vector3(-14.2, 0.02, -8.55), 0.2, "idle", 0.6)
	_visitor_route(humans[1])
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
	_register_employees()

## Rota do visitante: entra pela porta, conversa na recepção, vai até a sala de reunião e volta.
func _visitor_route(h: Human) -> void:
	h.speed = 1.25
	h.start_route([
		{"p": Vector3(-11.0, 0.02, 9.0)},
		{"p": Vector3(-11.0, 0.02, 0.8)},
		{"p": Vector3(-12.6, 0.02, -4.6), "wait": 12.0, "anim": "talk", "face": Vector3(-14.4, 0, -8.2)},
		{"p": Vector3(-9.2, 0.02, -5.4), "wait": 3.0, "anim": "idle", "face": Vector3(-5.0, 0, -7.0)},
		{"p": Vector3(-10.8, 0.02, -2.0)},
		{"p": Vector3(-11.0, 0.02, 3.0)},
		{"p": Vector3(-11.0, 0.02, 9.0)},
	], true)

## Contratado entra na sede e senta na mesa que o RH reservou para ele (campo "seat").
func _spawn_hired(e: Dictionary) -> void:
	var si := int(e.get("seat", -1))
	var seats := building.bench_seats
	if si < 0 or si >= seats.size():
		return
	var spec := {"name": "F_" + String(e.id), "display": String(e.name).get_slice(" ", 0), "role": String(e.role), "employee": true,
		"emp_id": String(e.id)}
	spec.merge(e.get("look", {}), true)
	var h := Human.new()
	_world.add_child(h)
	h.setup(spec, float(prof.human_hi_range))
	humans.append(h)
	var sd: Dictionary = seats[si]
	var fwd := Vector3(sin(float(sd.yaw)), 0, cos(float(sd.yaw)))
	h.sit_at(sd.pos + fwd * 0.10, float(sd.yaw), "sit_type", 0.37 * float(si % 7))
	if building.doors.size() > 0:
		building.doors[0].targets.append(h)
	_publish_world_info()

func _remove_hired(id: String) -> void:
	for h in humans.duplicate():
		if String(h.spec.get("emp_id", "")) == id:
			humans.erase(h)
			if building.doors.size() > 0:
				building.doors[0].targets.erase(h)
			h.queue_free()
	_clear_ring()
	if hud != null:
		hud.clear_selection()
	_publish_world_info()

## Os funcionários da sessão são os personagens que trabalham na sede (visitantes não contam).
func _register_employees() -> void:
	for h in humans:
		if bool(h.spec.get("employee", true)):
			session.state.hire_existing(String(h.spec.name), String(h.spec.get("display", h.name)), String(h.spec.get("role", "Funcionário")))
	_publish_world_info()

func _publish_world_info() -> void:
	if session != null:
		session.seat_capacity = building.bench_seats.size()
	if hud == null:
		return
	var occupied := 0
	for h in humans:
		if h.current.begins_with("sit") and bool(h.spec.get("employee", true)) and h.position.y < 3.0:
			occupied += 1
	hud.set_world_info({
		"seats_total": building.bench_seats.size(),
		"seats_occupied": occupied,
		"sectors": ["Recepção", "Escritório aberto", "Sala de reunião", "Showroom", "Pavimento superior"],
		"build_available": build_ctl != null,
	})

func _build_camera_and_ui() -> void:
	cam = OrbitCamera.new()
	cam.name = "Camera"
	cam.presets = {
		"Fachada": {"target": Vector3(-4, 3.6, 0), "distance": 40.0, "yaw": deg_to_rad(-30.0), "pitch": deg_to_rad(6.0), "fov": 52.0},
		"Recepção": {"target": Vector3(-14, 1.5, -8), "distance": 8.0, "yaw": deg_to_rad(22.0), "pitch": deg_to_rad(4.0), "fov": 66.0},
		"Escritório": {"target": Vector3(11, 1.3, -8), "distance": 17.5, "yaw": deg_to_rad(-149.0), "pitch": deg_to_rad(4.0), "fov": 62.0},
		"Aérea": {"target": Vector3(0, 2.0, -13), "distance": 62.0, "yaw": deg_to_rad(24.0), "pitch": deg_to_rad(52.0), "fov": 48.0},
		"Construção": {"target": Vector3(0, 0.0, -13), "distance": 38.0, "yaw": 0.0, "pitch": deg_to_rad(63.0), "fov": 50.0},
	}
	add_child(cam)
	cam.current = true
	if menu_mode:
		cam.set_process_unhandled_input(false)
		return
	session.build_catalog = BuildDataLoader.load_catalog()
	session.build_plan = OfficePlan.make()
	hud = HudRoot.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(session)
	hud.preset_requested.connect(_on_preset)
	hud.draft_saved.connect(_autosave)
	hud.cutaway_requested.connect(cycle_cutaway)
	hud.time_requested.connect(toggle_time)
	hud.quality_requested.connect(cycle_quality)
	hud.diag_toggled.connect(func(on: bool) -> void: _diag_on = on)
	hud.selection_cleared.connect(_clear_ring)
	cam.block_provider = hud.blocked_rects
	_setup_build()
	_publish_world_info()
	hud.settings.set_label("qualidade", "Qualidade: " + String(prof.name))
	hud.settings.set_label("corte", "Corte: Fechado")
	_update_time_label()

# ------------------------------------------------------------------ modo construção

func _setup_build() -> void:
	if not session.build_ready():
		return
	build_layer = BuildLayer.new()
	build_layer.setup(building, session.build_catalog)
	build_ctl = BuildController.new()
	add_child(build_ctl)   # depois da câmera: recebe o toque primeiro e decide se o dedo é do item ou da câmera
	build_ctl.setup(session, cam, build_layer)
	_thumbs = ItemThumbs.new()
	_thumbs.name = "Miniaturas"
	add_child(_thumbs)
	var bh := hud.build_hud
	if bh == null:
		return
	bh.thumbs = _thumbs
	_thumbs.thumb_ready.connect(bh.on_thumb_ready)
	hud.build_requested.connect(_enter_build)
	bh.exit_pressed.connect(_leave_build)
	bh.item_picked.connect(build_ctl.pick_item)
	bh.rotate_pressed.connect(build_ctl.rotate_item)
	bh.rot_step_picked.connect(build_ctl.set_rot_step)
	bh.undo_pressed.connect(build_ctl.undo)
	bh.redo_pressed.connect(build_ctl.redo)
	bh.cancel_pressed.connect(build_ctl.cancel)
	bh.confirm_pressed.connect(build_ctl.confirm)
	bh.sell_pressed.connect(build_ctl.sell)
	bh.color_picked.connect(build_ctl.set_color)
	bh.floor_picked.connect(_on_build_floor)
	build_ctl.state_changed.connect(_on_build_state)
	build_ctl.message.connect(bh.show_message)
	build_ctl.committed.connect(_autosave)

func _enter_build() -> void:
	if build_ctl == null:
		return
	_clear_ring()
	_pre_build_cut = cut_state
	set_cutaway(2)
	hud.enter_build_mode()
	build_ctl.enter("ground")
	cam.go_to("Construção")

func _leave_build() -> void:
	if build_ctl == null or not build_ctl.active:
		return
	build_ctl.leave()
	hud.leave_build_mode()
	set_cutaway(_pre_build_cut)

func _on_build_floor(f: String) -> void:
	build_ctl.set_floor(f)
	set_cutaway(2 if f == "ground" else 1)

func _on_build_state() -> void:
	if hud == null or hud.build_hud == null:
		return
	hud.build_hud.refresh({"mode": build_ctl.mode, "item_id": build_ctl.item_id, "rot": build_ctl.rot, "tilt": build_ctl.tilt,
		"rot_step": build_ctl.rot_step, "color": build_ctl.color, "valid": build_ctl.valid, "reason": build_ctl.reason,
		"warn": build_ctl.warn, "warning": build_ctl.warning, "floor": build_ctl.floor_id,
		"can_undo": session.build_can_undo(), "can_redo": session.build_can_redo(),
		"undo_label": session.build_history.undo_label(), "redo_label": session.build_history.redo_label()})

func _on_preset(name: String) -> void:
	cam.go_to(name)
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
	if hud:
		hud.settings.set_label("corte", ["Corte: Fechado", "Corte: Sem telhado", "Corte: Térreo aberto"][cut_state])

## Botão de hora: Dia -> Noite -> Auto (relógio do jogo) -> Dia.
func toggle_time() -> void:
	set_time_mode((time_mode + 1) % 3)

func set_time_mode(mode: int) -> void:
	time_mode = mode
	if mode == DayCycle.Mode.AUTO and hour == DayCycle.HOUR_DAY:
		hour = DayCycle.START_HOUR
	_update_time_label()

func _update_time_label() -> void:
	if hud == null:
		return
	var txt := DayCycle.mode_name(time_mode)
	if time_mode == DayCycle.Mode.AUTO:
		txt += " " + DayCycle.label(hour)
	hud.settings.set_label("hora", txt)

## Avança a hora conforme o modo e aplica a luz.
func _tick_clock(delta: float) -> void:
	if menu_mode:
		return
	if time_mode == DayCycle.Mode.AUTO:
		hour = DayCycle.advance(hour, delta, session.state.speed, session.state.paused)
	else:
		hour = DayCycle.step_toward(hour, DayCycle.target_hour(time_mode), delta)
	var n := DayCycle.night_factor(hour)
	var g := DayCycle.golden_factor(hour)
	if absf(n - night) > 0.0005 or absf(g - golden) > 0.0005 or int(hour * 60.0) != _last_clock_min:
		golden = g
		_apply_time(n)
		var mins := int(hour * 60.0)
		if mins != _last_clock_min:
			_last_clock_min = mins
			if time_mode == DayCycle.Mode.AUTO and mins % 5 == 0:
				_update_time_label()

var _last_clock_min: int = -1

## Vidro conforme a distância da câmera ao centro do prédio (no máx. 10 vezes por segundo).
func _tick_glass(delta: float) -> void:
	_glass_t += delta
	if _glass_t < 0.1 or cam == null:
		return
	_glass_t = 0.0
	var d := cam.global_position.distance_to(Vector3(0.0, 2.5, -13.0))
	Mats.set_glass_view(LightingProfile.glass(d, night))

func _apply_time(n: float) -> void:
	night = n
	var w := LightingProfile.natural(n, golden)
	sky_mat.sky_top_color = w.sky_top
	sky_mat.sky_horizon_color = w.sky_horizon
	sky_mat.ground_horizon_color = w.ground_horizon
	sky_mat.ground_bottom_color = w.ground_bottom
	sun.light_energy = w.sun_energy
	sun.light_color = w.sun_color
	if menu_mode:
		sun.rotation = Vector3(deg_to_rad(-17.0), deg_to_rad(52.0), 0.0)   # fim de tarde do menu: sol baixo, sombras longas
	else:
		sun.rotation = Vector3(deg_to_rad(-DayCycle.sun_elevation(hour)), deg_to_rad(28.0), 0.0)
	env.ambient_light_color = w.ambient_color
	env.ambient_light_sky_contribution = w.ambient_sky
	env.ambient_light_energy = w.ambient_energy
	fill.light_energy = w.fill_energy
	fill.light_color = w.fill_color
	env.fog_light_color = w.fog_color
	env.glow_intensity = w.glow
	Mats.set_emissive_scale(w.emissive)
	building.set_interior_energy(w.interior)

func cycle_quality() -> void:
	level = (level + 1) % 3
	UserSettings.quality_level = level
	UserSettings.save_all()
	prof = QualityProfile.settings(level)
	if hud:
		hud.settings.set_label("qualidade", "Qualidade: " + String(prof.name))
	_clear_ring()
	if hud:
		hud.clear_selection()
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
	_tick_clock(delta)
	_tick_glass(delta)
	if menu_mode:
		if not UserSettings.reduce_motion:
			cam.yaw += delta * 0.025
		return
	session.tick(delta)
	if session.state.founded and session.state.day_index != _last_save_day and session.state.day_index % 7 == 0:
		_autosave()
	_follow_ring()
	if hud and _diag_on:
		_t_diag += delta
		if _t_diag > 0.4:
			_t_diag = 0.0
			hud.set_diag_text(diagnostics())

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

# ------------------------------------------------------------------ seleção no mundo 3D (toque/clique curto)

const ACTIVITY := {"idle": "Parado", "walk": "Caminhando", "talk": "Conversando", "sit_type": "Trabalhando", "sit_talk": "Em reunião"}
const BUILDING_BOX := AABB(Vector3(-20.5, 0.0, -26.5), Vector3(41.0, 8.6, 27.5))

func _unhandled_input(e: InputEvent) -> void:
	if cam == null or hud == null:
		return
	if build_ctl != null and build_ctl.active:
		return   # na construção o toque é do item e da câmera, não da seleção de funcionários
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_press_pos = mb.position
			_press_t = Time.get_ticks_msec()
			_press_ok = true
		elif _press_ok:
			_press_ok = false
			if mb.position.distance_to(_press_pos) < 14.0 and Time.get_ticks_msec() - _press_t < 450:
				_pick(mb.position)
	elif e is InputEventMouseMotion and _press_ok:
		if (e as InputEventMouseMotion).position.distance_to(_press_pos) > 14.0:
			_press_ok = false

func sector_at(p: Vector3) -> String:
	if p.y > 4.2:
		return "Pavimento superior"
	if p.z > 0.0 or p.x < -20.0 or p.x > 20.0:
		return "Área externa"
	if p.x >= 0.0:
		return "Escritório aberto"
	if p.x >= -7.5 and p.z <= -2.5 and p.z >= -11.5:
		return "Sala de reunião"
	if p.z < -15.0:
		return "Showroom"
	return "Recepção"

func employee_info(h: Human) -> Dictionary:
	return {
		"name": String(h.spec.get("display", h.name)),
		"role": String(h.spec.get("role", "Funcionário")),
		"activity": String(ACTIVITY.get(h.current, "—")),
		"place": sector_at(h.global_position),
	}

func _pick(pos: Vector2) -> void:
	var best_kind := ""
	var best: Variant = null
	var best_d := 1e9
	for h in humans:
		var head := cam.unproject_position(h.global_position + Vector3(0, 1.6, 0))
		var foot := cam.unproject_position(h.global_position)
		if cam.is_position_behind(h.global_position + Vector3(0, 1.0, 0)):
			continue
		var rad := maxf(34.0, absf(foot.y - head.y) * 0.5)
		var mid := (head + foot) * 0.5
		var d := mid.distance_to(pos)
		if d < rad and d - 20.0 < best_d:
			best_d = d - 20.0
			best_kind = "employee"
			best = h
	if best == null:
		for sd in building.bench_seats:
			var wp: Vector3 = sd.pos + Vector3(0, 0.85, 0)
			if cam.is_position_behind(wp):
				continue
			var sp := cam.unproject_position(wp)
			var d2 := sp.distance_to(pos)
			var r2 := clampf(2400.0 / maxf(1.0, cam.global_position.distance_to(wp)), 26.0, 70.0)
			if d2 < r2 and d2 < best_d:
				best_d = d2
				best_kind = "station"
				best = sd
	if best_kind == "employee":
		var hh: Human = best
		_set_ring(hh, hh.global_position)
		hud.select_employee(employee_info(hh))
		return
	if best_kind == "station":
		var seat: Dictionary = best
		var occ := "Livre"
		for h2 in humans:
			if h2.current.begins_with("sit") and h2.global_position.distance_to(seat.pos) < 0.9 and bool(h2.spec.get("employee", true)):
				occ = String(h2.spec.get("display", h2.name))
		var idx := building.bench_seats.find(seat)
		_set_ring(null, seat.pos)
		hud.select_station({"title": "Estação %02d" % (idx + 1), "sector": sector_at(seat.pos), "occupant": occ})
		return
	var o := cam.project_ray_origin(pos)
	var dn := cam.project_ray_normal(pos)
	if BUILDING_BOX.intersects_ray(o, dn) != null:
		_clear_ring()
		hud.select_building()
		return
	_clear_ring()
	hud.clear_selection()

func _set_ring(follow: Variant, at: Vector3) -> void:
	if _ring == null or not is_instance_valid(_ring):
		_ring = MeshInstance3D.new()
		_ring.name = "AnelSelecao"
		var tm := TorusMesh.new()
		tm.inner_radius = 0.42
		tm.outer_radius = 0.50
		tm.rings = 24
		tm.ring_segments = 6
		_ring.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.3, 0.95, 0.9)
		_ring.material_override = m
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ring.scale = Vector3(1, 0.25, 1)
		_world.add_child(_ring)
	_sel_target = follow
	_ring.visible = true
	_ring.global_position = at + Vector3(0, 0.05, 0)

func _follow_ring() -> void:
	if _ring != null and is_instance_valid(_ring) and _ring.visible and _sel_target is Human:
		_ring.global_position = (_sel_target as Human).global_position + Vector3(0, 0.05, 0)

func _clear_ring() -> void:
	_sel_target = null
	if _ring != null and is_instance_valid(_ring):
		_ring.visible = false


# ------------------------------------------------------------------ gravação automática da campanha

## Grava a campanha fundada (a cada 7 dias, ao pausar o app e ao fechar). Falha de gravação não derruba o jogo.
func _autosave() -> void:
	if session == null or not session.state.founded or menu_mode:
		return
	_last_save_day = session.state.day_index
	var r := SessionStore.save(session, WorldDataLoader.load_catalog())
	if not bool(r.ok):
		push_warning("Gravação automática falhou: " + String(r.error))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_autosave()
