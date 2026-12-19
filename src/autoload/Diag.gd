extends CanvasLayer
## Diagnóstico de desempenho: FPS, tempo de quadro, memória, chamadas de desenho e resolução real do 3D.
## Fica desligado por padrão (Configurações > Diagnóstico). Serve para medir em aparelho de verdade.

var _label: Label
var _acc: float = 0.0
var _frames: int = 0
var _fps: float = 0.0
var _worst_ms: float = 0.0

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.position = Vector2(12, 112)
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", Color("e8f0ff"))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_apply()

func _apply() -> void:
	visible = Saves.diag
	set_process(Saves.diag)

func set_enabled(on: bool) -> void:
	Saves.diag = on
	Saves.save_settings()
	_apply()

func snapshot() -> Dictionary:
	var win := get_tree().root
	var vp3d := Vector2i.ZERO
	for n in win.find_children("*", "SubViewport", true, false):
		var sv := n as SubViewport
		if sv != null and sv.size.x > vp3d.x:
			vp3d = sv.size
	return {
		"fps": _fps,
		"pior_ms": _worst_ms,
		"mem_mb": OS.get_static_memory_usage() / 1048576.0,
		"draw_calls": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		"objetos": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)),
		"janela": win.size,
		"escala": win.get_final_transform().get_scale().x,
		"viewport_3d": vp3d,
		"gfx": Saves.gfx,
		"motor": Engine.get_version_info().string,
	}

func _process(delta: float) -> void:
	_acc += delta
	_frames += 1
	_worst_ms = maxf(_worst_ms, delta * 1000.0)
	if _acc < 0.5:
		return
	_fps = _frames / _acc
	var s := snapshot()
	_label.text = "%d FPS · pior quadro %.0f ms\nMem %.0f MB · draws %d · objs %d\nJanela %dx%d · escala %.2f\n3D %dx%d · gfx %s · Godot %s" % [
		roundi(_fps), _worst_ms, s.mem_mb, s.draw_calls, s.objetos,
		s.janela.x, s.janela.y, s.escala, s.viewport_3d.x, s.viewport_3d.y, s.gfx, s.motor]
	_acc = 0.0
	_frames = 0
	_worst_ms = 0.0
