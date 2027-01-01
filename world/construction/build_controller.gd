class_name BuildController
extends Node3D
## Modo construção: fantasma do item (verde = cabe, amarelo = cabe com aviso, vermelho = não cabe), grade que aparece
## perto do fantasma, zonas bloqueadas e corredores, arrastar com o dedo, girar (15°, 45° ou 90°), colocar, mover, vender
## e desfazer/refazer. As regras vivem em `BuildRules`;
## aqui só entram a câmera, o toque e o desenho. Sem barras: tudo se faz tocando e arrastando.

signal state_changed
signal message(text: String, good: bool)
signal committed()   # algo foi colocado, alterado ou vendido (o jogo grava a campanha)

const TAP_MS := 450
const TAP_SLOP := 14.0
const GRID_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec2 focus = vec2(0.0);
uniform float radius = 7.0;
uniform float cell = 0.4;
uniform vec4 line_col : source_color = vec4(0.55, 0.88, 1.0, 0.6);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wpos.xz / cell;
	vec2 w = max(fwidth(g), vec2(0.0001));
	vec2 f = abs(fract(g - 0.5) - 0.5) / w;
	float line = 1.0 - min(min(f.x, f.y), 1.0);
	float fade = 1.0 - smoothstep(radius * 0.4, radius, distance(wpos.xz, focus));
	ALBEDO = line_col.rgb;
	ALPHA = line * fade * line_col.a;
}
"""

var session: GameSession
var cam: OrbitCamera
var layer: BuildLayer

var active := false
var floor_id := "ground"
var mode := "idle"          # idle | place | edit
var item_id := ""
var rot := 0
var tilt := 0               # ajuste fino do giro, em graus (−45..45, de 15 em 15), por cima de rot·90°
var rot_step := 90          # quanto cada toque em Girar gira: 15, 45 ou 90 graus
var color := ""
var cx := 0
var cz := 0
var edit_uid := 0
var valid := false
var warn := false           # válido, mas com aviso (amarelo)
var warning := ""
var reason := ""
var last_message := ""

var _ghost: Node3D
var _ghost_mesh: MeshInstance3D
var _pad: MeshInstance3D
var _arrow: MeshInstance3D
var _pad_mat: StandardMaterial3D
var _ghost_mat: StandardMaterial3D
var _grid: MeshInstance3D
var _grid_mat: ShaderMaterial
var _zones: MeshInstance3D
var _dirty := true
var _grab_idx := -99
var _grab_off := Vector2.ZERO
var _tap_idx := -99
var _tap_pos := Vector2.ZERO
var _tap_t := 0
var _tap_moved := false

func setup(p_session: GameSession, p_cam: OrbitCamera, p_layer: BuildLayer) -> void:
	session = p_session
	cam = p_cam
	layer = p_layer
	name = "ConstrucaoControle"
	_make_visuals()
	session.state.changed.connect(func() -> void: _dirty = true)
	_set_visible(false)

# ------------------------------------------------------------------ visuais

func _make_visuals() -> void:
	_pad_mat = StandardMaterial3D.new()
	_pad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pad_mat.render_priority = 2
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.emission_enabled = true
	_ghost_mat.emission_energy_multiplier = 0.55
	_ghost = Node3D.new()
	_ghost.name = "Fantasma"
	add_child(_ghost)
	_ghost_mesh = MeshInstance3D.new()
	_ghost_mesh.material_override = _ghost_mat
	_ghost_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.add_child(_ghost_mesh)
	_pad = MeshInstance3D.new()
	_pad.material_override = _pad_mat
	_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.add_child(_pad)
	_arrow = MeshInstance3D.new()
	_arrow.material_override = _pad_mat
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.add_child(_arrow)
	var sh := Shader.new()
	sh.code = GRID_SHADER
	_grid_mat = ShaderMaterial.new()
	_grid_mat.shader = sh
	_grid_mat.render_priority = 1
	_grid = MeshInstance3D.new()
	_grid.name = "Grade"
	_grid.material_override = _grid_mat
	_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grid)
	_zones = MeshInstance3D.new()
	_zones.name = "ZonasBloqueadas"
	_zones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var zm := StandardMaterial3D.new()
	zm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zm.vertex_color_use_as_albedo = true
	zm.render_priority = 0
	_zones.material_override = zm
	add_child(_zones)

func _floor_y() -> float:
	return float(OfficePlan.FLOOR_Y.get(floor_id, 0.02))

func _rebuild_floor_visuals() -> void:
	var b := session.build_plan.bounds(floor_id)
	var y := _floor_y()
	var pm := PlaneMesh.new()
	pm.size = b.size
	_grid.mesh = pm
	_grid.position = Vector3(b.position.x + b.size.x * 0.5, y + 0.012, b.position.y + b.size.y * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for kind in ["hard", "soft", "walk"]:
		var col := Color(0.95, 0.25, 0.25, 0.26)
		var rects: Array = session.build_plan.hard(floor_id)
		if kind == "soft":
			col = Color(0.95, 0.45, 0.2, 0.11)
			rects = session.build_plan.soft(floor_id)
		elif kind == "walk":
			col = Color(0.3, 0.9, 0.6, 0.10)     # corredor: pode receber móvel, mas estreitar a passagem gera aviso
			rects = session.build_plan.walk(floor_id)
		for r in rects:
			var x0: float = r.position.x
			var z0: float = r.position.y
			var x1: float = x0 + r.size.x
			var z1: float = z0 + r.size.y
			var yy := y + (0.01 if kind == "hard" else 0.008)
			for v in [Vector3(x0, yy, z0), Vector3(x1, yy, z0), Vector3(x1, yy, z1), Vector3(x0, yy, z0), Vector3(x1, yy, z1), Vector3(x0, yy, z1)]:
				st.set_color(col)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	_zones.mesh = st.commit()

func _set_visible(on: bool) -> void:
	_grid.visible = on
	_zones.visible = on
	_ghost.visible = on and mode != "idle"

func _build_arrow(d: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := d * 0.5 - 0.03
	for v in [Vector3(0, 0, tip), Vector3(-0.14, 0, tip - 0.26), Vector3(0.14, 0, tip - 0.26)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	return st.commit()

# ------------------------------------------------------------------ estado

func item() -> Dictionary:
	return session.build_catalog.item(item_id) if item_id != "" else {}

func enter(floor: String = "ground") -> void:
	if not session.build_ready():
		return
	active = true
	mode = "idle"
	item_id = ""
	edit_uid = 0
	floor_id = floor if session.build_plan.has_floor(floor) else "ground"
	_rebuild_floor_visuals()
	_set_visible(true)
	_dirty = true
	state_changed.emit()

func leave() -> void:
	active = false
	mode = "idle"
	item_id = ""
	edit_uid = 0
	_grab_idx = -99
	_tap_idx = -99
	_set_visible(false)
	_dirty = true
	state_changed.emit()

func set_floor(f: String) -> void:
	if not active or f == floor_id or not session.build_plan.has_floor(f):
		return
	var it := item()
	cancel()
	floor_id = f
	_rebuild_floor_visuals()
	state_changed.emit()
	if not it.is_empty() and (it.floors as Array).has(f):
		pick_item(String(it.id))

## Começa a colocar um item novo, perto do centro da tela.
func pick_item(id: String) -> void:
	if not active:
		return
	var it := session.build_catalog.item(id)
	if it.is_empty():
		return
	if not (it.floors as Array).has(floor_id):
		_say("Este item não pode ser colocado neste andar.", false)
		return
	_release_edit()
	mode = "place"
	item_id = id
	rot = 0
	tilt = 0
	color = session.build_catalog.default_color(id)
	var c := _screen_center_on_floor()
	_move_center(c, true)
	_after_change()

## Gira o item `rot_step` graus (15, 45 ou 90), mantendo o centro. O ajuste fino fica entre −45° e 45°; o resto vira
## passos de 90° (`rot`), que trocam largura e profundidade da pegada.
func rotate_item() -> void:
	if mode == "idle":
		return
	var it := item()
	var nr := rot
	var nt := tilt
	if rot_step >= 90:
		nr = (rot + 1) % 4
	else:
		nt = tilt + rot_step
		while nt > BuildRules.TILT_MAX:
			nt -= 90
			nr = (nr + 1) % 4
	var o := BuildRules.rotated_origin(it, cx, cz, rot, nr)
	rot = nr
	tilt = nt
	cx = o.x
	cz = o.y
	_after_change()

func set_rot_step(step: int) -> void:
	if not [15, 45, 90].has(step) or step == rot_step:
		return
	rot_step = step
	state_changed.emit()

func undo() -> void:
	_history_step(session.cmd_build_undo(), "Desfeito")

func redo() -> void:
	_history_step(session.cmd_build_redo(), "Refeito")

func _history_step(r: Dictionary, verb: String) -> void:
	if mode == "edit":
		cancel()   # o item em edição pode ter mudado ou sumido
	if bool(r.ok):
		_say("%s: %s." % [verb, String(r.label)], true)
		committed.emit()
	else:
		_say(String(r.error), false)
	if mode != "idle":
		_after_change()
	else:
		_dirty = true
		state_changed.emit()

func set_color(c: String) -> void:
	if mode == "idle" or c == color:
		return
	color = c
	_after_change()

func cancel() -> void:
	_release_edit()
	mode = "idle"
	item_id = ""
	_ghost.visible = false
	_dirty = true
	state_changed.emit()

func confirm() -> void:
	if mode == "place":
		var r := session.cmd_build_place(item_id, floor_id, cx, cz, rot, color, tilt)
		if bool(r.ok):
			var it := item()
			_say("%s colocado (−%s).%s" % [String(it.name), _money(int(r.cost)), (" Atenção: " + String(r.warning)) if bool(r.warn) else ""], not bool(r.warn))
			committed.emit()
			var c := BuildRules.center_m(it, cx, cz, rot, session.build_catalog.cell_m)
			_move_center(c, true)   # a próxima peça vai para o lugar livre mais perto
			_after_change()
		else:
			_say(String(r.error), false)
	elif mode == "edit":
		var r2 := session.cmd_build_edit(edit_uid, cx, cz, rot, color, tilt)
		if bool(r2.ok):
			_say("Alteração aplicada.%s" % ((" Atenção: " + String(r2.warning)) if bool(r2.warn) else ""), not bool(r2.warn))
			committed.emit()
			edit_uid = 0
			cancel()
		else:
			_say(String(r2.error), false)

func sell() -> void:
	if mode != "edit":
		return
	var name_ := String(item().get("name", "Item"))
	var r := session.cmd_build_remove(edit_uid)
	if bool(r.ok):
		_say("%s vendido (+%s)." % [name_, _money(int(r.refund))], true)
		committed.emit()
		edit_uid = 0
		cancel()
	else:
		_say(String(r.error), false)

func select_at(point: Vector2) -> bool:
	var uid := BuildRules.uid_at(session.state, session.build_catalog, floor_id, point)
	if uid == 0:
		return false
	var p := BuildRules.placed(session.state, uid)
	mode = "edit"
	edit_uid = uid
	item_id = String(p.id)
	rot = int(p.rot)
	tilt = int(p.get("tilt", 0))
	color = String(p.get("color", ""))
	cx = int(p.cx)
	cz = int(p.cz)
	_after_change()
	return true

func _release_edit() -> void:
	edit_uid = 0

func _say(text: String, good: bool) -> void:
	last_message = text
	message.emit(text, good)

func _money(v: int) -> String:
	return "US$ " + str(v)

# ------------------------------------------------------------------ geometria

func _screen_center_on_floor() -> Vector2:
	var vpo := cam.get_viewport()
	if vpo == null or not cam.is_inside_tree():
		return Vector2(cam.target.x, cam.target.z)
	var hit: Variant = _floor_point(vpo.get_visible_rect().size * 0.5)
	return (hit as Vector2) if hit != null else Vector2(cam.target.x, cam.target.z)

func _floor_point(pos: Vector2) -> Variant:
	var from := cam.project_ray_origin(pos)
	var dir := cam.project_ray_normal(pos)
	var hit: Variant = Plane(Vector3.UP, _floor_y()).intersects_ray(from, dir)
	if hit == null:
		return null
	return Vector2((hit as Vector3).x, (hit as Vector3).z)

## Põe a pegada centrada em `c` (metros). `snap_free`: se não couber, procura o lugar livre mais perto.
func _move_center(c: Vector2, snap_free: bool) -> void:
	var it := item()
	var cell := session.build_catalog.cell_m
	var o := BuildRules.origin_for_center(it, c, rot, cell)
	cx = o.x
	cz = o.y
	if snap_free and not _fits(cx, cz):
		var best := _find_free_near(c)
		if best != Vector2i(2147483647, 0):
			cx = best.x
			cz = best.y

func _fits(x: int, z: int) -> bool:
	return bool(BuildRules.check(session.state, session.build_catalog, session.build_plan, item_id, floor_id, x, z, rot, edit_uid, tilt).ok)

func _find_free_near(c: Vector2) -> Vector2i:
	var it := item()
	var cell := session.build_catalog.cell_m
	var base := BuildRules.origin_for_center(it, c, rot, cell)
	var best := Vector2i(2147483647, 0)
	var best_d := 1e18
	for r in range(1, 26):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var d := float(dx * dx + dz * dz)
				if d >= best_d:
					continue
				if _fits(base.x + dx, base.y + dz):
					best = Vector2i(base.x + dx, base.y + dz)
					best_d = d
		if best_d < 1e17:
			return best
	return best

func _after_change() -> void:
	var chk := BuildRules.check(session.state, session.build_catalog, session.build_plan, item_id, floor_id, cx, cz, rot, edit_uid, tilt)
	valid = bool(chk.ok)
	reason = String(chk.reason)
	warn = bool(chk.warn)
	warning = String(chk.warning)
	if mode != "idle":
		_update_ghost()
	_dirty = true
	state_changed.emit()

func _update_ghost() -> void:
	var it := item()
	var cell := session.build_catalog.cell_m
	var c := BuildRules.center_m(it, cx, cz, rot, cell)
	_ghost.visible = active
	_ghost.transform = Transform3D(Basis(Vector3.UP, ItemMeshes.yaw_of(rot, tilt)), Vector3(c.x, _floor_y(), c.y))
	_ghost_mesh.mesh = ItemMeshes.mesh_for(it, color)
	var sz: Array = it.size
	var w := float(sz[0]) * cell
	var d := float(sz[1]) * cell
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	_pad.mesh = pm
	_pad.position = Vector3(0, 0.014, 0)
	_arrow.mesh = _build_arrow(d)
	_arrow.position = Vector3(0, 0.018, 0)
	var tint := tint_color()
	_pad_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.38)
	_ghost_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.62)
	_ghost_mat.emission = tint

## Cor do fantasma: verde (pode colocar), amarelo (pode, com aviso) ou vermelho (não pode).
func tint_color() -> Color:
	if not valid:
		return Color(1.0, 0.28, 0.28)
	return Color(1.0, 0.82, 0.2) if warn else Color(0.3, 0.95, 0.5)

func ghost_center() -> Vector2:
	return BuildRules.center_m(item(), cx, cz, rot, session.build_catalog.cell_m)

# ------------------------------------------------------------------ toque

func _process(_dt: float) -> void:
	if _dirty and layer != null and session != null:
		_dirty = false
		layer.sync(session.state.build_items, edit_uid if mode == "edit" else 0)
	if active and mode != "idle":
		_grid_mat.set_shader_parameter("focus", ghost_center())

func _hits_ghost(pos: Vector2) -> bool:
	var c := ghost_center()
	var hit: Variant = _floor_point(pos)
	if hit != null:
		var r := BuildRules.footprint(item(), cx, cz, rot, tilt, session.build_catalog.cell_m).aabb.grow(0.45)
		if r.has_point(hit):
			return true
	var sp := cam.unproject_position(Vector3(c.x, _floor_y() + 0.5, c.y))
	return not cam.is_position_behind(Vector3(c.x, _floor_y() + 0.5, c.y)) and sp.distance_to(pos) < 64.0

func _begin(pos: Vector2, idx: int) -> void:
	if mode != "idle" and _hits_ghost(pos):
		var hit: Variant = _floor_point(pos)
		_grab_idx = idx
		_grab_off = Vector2.ZERO if hit == null else (ghost_center() - (hit as Vector2))
		_grab_off = _grab_off.limit_length(1.6)
		get_viewport().set_input_as_handled()
	elif _tap_idx == -99:
		_tap_idx = idx
		_tap_pos = pos
		_tap_t = Time.get_ticks_msec()
		_tap_moved = false
	else:
		_tap_moved = true   # segundo dedo: é gesto de câmera, não toque

func _drag(pos: Vector2, idx: int) -> void:
	if idx == _grab_idx:
		var hit: Variant = _floor_point(pos)
		if hit != null:
			_move_center((hit as Vector2) + _grab_off, false)
			_after_change()
		get_viewport().set_input_as_handled()
	elif idx == _tap_idx and pos.distance_to(_tap_pos) > TAP_SLOP:
		_tap_moved = true

func _end(pos: Vector2, idx: int) -> void:
	if idx == _grab_idx:
		_grab_idx = -99
		get_viewport().set_input_as_handled()
	elif idx == _tap_idx:
		_tap_idx = -99
		if not _tap_moved and Time.get_ticks_msec() - _tap_t < TAP_MS:
			_tap(pos)

func _tap(pos: Vector2) -> void:
	var hit: Variant = _floor_point(pos)
	if hit == null:
		return
	if mode == "idle":
		if not select_at(hit as Vector2):
			_say("Escolha um item no catálogo ou toque num item já colocado.", true)
	else:
		_move_center(hit as Vector2, false)
		_after_change()

func _unhandled_input(e: InputEvent) -> void:
	if not active or cam == null:
		return
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			if not cam.is_blocked(st.position):
				_begin(st.position, st.index)
		else:
			_end(st.position, st.index)
	elif e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		_drag(sd.position, sd.index)
	elif e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if not cam.is_blocked(mb.position):
				_begin(mb.position, -1)
		else:
			_end(mb.position, -1)
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if mm.device != InputEvent.DEVICE_ID_EMULATION and (_grab_idx == -1 or _tap_idx == -1):
			_drag(mm.position, -1)
