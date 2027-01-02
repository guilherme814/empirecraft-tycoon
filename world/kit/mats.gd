class_name Mats
extends RefCounted
## Biblioteca de materiais PBR procedurais (obra própria, licença "Original").
## Chaves nomeadas ("marble", "glass"...) ou paramétricas: "c:RRGGBB:rugosidade:metal", "fabric:RRGGBB",
## "leather:RRGGBB", "skin:RRGGBB", "hair:RRGGBB", "cloth:RRGGBB", "screen:N".
## As texturas são geradas em tempo de execução (ruído sem emendas + mapa de normais a partir de relevo).
## `tex_size` deve ser definido ANTES do primeiro material (o QualityProfile faz isso).

static var tex_size: int = 256
static var _cache: Dictionary = {}
static var _tex: Dictionary = {}
static var _emit_scale: float = 1.0
static var _rooms_off: Dictionary = {}   # id do ambiente -> true quando a luz dele está apagada

## Quanto a rugosidade varia dentro de cada superfície (0 = uniforme). Polidos variam mais (manchas de uso e polimento).
const ROUGH_AMP := {
	"porcelain": 0.30, "marble": 0.35, "granite": 0.30, "grain": 0.25, "slat": 0.25, "leather": 0.25,
	"concrete": 0.20, "paving": 0.20, "grass": 0.10, "foliage": 0.10, "carpet": 0.05, "ceiling": 0.05, "weave": 0.05,
}

static func clear() -> void:
	_cache.clear()
	_tex.clear()
	_rooms_off.clear()

static func m(key: String) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var mat := _make(key)
	mat.resource_name = key
	_cache[key] = mat
	return mat

static func _hex(s: String) -> Color:
	return Color.html("#" + s)

