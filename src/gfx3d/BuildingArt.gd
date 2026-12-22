class_name BuildingArt
extends Control
## Prédio da tela inicial desenhado a partir de ARTE pronta (um PNG por fase do escritório).
## Se não houver arte para a fase, fica invisível e a tela usa o prédio 3D procedural (OfficeScene).
## Por cima da arte ficam as partes vivas: selos de status por setor e toque por polígono.
## Configuração em res://data/building_art.json; imagens em res://assets/building/hq_s<fase>.png.

signal sector_selected(sector_id: String)

const DIR := "res://assets/building/"
const CFG := "res://data/building_art.json"

var active: bool = false
var gfx: String = "bal"          # perfil gráfico (preenchido pela tela que usa a arte)
var zoom: float = 1.0
var view_bias: float = 0.0
var _tex: Texture2D
var _entry: Dictionary = {}
var _stage: int = -1
var _pan := Vector2.ZERO
var _sig: String = ""
var _sectors: Dictionary = {}
var _badges: Dictionary = {}
var _down := false
var _moved := false
var _from := Vector2.ZERO
var _flash: String = ""
var _flash_t: float = 0.0

# ---- ciclo ------------------------------------------------------------------

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(_update)
	visible = false

func sync(c: Company) -> void:
	var st := Sectors.stage_of(c)
	if st != _stage:
		_stage = st
		_entry = ArtLogic.pick_stage(ArtLogic.load_stages(CFG), st, func(img: String) -> bool: return img != "" and ResourceLoader.exists(DIR + img))
		_tex = load(DIR + str(_entry.image)) as Texture2D if not _entry.is_empty() else null
		_sig = ""
	active = _tex != null
	visible = active
	if not active:
		return
	var stt := Sectors.state(c, gfx)
	var sg := Sectors.signature(stt)
	if sg != _sig:
		_sig = sg
		_sectors = stt
		_rebuild_badges()
	_update()

func set_zoom(z: float) -> void:
	zoom = clampf(z, 0.8, 3.5)
	_clamp_pan()
	_update()

func reset_view() -> void:
	zoom = 1.0
	_pan = Vector2.ZERO
	_update()

func _img_rect() -> Rect2:
	if _tex == null:
		return Rect2()
	var ts := _tex.get_size()
	var base := minf(size.x / ts.x, size.y / (ts.y * (1.0 + view_bias * 0.6)))
	var sz := ts * base * zoom
	var c := size * 0.5 + Vector2(0.0, -view_bias * size.y) + _pan
	return Rect2(c - sz * 0.5, sz)

func _clamp_pan() -> void:
	var lim := size * 0.5 * zoom
	_pan = Vector2(clampf(_pan.x, -lim.x, lim.x), clampf(_pan.y, -lim.y, lim.y))

func _update() -> void:
	queue_redraw()
	_layout_badges()

func _draw() -> void:
	if _tex == null:
		return
	var r := _img_rect()
	draw_texture_rect(_tex, r, false)
	if _flash != "" and _flash_t > 0.0:
		var poly := PackedVector2Array()
		for pt in _entry.get("sectors", {}).get(_flash, {}).get("poly", []):
			poly.append(r.position + Vector2(float(pt[0]), float(pt[1])) * r.size)
		if poly.size() >= 3:
			draw_colored_polygon(poly, Color(0.5, 0.85, 1.0, 0.16 * _flash_t))
			poly.append(poly[0])
			draw_polyline(poly, Color(0.6, 0.9, 1.0, 0.8 * _flash_t), 3.0)

func _process(dt: float) -> void:
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - dt * 2.5)
		queue_redraw()

# ---- selos ------------------------------------------------------------------

func _rebuild_badges() -> void:
	for b in _badges.values():
		(b as Node).queue_free()
	_badges.clear()
	if _sectors.is_empty():
		return
	var secs: Dictionary = _entry.get("sectors", {})
	for s in _sectors.sectors:
		var id := str(s.id)
		if not bool(s.unlocked) or not secs.has(id) or str(s.badge_text) == "":
			continue
		var pc := PanelContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := Palette.box(Color(0.03, 0.06, 0.12, 0.86), 14, 6)
		sb.border_color = Color(str(s.badge_color)).darkened(0.1)
		sb.set_border_width_all(2)
		pc.add_theme_stylebox_override("panel", sb)
		var h := UI.hbox(8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(h)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = {"working": Color("4cd18a"), "alert": Color("ffc857"), "blocked": Color("ffc857")}.get(str(s.status), Color("8d94a6"))
		h.add_child(dot)
		var l := UI.label(str(s.badge_text), 22, Color(str(s.badge_color)).lightened(0.3))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(l)
		add_child(pc)
		_badges[id] = pc
	_layout_badges()

func _layout_badges() -> void:
	if _tex == null:
		return
	var r := _img_rect()
	var secs: Dictionary = _entry.get("sectors", {})
	for id in _badges:
		var pc: Control = _badges[id]
		var a = secs.get(id, {}).get("badge", [0.5, 0.5])
		pc.reset_size()
		pc.position = r.position + Vector2(float(a[0]), float(a[1])) * r.size - pc.size * 0.5

# ---- toque ------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if not active:
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_down = true
				_moved = false
				_from = mb.position
			else:
				if _down and not _moved:
					_tap(mb.position)
				_down = false
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_zoom(zoom * 1.12)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_zoom(zoom / 1.12)
	elif ev is InputEventMouseMotion and _down:
		var mm := ev as InputEventMouseMotion
		if mm.position.distance_to(_from) > 12.0:
			_moved = true
		if _moved:
			_pan += mm.relative
			_clamp_pan()
			_update()

func _tap(pos: Vector2) -> void:
	var r := _img_rect()
	if not r.has_point(pos):
		return
	var open := {}
	for s in _sectors.get("sectors", []):
		open[str(s.id)] = true   # bloqueados também respondem (avisam o que falta)
	var id := ArtLogic.pick_in(_entry, (pos - r.position) / r.size, open)
	if id != "":
		_flash = id
		_flash_t = 1.0
		sector_selected.emit(id)
