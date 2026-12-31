class_name ItemThumbs
extends Node
## Miniaturas 3D dos itens do catálogo, desenhadas uma vez cada (fila única, uma SubViewport reutilizada) e guardadas
## como imagem. Sem renderizador (testes sem tela) não faz nada: a interface mostra o ícone da categoria.

signal thumb_ready(key: String)

const SIZE := Vector2i(256, 192)

var _cache: Dictionary = {}      # chave -> ImageTexture
var _queue: Array = []           # [{key, item, color}]
var _running := false
var _vp: SubViewport
var _cam: Camera3D
var _holder: Node3D

static func key_of(item_id: String, color: String) -> String:
	return item_id + "|" + color

func can_render() -> bool:
	return DisplayServer.get_name() != "headless" and is_inside_tree()

func texture_for(item_id: String, color: String) -> Texture2D:
	return _cache.get(key_of(item_id, color))

func request(item: Dictionary, color: String) -> void:
	var key := key_of(String(item.id), color)
	if _cache.has(key) or not can_render():
		return
	for q in _queue:
		if q.key == key:
			return
	_queue.append({"key": key, "item": item, "color": color})
	if not _running:
		_run()

func _ensure_viewport() -> void:
	if _vp != null:
		return
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.82, 0.88)
	env.ambient_light_energy = 0.75
	_cam = Camera3D.new()
	_cam.fov = 28.0
	_cam.environment = env
	_vp.add_child(_cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.15
	_vp.add_child(sun)
	_holder = Node3D.new()
	_vp.add_child(_holder)

func _run() -> void:
	_running = true
	_ensure_viewport()
	while not _queue.is_empty():
		var q: Dictionary = _queue.pop_front()
		var mesh := ItemMeshes.mesh_for(q.item, q.color)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		_holder.add_child(mi)
		var aabb := mesh.get_aabb()
		var c := aabb.get_center()
		var radius := maxf(0.3, aabb.size.length() * 0.5)
		var dist := radius / sin(deg_to_rad(_cam.fov * 0.5)) * 0.82
		var dir := Vector3(0.62, 0.52, 1.0).normalized()
		_cam.look_at_from_position(c + dir * dist, c, Vector3.UP)
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var img := _vp.get_texture().get_image()
		mi.queue_free()
		if img != null and not img.is_empty():
			_cache[q.key] = ImageTexture.create_from_image(img)
			thumb_ready.emit(q.key)
	_running = false