static func _std(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = rough
	mat.metallic = metal
	return mat

static func _textured(kind: String, tile: float, tint: Color, rough: float, metal: float = 0.0, normal_strength: float = 0.6) -> StandardMaterial3D:
	var t := _texset(kind)
	var mat := _std(tint, rough, metal)
	mat.albedo_texture = t.a
	if t.r != null:
		# rugosidade final = base × mapa (mapa entre 1-amp e 1): a média continua na rugosidade pedida
		mat.roughness_texture = t.r
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness = minf(rough / (1.0 - float(t.ra) * 0.5), 1.0)
	if t.n != null:
		mat.normal_enabled = true
		mat.normal_texture = t.n
		mat.normal_scale = normal_strength
	mat.uv1_scale = Vector3(1.0 / tile, 1.0 / tile, 1.0)
	return mat

static func _make(key: String) -> StandardMaterial3D:
	var p := key.split(":")
	var base := p[0]
	match base:
		"c":
			return _std(_hex(p[1]), float(p[2]) if p.size() > 2 else 0.6, float(p[3]) if p.size() > 3 else 0.0)
		"fabric":
			return _textured("weave", 0.12, _hex(p[1]), 0.95, 0.0, 0.8)
		"cloth":
			# brilho de borda suave: roupas escuras não somem à noite (preenchimento independente das luzes)
			var cl := _textured("weave", 0.05, _hex(p[1]), 0.85, 0.0, 0.5)
			cl.rim_enabled = true
			cl.rim = 0.30
			cl.rim_tint = 0.4
			return cl
		"leather":
			return _textured("leather", 0.3, _hex(p[1]), 0.45, 0.0, 0.5)
		"skin":
			var s := _std(_hex(p[1]), 0.58)
			s.rim_enabled = true
			s.rim = 0.22
			s.rim_tint = 0.6
			return s
		"hair":
			var h := _std(_hex(p[1]), 0.42, 0.0)
			h.rim_enabled = true
			h.rim = 0.15
			return h
		"screen":
			var sm := _std(Color(0.02, 0.02, 0.03), 0.25)
			sm.emission_enabled = true
			sm.emission_texture = _screen_tex(int(p[1]))
			sm.emission_energy_multiplier = 1.5
			return sm
		"paving":
			return _textured("paving", 1.5, Color.WHITE, 0.6)
		"floor_lobby":
			return _textured("porcelain", 1.2, Color.WHITE, 0.26, 0.0, 0.25)
		"floor_office":
			return _textured("carpet", 0.6, Color(1.0, 0.95, 0.9), 0.96, 0.0, 0.7)
		"wood_slat":
			return _textured("slat", 0.24, Color.WHITE, 0.55, 0.0, 0.7)
		"wood_warm":
			return _textured("grain", 1.0, Color.WHITE, 0.48, 0.0, 0.4)
		"wood_dark":
			return _textured("grain", 1.0, Color(0.42, 0.34, 0.30), 0.5, 0.0, 0.4)
		"marble":
			return _textured("marble", 3.0, Color.WHITE, 0.14, 0.0, 0.15)
		"granite":
			return _textured("granite", 1.0, Color.WHITE, 0.38, 0.0, 0.5)
		"concrete":
			return _textured("concrete", 2.0, Color(0.85, 0.85, 0.86), 0.88, 0.0, 0.6)
		"ceiling":
			return _textured("ceiling", 1.2, Color(0.95, 0.95, 0.96), 0.92, 0.0, 0.2)
		"grass":
			return _textured("grass", 2.0, Color.WHITE, 0.95, 0.0, 0.5)
		"foliage", "foliage_light", "foliage_dark":
			var tint := Color(0.86, 1.0, 0.8)
			if base == "foliage_light":
				tint = Color(1.0, 1.05, 0.7)
			elif base == "foliage_dark":
				tint = Color(0.65, 0.85, 0.6)
			var f := _textured("foliage", 0.6, tint, 0.62, 0.0, 0.3)
			f.cull_mode = BaseMaterial3D.CULL_DISABLED
			return f
		"bark":
			return _std(Color(0.28, 0.2, 0.15), 0.95)
		"soil":
			return _std(Color(0.16, 0.11, 0.08), 1.0)
		"glass":
			var g := _std(Color(0.62, 0.78, 0.86, 0.16), 0.03, 0.0)
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.metallic_specular = 1.0
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			g.disable_receive_shadows = true
			return g
		"glass_dark":
			var gd := _std(Color(0.12, 0.17, 0.2, 0.55), 0.04, 0.0)
			gd.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gd.metallic_specular = 1.0
			return gd
		"water":
			var w := _std(Color(0.08, 0.2, 0.26, 0.82), 0.02, 0.1)
			w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			return w
		"water_jet":
			var wj := _std(Color(0.9, 0.96, 1.0, 0.45), 0.1)
			wj.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			return wj
		"aluminum_dark":
			return _std(Color(0.11, 0.12, 0.14), 0.38, 0.85)
		"aluminum_light":
			return _std(Color(0.78, 0.8, 0.82), 0.35, 0.9)
		"steel":
			return _std(Color(0.62, 0.64, 0.67), 0.3, 0.9)
		"charcoal":
			# grafite fosco: especular baixo para não refletir o céu em ângulo rasante (fica preto, não marrom)
			var ch := _std(Color(0.045, 0.047, 0.055), 0.9)
			ch.metallic_specular = 0.08
			return ch
		"gold":
			return _std(Color(1.0, 0.76, 0.28), 0.22, 1.0)
		"gold_dark":
			return _std(Color(0.62, 0.45, 0.14), 0.3, 1.0)
		"gold_light":
			return _std(Color(1.0, 0.88, 0.55), 0.2, 1.0)
		"navy":
			return _std(Color(0.04, 0.07, 0.14), 0.35, 0.2)
		"plastic_white":
			return _std(Color(0.92, 0.93, 0.94), 0.4)
		"plastic_black":
			return _std(Color(0.04, 0.04, 0.05), 0.35)
		"ceramic_white":
			return _std(Color(0.95, 0.95, 0.93), 0.18)
		"emit_warm":
			return _emit(Color(1.0, 0.8, 0.5), 3.0)
		"emit_cool":
			return _emit(Color(0.72, 0.86, 1.0), 2.5)
		"emit_white":
			return _emit(Color(1.0, 1.0, 1.0), 3.0)
		"emit_blue":
			return _emit(Color(0.25, 0.6, 1.0), 3.5)
		"emit_room":
			# faixa de LED do teto na cor (Kelvin) do ambiente; "emit_room:<id>" liga e apaga junto com a luz dele
			var rc := LightingProfile.kelvin_color(LightingProfile.kelvin_of(String(p[1])))
			var rm := _emit(rc, ROOM_EMIT)
			rm.emission_energy_multiplier = _room_energy(String(p[1]))
			return rm
		_:
			push_warning("Mats: material desconhecido: " + key)
			return _std(Color(1, 0, 1), 0.5)

static func _emit(c: Color, energy: float) -> StandardMaterial3D:
	var e := _std(c * 0.35, 0.5)
	e.emission_enabled = true
	e.emission = c
	e.emission_energy_multiplier = energy
	return e

const ROOM_EMIT := 2.6

static func _room_energy(id: String) -> float:
	return ROOM_EMIT * _emit_scale * (0.03 if _rooms_off.has(id) else 1.0)

## Liga ou apaga o LED do teto de um ambiente (acompanha `Building.set_room_light`).
static func set_room_emit(id: String, on: bool) -> void:
	if on:
		_rooms_off.erase(id)
	else:
		_rooms_off[id] = true
	var key := "emit_room:" + id
	if _cache.has(key):
		(_cache[key] as StandardMaterial3D).emission_energy_multiplier = _room_energy(id)

## Vidro claro e escuro conforme a distância da câmera (parâmetros de `LightingProfile.glass`).
static func set_glass_view(p: Dictionary) -> void:
	var g := m("glass")
	var gc: Color = p.tint
	gc.a = float(p.alpha)
	g.albedo_color = gc
	g.roughness = float(p.rough)
	g.metallic_specular = float(p.specular)
	var d := m("glass_dark")
	var dc := d.albedo_color
	dc.a = float(p.dark_alpha)
	d.albedo_color = dc
	d.roughness = float(p.rough) + 0.01
	d.metallic_specular = float(p.specular)

## Intensidade das superfícies emissivas (usada pelo ciclo dia/noite).
static func set_emissive_scale(s: float) -> void:
	_emit_scale = s
	for k in _cache.keys():
		if String(k).begins_with("emit_room:"):
			(_cache[k] as StandardMaterial3D).emission_energy_multiplier = _room_energy(String(k).substr(10))
	for k in ["emit_warm", "emit_cool", "emit_white", "emit_blue"]:
		var mat := m(k)
		var base := 3.0
		if k == "emit_cool":
			base = 2.5
		elif k == "emit_blue":
			base = 3.5
		mat.emission_energy_multiplier = base * s
	for i in 4:
		m("screen:%d" % i).emission_energy_multiplier = 1.5 * lerpf(0.7, 1.2, clampf(s - 1.0, 0.0, 1.0))

# ---------------------------------------------------------------- texturas

static func _noise_bytes(seed_v: int, freq: float, octaves: int, kind: int) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.noise_type = kind
	n.fractal_octaves = octaves
	var img := n.get_seamless_image(tex_size, tex_size, false, false, 0.1, true)
	img.convert(Image.FORMAT_L8)
	return img.get_data()

static func _texset(kind: String) -> Dictionary:
	if _tex.has(kind):
		return _tex[kind]
	var S := tex_size
	var na := _noise_bytes(11, 0.012, 3, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var nb := _noise_bytes(23, 0.09, 2, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var nc := _noise_bytes(37, 0.02, 4, FastNoiseLite.TYPE_PERLIN)
	var rgb := PackedByteArray()
	rgb.resize(S * S * 3)
	var hgt := PackedByteArray()
	hgt.resize(S * S)
	var amp: float = float(ROUGH_AMP.get(kind, 0.0))
	var rgh := PackedByteArray()
	if amp > 0.0:
		rgh.resize(S * S)
	var need_normal := true
	for y in S:
		for x in S:
			var i := y * S + x
			var a := float(na[i]) / 255.0
			var b := float(nb[i]) / 255.0
			var c := float(nc[i]) / 255.0
			var px := _paint(kind, x, y, S, a, b, c)
			rgb[i * 3] = int(clampf(px.x, 0.0, 1.0) * 255.0)
			rgb[i * 3 + 1] = int(clampf(px.y, 0.0, 1.0) * 255.0)
			rgb[i * 3 + 2] = int(clampf(px.z, 0.0, 1.0) * 255.0)
			hgt[i] = int(clampf(px.w, 0.0, 1.0) * 255.0)
			if amp > 0.0:
				rgh[i] = int(clampf(1.0 - amp * (0.6 * b + 0.4 * a), 0.0, 1.0) * 255.0)
	var ai := Image.create_from_data(S, S, false, Image.FORMAT_RGB8, rgb)
	ai.generate_mipmaps()
	var res := {"a": ImageTexture.create_from_image(ai), "n": null, "r": null, "ra": amp}
	if amp > 0.0:
		var ri := Image.create_from_data(S, S, false, Image.FORMAT_L8, rgh)
		ri.generate_mipmaps()
		res.r = ImageTexture.create_from_image(ri)
	if need_normal:
		var hi := Image.create_from_data(S, S, false, Image.FORMAT_L8, hgt)
		hi.bump_map_to_normal_map(4.0)
		hi.generate_mipmaps()
		res.n = ImageTexture.create_from_image(hi)
	_tex[kind] = res
	return res

static func _paint(kind: String, x: int, y: int, S: int, a: float, b: float, c: float) -> Vector4:
	var edge := mini(mini(x, S - 1 - x), mini(y, S - 1 - y))
	var ridge := 1.0 - absf(2.0 * c - 1.0)
	match kind:
		"paving":
			var v := 0.55 + (b - 0.5) * 0.10 + (a - 0.5) * 0.10
			var h := 0.7 + b * 0.1
			if edge < 2:
				v = 0.36
				h = 0.1
			return Vector4(v * 0.97, v * 0.99, v, h)
		"porcelain":
			var vein := pow(ridge, 22.0) * 0.07
			var v2 := 0.9 + (a - 0.5) * 0.14 - vein
			var h2 := 0.8
			var col := Vector3(0.80, 0.76, 0.70) * v2
			if edge < 1:
				col *= 0.86
				h2 = 0.3
			return Vector4(col.x, col.y, col.z, h2)
		"carpet":
			var v3 := 0.82 + b * 0.3 + (a - 0.5) * 0.1
			if edge < 1:
				v3 *= 0.8
			return Vector4(0.43 * v3, 0.42 * v3, 0.40 * v3, 0.4 + b * 0.5)
		"slat":
			var sw := S / 4
			var sx := x % sw
			var idx := x / sw
			if sx < 3:
				return Vector4(0.05, 0.035, 0.025, 0.0)
			var t := 0.85 + 0.3 * fposmod(sin(float(idx) * 91.7) * 43758.5, 1.0)
			var g := 0.5 + 0.5 * sin(float(sx) * 0.9 + c * 14.0)
			var k := clampf(0.25 + 0.35 * t * 0.6 + 0.25 * g + 0.15 * b, 0.0, 1.0)
			var cc := Vector3(0.36, 0.21, 0.11).lerp(Vector3(0.70, 0.46, 0.24), k)
			return Vector4(cc.x, cc.y, cc.z, 0.5 + g * 0.3)
		"grain":
			var gg := 0.5 + 0.5 * sin(float(y) * 0.55 + a * 20.0 + c * 6.0)
			var k2 := clampf(gg * 0.55 + b * 0.35 + 0.1, 0.0, 1.0)
			var c2 := Vector3(0.52, 0.33, 0.18).lerp(Vector3(0.76, 0.54, 0.33), k2)
			if y % (S / 4) < 1:
				c2 *= 0.55
			return Vector4(c2.x, c2.y, c2.z, 0.4 + gg * 0.4)
		"marble":
			var vein2 := smoothstep(0.84, 1.0, ridge) * 0.26 + smoothstep(0.55, 0.95, 1.0 - absf(2.0 * a - 1.0)) * 0.05
			var v4 := 0.9 + (b - 0.5) * 0.05
			return Vector4(v4 * 0.97 - vein2 * 0.45, v4 * 0.95 - vein2 * 0.45, v4 * 0.91 - vein2 * 0.40, 0.7 + vein2 * 0.2)
		"granite":
			var v5 := 0.17 + b * 0.20 + a * 0.06
			if b > 0.78:
				v5 += 0.16
			return Vector4(v5, v5 * 1.01, v5 * 1.02, 0.5 + b * 0.5)
		"weave":
			var w := 0.5 + 0.25 * sin(float(x) * 2.2) + 0.25 * sin(float(y) * 2.2)
			var v6 := 0.78 + 0.2 * w + (b - 0.5) * 0.08
			return Vector4(v6, v6, v6, w)
		"leather":
			var v7 := 0.9 + (b - 0.5) * 0.12
			return Vector4(v7, v7, v7, b)
		"grass":
			var v8 := 0.8 + b * 0.35 + (a - 0.5) * 0.2
			return Vector4(0.20 * v8, 0.36 * v8, 0.11 * v8, b)
		"concrete":
			var v9 := 0.70 + (a - 0.5) * 0.14 + (b - 0.5) * 0.10
			if b < 0.12:
				v9 -= 0.12
			return Vector4(v9, v9, v9 * 1.01, 0.5 + b * 0.4)
		"ceiling":
			var v10 := 0.96 + (b - 0.5) * 0.03
			var tl := 1.0
			if x % (S / 2) < 1 or y % (S / 2) < 1:
				tl = 0.86
			return Vector4(v10 * tl, v10 * tl, v10 * tl, tl * 0.6)
		"foliage":
			var v11 := 0.55 + a * 0.5 + (b - 0.5) * 0.2
			return Vector4(0.16 * v11, 0.34 * v11, 0.10 * v11, b)
	return Vector4(0.8, 0.8, 0.8, 0.5)

# ---------------------------------------------------------------- telas

static func _screen_tex(variant: int) -> ImageTexture:
	var key := "screen%d" % variant
	if _tex.has(key):
		return _tex[key].a
	var W := 128
	var H := 72
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + variant
	match variant:
		0:
			img.fill(Color(0.04, 0.06, 0.09))
			var cols := [Color(0.35, 0.65, 1.0), Color(0.5, 0.9, 0.55), Color(1.0, 0.65, 0.3), Color(0.8, 0.5, 1.0)]
			for row in range(4, H - 3, 4):
				var indent := rng.randi_range(0, 3) * 5 + 8
				var len := rng.randi_range(10, 70)
				img.fill_rect(Rect2i(indent, row, len, 2), cols[rng.randi() % 4])
		1:
			img.fill(Color(0.05, 0.08, 0.12))
			for i in 4:
				img.fill_rect(Rect2i(6 + i * 30, 6, 26, 14), Color(0.1, 0.2, 0.32))
				img.fill_rect(Rect2i(8 + i * 30, 8, rng.randi_range(8, 22), 3), Color(0.3, 0.8, 0.9))
			var prev := 50
			for xx in range(8, W - 8):
				var yy := clampi(prev + rng.randi_range(-2, 2), 30, 64)
				prev = yy
				img.fill_rect(Rect2i(xx, yy, 1, 66 - yy), Color(0.12, 0.45, 0.6))
				img.set_pixel(xx, yy, Color(0.5, 0.95, 1.0))
		2:
			img.fill(Color(0.92, 0.93, 0.95))
			img.fill_rect(Rect2i(0, 0, W, 7), Color(0.25, 0.4, 0.75))
			for row in range(12, H - 4, 5):
				img.fill_rect(Rect2i(10, row, rng.randi_range(40, 108), 2), Color(0.55, 0.57, 0.62))
		_:
			img.fill(Color(0.07, 0.09, 0.13))
			for gx in range(0, W, 8):
				img.fill_rect(Rect2i(gx, 0, 1, H), Color(0.12, 0.16, 0.22))
			for gy in range(0, H, 8):
				img.fill_rect(Rect2i(0, gy, W, 1), Color(0.12, 0.16, 0.22))
			img.fill_rect(Rect2i(34, 18, 48, 34), Color(0.2, 0.5, 0.95))
			img.fill_rect(Rect2i(37, 21, 42, 28), Color(0.07, 0.09, 0.13))
			img.fill_rect(Rect2i(60, 30, 30, 22), Color(0.95, 0.55, 0.2))
			img.fill_rect(Rect2i(63, 33, 24, 16), Color(0.07, 0.09, 0.13))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex[key] = {"a": t, "n": null}
	return t
