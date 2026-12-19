class_name StoreScene
extends OfficeScene
## Prévia 3D de uma loja: tamanho, fachada e equipe mudam o cenário. Reaproveita câmera, malhas e
## funcionários do escritório. Só visual: a economia da loja vive em Stores.

const THEMES := {
	"minimal": {"floor_a": Color("8d96aa"), "floor_b": Color("838ca1"), "wall": Color("b1b9c9"), "accent": Color("5aa9ff"), "sign": Color("20263a"), "shelf": Color("c4cad8")},
	"industrial": {"floor_a": Color("4a4d57"), "floor_b": Color("42454f"), "wall": Color("6d717d"), "accent": Color("ff9a2e"), "sign": Color("23262e"), "shelf": Color("2d3039")},
	"luxury": {"floor_a": Color("a89677"), "floor_b": Color("9c8a6b"), "wall": Color("1f2a4a"), "accent": Color("e0b252"), "sign": Color("141b33"), "shelf": Color("7a5a3a")},
	"tech": {"floor_a": Color("262b36"), "floor_b": Color("2c323f"), "wall": Color("3a4150"), "accent": Color("4cd18a"), "sign": Color("171b24"), "shelf": Color("e6eaf2")},
}
const DIMS := {"kiosk": Vector2(5.0, 4.6), "store": Vector2(8.0, 6.6), "flagship": Vector2(11.0, 8.6)}

const SHELF_W := 1.9

var activity: float = 6.0        # visitantes por minuto (só visual; a economia vive em Stores)
var _key: String = ""
var _items: Array = []           # um item por espaço de prateleira ({} = vazio)
var _slot_pos: Array = []        # posição (x, tábua, z) de cada espaço
var _blockers: Array = []        # Vector3(x, z, meia-largura): mesas e balcão que os clientes contornam
var _cust: Array = []
var _sellers: Array = []        # {w, home, i, state, t, target}
var _table_fronts: Array = []   # onde o cliente fica para testar um aparelho
var _join_seq: int = 0
var _cust_seq: int = 0
var _spawn_t: float = 1.0
var _max_cust: int = 3
var _cx: float = 0.0
var _cz: float = 0.0
var _acc: Color = Color.WHITE

func _tick_only(dt: float) -> void:
	_now += dt
	for id in workers.keys():
		var w: OfficeWorker = workers[id]
		w.tick(dt, _now)
		if w.flag_gone:
			_remove(id)

func step(dt: float) -> void:
	_tick_only(dt)
	_customers(dt)

## `items`: um dicionário por espaço de prateleira — {} (vazio) ou {cat, name, price, color, trim}.
func show_store(spec: Dictionary, released: int, country_color: Color, items: Array = []) -> void:
	var key := "%s|%d|%s|%s" % [str(spec), released, str(logo), str(items)]
	if key == _key or _static_root == null:
		return
	_key = key
	_items = items
	_slot_pos.clear()
	_blockers.clear()
	_cust.clear()
	_sellers.clear()
	_table_fronts.clear()
	for id in workers.keys():
		(workers[id] as OfficeWorker).queue_free()
	workers.clear()
	for ch in _static_root.get_children():
		_static_root.remove_child(ch)
		ch.queue_free()
	var th: Dictionary = THEMES.get(str(spec.facade), THEMES.minimal)
	# Exposição por tema: paletas claras estouravam em branco puro. Quanto mais clara a paleta, menos luz.
	var lum := (Color(th.floor_a).get_luminance() + Color(th.wall).get_luminance()) * 0.5
	var bright := clampf((lum - 0.18) / 0.4, 0.0, 1.0)
	_env.tonemap_exposure = lerpf(1.05, 0.5, bright)
	_env.ambient_light_energy = lerpf(0.82, 0.5, bright)
	_apply_glow(bright)
	var dim: Vector2 = DIMS.get(str(spec.size), DIMS.kiosk)
	var W := dim.x
	var D := dim.y
	room_w = W
	room_d = D
	var f := MeshBuilder.new()
	var fl := MeshBuilder.new()   # piso polido (material próprio)
	var wl := MeshBuilder.new()   # paredes com textura (quando a loja escolhe um revestimento)
	var wall_id := str(spec.get("wall", ""))
	var e := MeshBuilder.new()
	var g := MeshBuilder.new()
	var acc: Color = th.accent
	# laje, piso xadrez e faixa com a cor do país
	f.box(Vector3(W * 0.5, -0.2, D * 0.5), Vector3(W + 0.44, 0.34, D + 0.44), Color("171c2e"), 0.0, 0.0)
	# piso polido: base escura (junta) e ladrilhos um pouco menores por cima
	fl.box(Vector3(W * 0.5, -0.006, D * 0.5), Vector3(W, 0.008, D), th.floor_a.darkened(0.45), 0.0, 0.0)
	var t := 1.0
	for i in int(ceil(W / t)):
		for j in int(ceil(D / t)):
			var w := minf(t, W - float(i) * t)
			var d := minf(t, D - float(j) * t)
			fl.box(Vector3(float(i) * t + w * 0.5, -0.001, float(j) * t + d * 0.5), Vector3(w - 0.025, 0.008, d - 0.025), th.floor_a if (i + j) % 2 == 0 else th.floor_b, 0.0, 0.0)
	e.box(Vector3(W * 0.5, 0.03, D + 0.1), Vector3(W + 0.44, 0.05, 0.06), country_color, 0.0, 0.0)
	e.box(Vector3(W + 0.1, 0.03, D * 0.5), Vector3(0.06, 0.05, D + 0.44), country_color, 0.0, 0.0)
	# paredes (fundo e lateral) com vitrine de vidro na lateral
	var H := 2.1
	var wb: MeshBuilder = wl if wall_id != "" else f
	var wcol: Color = Color(0.86, 0.86, 0.88) if wall_id != "" else th.wall
	wb.box(Vector3(W * 0.5, H * 0.5, -0.11), Vector3(W + 0.22, H, 0.22), wcol, 0.0, 0.05)
	wb.box(Vector3(-0.11, H * 0.5, D * 0.5), Vector3(0.22, H, D + 0.22), wcol, 0.0, 0.05)
	f.box(Vector3(-0.11, 0.3, D * 0.5), Vector3(0.24, 0.6, D), th.wall.darkened(0.15), 0.0, 0.0)
	g.box(Vector3(-0.02, 1.25, D * 0.5), Vector3(0.05, 1.3, D - 0.8), Color(0.62, 0.8, 1.0, 0.22), 0.0, 0.0)
	# faixas de LED no alto das paredes (acendem com o brilho nos perfis Equilibrado e Alto)
	e.box(Vector3(W * 0.5, H - 0.05, 0.03), Vector3(W - 0.2, 0.035, 0.04), acc.lightened(0.25), 0.0, 0.0)
	e.box(Vector3(0.03, H - 0.05, D * 0.5), Vector3(0.04, 0.035, D - 0.2), acc.lightened(0.25), 0.0, 0.0)
	# letreiro com o logotipo da empresa
	var sw := minf(W - 0.8, 4.2)
	var c1 := Color(str(logo.c1))
	f.box(Vector3(W * 0.5, 1.75, 0.04), Vector3(sw, 0.5, 0.08), Color(str(logo.c2)), 0.0, 0.0)
	e.box(Vector3(W * 0.5, 1.48, 0.085), Vector3(sw, 0.035, 0.01), c1, 0.0, 0.0)
	e.poly(Identity.points(str(logo.symbol)), Vector3(W * 0.5 - sw * 0.5 + 0.33, 1.76, 0.09), 0.17, c1)
	var L := Label3D.new()
	L.text = Identity.format_name(str(spec.name) if str(spec.name) != "" else "LOJA", str(logo.style))
	L.font_size = 96
	L.pixel_size = clampf((sw - 0.9) / (0.62 * 96.0 * float(maxi(L.text.length(), 4))), 0.002, 0.0075)
	L.modulate = c1
	L.shaded = false
	L.position = Vector3(W * 0.5 + 0.25, 1.78, 0.095)
	_static_root.add_child(L)
	# prateleiras: cada módulo tem 3 tábuas. As duas de cima têm 2 espaços cada (os produtos que você fabricou);
	# a de baixo guarda caixas de estoque.
	_acc = acc
	var shelves := int(Stores.SHELVES.get(str(spec.size), 1))
	for k in shelves:
		var x := W * (float(k) + 0.5) / float(shelves)
		# fundo do armário contrasta com os aparelhos: escurece prateleiras claras e clareia as escuras
		var back: Color = th.shelf.darkened(0.5) if th.shelf.get_luminance() > 0.45 else th.shelf.lightened(0.14)
		f.box(Vector3(x, 0.82, 0.3), Vector3(2.0, 1.64, 0.4), back, 0.0, 0.1)
		e.box(Vector3(x, 1.66, 0.52), Vector3(1.9, 0.025, 0.03), acc.lightened(0.3), 0.0, 0.0)
		_module_trim(f, e, x, th, acc, k)
		for r in 3:
			var by := 0.3 + float(r) * 0.42
			f.box(Vector3(x, by, 0.5), Vector3(SHELF_W, 0.03, 0.34), th.shelf, 0.0, 0.0)
			if r == 0:
				for d in 4:
					var si := k * Stores.SLOTS_PER_SHELF + d
					var boxc: Color = th.shelf.darkened(0.12 + 0.05 * float(d % 2))
					if si < _items.size() and _items[si] is Dictionary and not (_items[si] as Dictionary).is_empty():
						boxc = (_items[si] as Dictionary).get("color", boxc)
					e.box(Vector3(x - 0.7 + float(d) * 0.46, by + 0.115, 0.515), Vector3(0.28, 0.2, 0.2), boxc.darkened(0.15), 0.0, 0.08)
					e.box(Vector3(x - 0.7 + float(d) * 0.46, by + 0.115, 0.616), Vector3(0.12, 0.04, 0.005), acc, 0.0, 0.0)
				continue
			for h in 2:
				var i := k * Stores.SLOTS_PER_SHELF + (r - 1) * 2 + h
				var sx := x + (float(h) - 0.5) * SHELF_W * 0.5
				_slot_pos.append(Vector3(sx, by, 0.52))
				var it: Dictionary = _items[i] if i < _items.size() and _items[i] is Dictionary else {}
				if it.is_empty():
					f.box(Vector3(sx, by + 0.0165, 0.52), Vector3(0.84, 0.003, 0.28), back.darkened(0.35), 0.0, 0.0)
					continue
				_mini(f, e, str(it.get("cat", "phone")), Vector3(sx, by + 0.015, 0.52), it.get("color", Color("5d6472")), it.get("trim", Color("cfd4de")), acc)
				e.box(Vector3(sx, by - 0.002, 0.672), Vector3(0.7, 0.014, 0.008), acc, 0.0, 0.0)
	# mesas de demonstração
	var tables := {"kiosk": 0, "store": 1, "flagship": 2}[str(spec.size)] as int
	for k in tables:
		var tx := W * (0.3 + 0.4 * float(k)) if tables == 2 else W * 0.35
		var tz := D * 0.5
		_blockers.append(Vector3(tx, tz, 1.1))
		_table_fronts.append(Vector3(tx, 0.0, tz + 0.85))
		f.box(Vector3(tx, 0.42, tz), Vector3(1.6, 0.06, 0.8), Color("e9ecf2"), 0.0, 0.0)
		f.box(Vector3(tx, 0.2, tz), Vector3(1.4, 0.4, 0.6), th.sign.lightened(0.1), 0.0, 0.1)
		for d in 3:
			_table_laptop(f, e, Vector3(tx - 0.5 + float(d) * 0.5, 0.45, tz), Color(str(spec.get("os_c1", "1b2a6b"))), Color(str(spec.get("os_c2", "2fd1b4"))), th)
	# balcão do caixa
	var cx := W - 1.7
	var cz := D * 0.42
	_cx = cx
	_cz = cz
	_blockers.append(Vector3(cx, cz, 1.3))
	f.box(Vector3(cx, 0.3, cz), Vector3(2.0, 0.6, 0.6), th.sign.lightened(0.08), 0.0, 0.1)
	f.box(Vector3(cx, 0.62, cz), Vector3(2.08, 0.05, 0.68), th.shelf, 0.0, 0.0)
	e.box(Vector3(cx, 0.3, cz + 0.305), Vector3(1.4, 0.18, 0.01), acc, 0.0, 0.0)
	f.box(Vector3(cx - 0.5, 0.78, cz), Vector3(0.28, 0.2, 0.04), Color("20242e"))
	f.box(Vector3(cx + 0.2, 0.655, cz + 0.12), Vector3(0.1, 0.03, 0.15), Color("20242e"), 0.0, 0.05, 0.25)
	e.box(Vector3(cx + 0.2, 0.672, cz + 0.115), Vector3(0.07, 0.004, 0.06), acc, 0.0, 0.0, 0.25)
	for b in 3:
		f.box(Vector3(cx + 0.72, 0.665 + float(b) * 0.1, cz - 0.05), Vector3(0.3, 0.1, 0.12), acc.lerp(Color.WHITE, 0.55 if b % 2 == 0 else 0.2), 0.0, 0.05)
	# banco de espera junto à vitrine
	f.box(Vector3(0.32, 0.28, D * 0.62), Vector3(0.4, 0.07, 1.2), th.shelf.darkened(0.2), 0.0, 0.05)
	for lz in [-0.5, 0.5]:
		f.box(Vector3(0.32, 0.12, D * 0.62 + lz), Vector3(0.34, 0.24, 0.06), th.sign, 0.0, 0.0)
	# plantas, capacho, placa na calçada
	for pos in [Vector3(W - 0.5, 0, 0.6), Vector3(0.6, 0, D - 0.6), Vector3(W - 0.5, 0, D - 0.6)]:
		_store_plant(f, pos)
	f.box(Vector3(W * 0.5, 0.02, D - 0.4), Vector3(1.4, 0.02, 0.6), th.sign, 0.0, 0.0)
	f.box(Vector3(W * 0.5, 0.032, D - 0.4), Vector3(1.2, 0.01, 0.4), acc, 0.0, 0.0)
	for pair in [[f, "lit"], [fl, "floor"], [e, "emissive"], [g, "glass"]]:
		var b: MeshBuilder = pair[0]
		if b.is_empty():
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = b.build()
		mi.material_override = MeshBuilder.material(pair[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (pair[1] == "lit" and Saves.gfx != "eco") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_static_root.add_child(mi)
	if not wl.is_empty():
		var wmi := MeshInstance3D.new()
		wmi.mesh = wl.build()
		wmi.material_override = _wall_material(wall_id)
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Saves.gfx != "eco" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_static_root.add_child(wmi)
	_add_ground()
	_add_dust()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(W * 0.5, 1.8, D * 0.5)
	lamp.light_color = Color("ffe2b8")
	lamp.light_energy = 0.8 if Saves.gfx == "eco" else 0.5
	lamp.omni_range = maxf(W, D)
	_static_root.add_child(lamp)
	_add_spots(W, D, tables, cx, cz)
	# equipe atrás do balcão e clientes
	var staff := int(spec.staff)
	# uniforme na cor da empresa (cores do logotipo)
	var uni := "seller_%s_%s" % [str(logo.c1).trim_prefix("#"), str(logo.c2).trim_prefix("#")]
	OfficeWorker.custom_looks[uni] = {"shirt": Color(str(logo.c2)).lightened(0.15), "extra": Color(str(logo.c1)), "pants": Color("1d2130"), "shoe": Color("14161c")}
	for i in staff:
		var w := _person(7000 + i, uni, "Vendedor")
		var home := Vector3(cx - 0.8 + float(i % 3) * 0.8, 0, cz - 0.65 - float(i / 3) * 0.7)
		w.place_standing(home, PI)
		_sellers.append({"w": w, "home": home, "i": i, "state": "idle", "t": randf_range(2.0, 4.0), "target": null})
	var cap_mult := {"eco": 0.5, "bal": 1.0, "high": 1.5}.get(Saves.gfx, 1.0) as float
	_max_cust = maxi(1, roundi(float({"kiosk": 2, "store": 4, "flagship": 6}[str(spec.size)]) * cap_mult))
	_spawn_t = 0.6
	for i in (2 if str(spec.size) == "flagship" else 1):
		_spawn_customer(true)
	_fit()

static var _wall_mats: Dictionary = {}

## Material de parede com a textura repetida por coordenadas do mundo (triplanar): sem precisar de UV nas caixas.
static func _wall_material(id: String) -> StandardMaterial3D:
	if _wall_mats.has(id):
		return _wall_mats[id]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var path := "res://assets/textures/walls/%s.png" % id
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.42, 0.42, 0.42)
	m.roughness = 0.7
	m.metallic_specular = 0.3
	_wall_mats[id] = m
	return m

const CAT_NAME := {"phone": "SMARTPHONES", "laptop": "NOTEBOOKS", "watch": "SMARTWATCH", "console": "CONSOLES"}

## Moldura metálica, placa iluminada com o nome da categoria e armário com portas de um módulo de parede.
func _module_trim(f: MeshBuilder, e: MeshBuilder, x: float, th: Dictionary, acc: Color, k: int) -> void:
	var metal := Color("aab2c2") if th.shelf.get_luminance() < 0.6 else Color("6f7686")
	for sx in [-1.0, 1.0]:
		f.box(Vector3(x + sx * 0.99, 0.82, 0.52), Vector3(0.04, 1.64, 0.05), metal, 0.0, 0.0)
	f.box(Vector3(x, 1.655, 0.52), Vector3(2.02, 0.045, 0.06), metal, 0.0, 0.0)
	# categoria predominante nos 4 espaços do módulo
	var counts := {}
	for d in Stores.SLOTS_PER_SHELF:
		var i := k * Stores.SLOTS_PER_SHELF + d
		if i < _items.size() and _items[i] is Dictionary and not (_items[i] as Dictionary).is_empty():
			var cat := str((_items[i] as Dictionary).get("cat", "phone"))
			counts[cat] = int(counts.get(cat, 0)) + 1
	var best := ""
	var bn := 0
	for cat in counts:
		if int(counts[cat]) > bn:
			bn = int(counts[cat])
			best = str(cat)
	var plate: Color = Color(th.sign).darkened(0.2)
	f.box(Vector3(x, 1.575, 0.515), Vector3(1.9, 0.12, 0.03), plate, 0.0, 0.0)
	var L := Label3D.new()
	L.text = str(CAT_NAME.get(best, "NOVIDADES"))
	L.font_size = 48
	L.pixel_size = 0.0042
	L.modulate = Color(acc).lightened(0.6)
	L.shaded = false
	L.position = Vector3(x, 1.575, 0.535)
	_static_root.add_child(L)
	# armário embaixo: portas com fresta e puxadores acesos
	var door: Color = Color(th.shelf).darkened(0.25)
	f.box(Vector3(x, 0.14, 0.53), Vector3(1.94, 0.26, 0.34), door, 0.0, 0.06)
	f.box(Vector3(x, 0.14, 0.705), Vector3(0.012, 0.24, 0.006), Color("10131c"), 0.0, 0.0)
	for sx in [-1.0, 1.0]:
		e.box(Vector3(x + sx * 0.1, 0.17, 0.71), Vector3(0.012, 0.09, 0.006), acc, 0.0, 0.0)

## Notebook aberto na mesa de testes; a tela mostra o papel de parede do sistema do jogador.
func _table_laptop(f: MeshBuilder, e: MeshBuilder, p: Vector3, c1: Color, c2: Color, th: Dictionary) -> void:
	var body := Color("c9ced9")
	f.box(p + Vector3(0, 0.008, 0.0), Vector3(0.34, 0.016, 0.24), body, 0.0, 0.05)
	f.box(p + Vector3(0, 0.0175, 0.03), Vector3(0.28, 0.002, 0.13), Color("1c2030"), 0.0, 0.0)
	f.box(p + Vector3(0, 0.12, -0.115), Vector3(0.34, 0.22, 0.012), body.darkened(0.1), 0.0, 0.05, -0.22)
	e.box(p + Vector3(0, 0.168, -0.104), Vector3(0.31, 0.105, 0.004), c1, 0.0, 0.0, -0.22)
	e.box(p + Vector3(0, 0.067, -0.1), Vector3(0.31, 0.105, 0.004), c2, 0.0, 0.0, -0.22)
	# cabo de segurança até a borda da mesa
	f.box(p + Vector3(0.12, 0.004, 0.2), Vector3(0.012, 0.004, 0.17), Color("141824"), 0.0, 0.0)

## Poças de luz sobre as mesas e o balcão (só nos perfis Equilibrado e Alto).
func _add_spots(W: float, D: float, tables: int, cx: float, cz: float) -> void:
	if Saves.gfx == "eco":
		return
	var pts: Array = [Vector3(cx, 0, cz)]
	for k in tables:
		pts.append(Vector3(W * (0.3 + 0.4 * float(k)) if tables == 2 else W * 0.35, 0, D * 0.5))
	var limit := 2 if Saves.gfx == "bal" else 4
	for i in mini(pts.size(), limit):
		var sp := SpotLight3D.new()
		sp.position = pts[i] + Vector3(0, 3.2, 0.2)
		sp.rotation_degrees = Vector3(-90, 0, 0)
		sp.light_color = Color("fff0d8")
		sp.light_energy = 1.7
		sp.spot_range = 5.5
		sp.spot_angle = 42.0
		sp.spot_angle_attenuation = 1.4
		_static_root.add_child(sp)

## Brilho seletivo: só o que é luz de verdade (LEDs, letreiros, telas) cria halo. Fachadas claras recebem limiar mais alto.
func _apply_glow(bright: float) -> void:
	var on := Saves.gfx != "eco"
	_env.glow_enabled = on
	if not on:
		return
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_env.glow_intensity = 0.7 if Saves.gfx == "high" else 0.55
	_env.glow_strength = 0.9
	_env.glow_bloom = 0.0
	_env.glow_hdr_threshold = lerpf(0.85, 0.97, bright)

# ───────────── produtos em miniatura ─────────────

## Aparelho em miniatura montado nas malhas da loja, ampliado (K) para ler bem de longe. Cor e acabamento
## vêm do design do jogador.
const K := 1.45

func _mb(f: MeshBuilder, p: Vector3, off: Vector3, size: Vector3, col: Color, ao: float = 0.1, pitch: float = 0.0) -> void:
	f.box(p + off * K, size * K, col, 0.0, ao, pitch)

func _mini(f: MeshBuilder, e: MeshBuilder, cat: String, p: Vector3, body: Color, trim: Color, acc: Color) -> void:
	var dark := Color("141824")
	var scr := Color("3c74c4")
	match cat:
		"laptop":
			_mb(f, p, Vector3(0, 0.01, 0.02), Vector3(0.34, 0.02, 0.24), body)
			_mb(f, p, Vector3(0, 0.0215, 0.045), Vector3(0.28, 0.002, 0.12), dark, 0.0)
			_mb(f, p, Vector3(0, 0.113, -0.112), Vector3(0.34, 0.2, 0.012), body, 0.1, -0.2)
			_mb(e, p, Vector3(0, 0.1145, -0.104), Vector3(0.31, 0.175, 0.004), scr, 0.0, -0.2)
		"watch":
			for d in 2:
				var x := (float(d) - 0.5) * 0.4
				f.prism(p + Vector3(x, 0.035, 0.0) * K, 0.036 * K, 0.07 * K, 10, trim.darkened(0.25))
				_mb(f, p, Vector3(x, 0.105, 0.0), Vector3(0.062, 0.07, 0.028), body)
				_mb(e, p, Vector3(x, 0.105, 0.0145), Vector3(0.05, 0.058, 0.003), scr, 0.0)
		"console":
			_mb(f, p, Vector3(0, 0.045, 0), Vector3(0.34, 0.09, 0.2), body)
			_mb(f, p, Vector3(-0.205, 0.05, 0), Vector3(0.07, 0.1, 0.2), dark)
			_mb(f, p, Vector3(0.205, 0.05, 0), Vector3(0.07, 0.1, 0.2), dark)
			_mb(e, p, Vector3(0, 0.0915, 0.04), Vector3(0.22, 0.002, 0.012), acc, 0.0)
		_:
			for d in 2:
				var x := (float(d) - 0.5) * 0.34
				_mb(f, p, Vector3(x, 0.085, -0.01), Vector3(0.082, 0.17, 0.012), body, 0.1, -0.22)
				_mb(e, p, Vector3(x, 0.0867, -0.0022), Vector3(0.07, 0.15, 0.004), scr, 0.0, -0.22)

# ───────────── clientes ─────────────

func _lane(x: float) -> float:
	var lx := clampf(x, 0.7, room_w - 0.7)
	for b in _blockers:
		var bb: Vector3 = b
		if absf(lx - bb.x) < bb.z:
			lx = bb.x + bb.z if lx >= bb.x else bb.x - bb.z
	return clampf(lx, 0.6, room_w - 0.6)

func _aisle_z() -> float:
	return room_d * 0.78

func _door_in() -> Vector3:
	return Vector3(room_w * 0.5, 0.0, room_d - 0.6)

func _route_in(start: Vector3, browse: Vector3) -> Array:
	var lx := _lane(browse.x)
	var r: Array = [start]
	if start.z > room_d - 0.3:
		r.append(_door_in())
	r.append(Vector3(lx, 0.0, _aisle_z()))
	r.append(Vector3(lx, 0.0, browse.z))
	r.append(browse)
	return r

func _counter_point() -> Vector3:
	return Vector3(_cx - 0.4, 0.0, _cz + 0.8)

func _route_to_counter(pos: Vector3, idx: int = 0) -> Array:
	var lx := _lane(pos.x)
	var r: Array = [pos]
	if absf(lx - pos.x) > 0.05:
		r.append(Vector3(lx, 0.0, pos.z))
	r.append(Vector3(lx, 0.0, _aisle_z()))
	var cp := _counter_point()
	r.append(Vector3(cp.x, 0.0, _aisle_z()))
	r.append(cp + Vector3(0, 0, 0.7 * float(idx)))
	return r

## Rota genérica até um ponto: sobe/desce pelo corredor da frente e entra pela pista livre.
func _route_to(pos: Vector3, target: Vector3) -> Array:
	var lx := _lane(pos.x)
	var r: Array = [pos]
	if absf(lx - pos.x) > 0.05:
		r.append(Vector3(lx, 0.0, pos.z))
	r.append(Vector3(lx, 0.0, _aisle_z()))
	r.append(Vector3(target.x, 0.0, _aisle_z()))
	r.append(target)
	return r

func _route_out(pos: Vector3) -> Array:
	var lx := _lane(pos.x)
	var r: Array = [pos]
	if pos.z < _aisle_z() - 0.2:
		if absf(lx - pos.x) > 0.05:
			r.append(Vector3(lx, 0.0, pos.z))
		r.append(Vector3(lx, 0.0, _aisle_z()))
	r.append(_door_in())
	r.append(Vector3(room_w * 0.5, 0.0, room_d + 1.8))
	return r

## Tipos de cliente: roupa, altura e paciência diferentes.
const CUST_TYPES := [
	{"prof": "cust_youth", "h": 0.97, "buy": 0.7, "browse": 1.0},
	{"prof": "cust_exec", "h": 1.04, "buy": 0.85, "browse": 0.7},
	{"prof": "cust_family", "h": 1.0, "buy": 0.75, "browse": 1.3},
	{"prof": "cust_tourist", "h": 1.0, "buy": 0.6, "browse": 1.5},
	{"prof": "cust_kid", "h": 0.74, "buy": 0.5, "browse": 1.0},
]

func _spawn_customer(inside: bool) -> void:
	if _slot_pos.is_empty():
		return
	_cust_seq += 1
	var ty: Dictionary = CUST_TYPES[_cust_seq % CUST_TYPES.size()]
	var w := _person(8000 + _cust_seq, str(ty.prof), "Cliente")
	w.set_height(float(ty.h))
	var occupied: Array = []
	for i in _slot_pos.size():
		if i < _items.size() and _items[i] is Dictionary and not (_items[i] as Dictionary).is_empty():
			occupied.append(i)
	var slot := randi() % _slot_pos.size()
	var buy := false
	if not occupied.is_empty():
		slot = int(occupied[randi() % occupied.size()])
		buy = randf() < float(ty.buy)
	var sp: Vector3 = _slot_pos[slot]
	var browse := Vector3(sp.x, 0.0, 1.25)
	var start := Vector3(room_w * 0.5 + randf_range(-0.5, 0.5), 0.0, room_d + 1.8)
	if inside:
		start = Vector3(_lane(randf_range(1.0, room_w - 1.0)), 0.0, _aisle_z())
	w.place_standing(start, PI)
	w.go_stand(_route_in(start, browse), 0.0)
	_cust.append({"w": w, "stage": "in", "t": 0.0, "slot": slot, "buy": buy, "pace": float(ty.browse), "assisted": false, "q": 0, "qi": -1})

func _enter(cu: Dictionary, stage: String, t: float = 0.0) -> void:
	cu.stage = stage
	cu.t = t

func _item_of(cu: Dictionary) -> Dictionary:
	var i := int(cu.slot)
	return _items[i] if i < _items.size() and _items[i] is Dictionary else {}

func _customers(dt: float) -> void:
	if _static_root == null or _slot_pos.is_empty():
		return
	_spawn_t -= dt
	if _spawn_t <= 0.0:
		_spawn_t = randf_range(0.6, 1.4) * 60.0 / maxf(activity, 1.0)
		if _cust.size() < _max_cust:
			_spawn_customer(false)
	var keep: Array = []
	for cu in _cust:
		var w: OfficeWorker = cu.w
		if not is_instance_valid(w) or not workers.has(w.emp_id):
			continue
		match str(cu.stage):
			"in":
				if w.mode == "stand":
					_enter(cu, "browse", randf_range(2.5, 4.5) * float(cu.pace))
					w.react("…", Color("ffffff"), 1.4)
			"browse":
				cu.t = float(cu.t) - dt
				if float(cu.t) <= 0.0:
					var cat := str(_item_of(cu).get("cat", ""))
					if not _table_fronts.is_empty() and (cat == "laptop" or cat == "phone") and randf() < 0.65:
						var tf: Vector3 = _table_fronts[randi() % _table_fronts.size()]
						_enter(cu, "to_test")
						w.go_stand(_route_to(w.position, tf), 0.0)
					else:
						_enter(cu, "decide", 1.3)
						_decide_react(cu)
			"to_test":
				if w.mode == "stand":
					_enter(cu, "test", randf_range(2.0, 3.5) * float(cu.pace))
					w.react("…", Color("9ad0ff"), 1.4)
			"test":
				cu.t = float(cu.t) - dt
				if float(cu.t) <= 0.0:
					_enter(cu, "decide", 1.3)
					_decide_react(cu)
			"decide":
				cu.t = float(cu.t) - dt
				if float(cu.t) <= 0.0:
					if bool(cu.buy) and _line_size() < 3:
						_join_seq += 1
						cu.q = _join_seq
						cu.qi = -1
						_enter(cu, "to_line")
					else:
						_leave(cu)
			"to_pay":
				pass
			"pay":
				cu.t = float(cu.t) - dt
				if float(cu.t) <= 0.0:
					_sale_popup(int(cu.slot))
					_give_bag(w)
					_leave(cu)
		keep.append(cu)
	_cust = keep
	_update_line()
	_sellers_tick(dt)

func _decide_react(cu: Dictionary) -> void:
	var w: OfficeWorker = cu.w
	if bool(cu.buy):
		w.react("!", Color("4cd18a"), 1.3)
	elif float(_item_of(cu).get("price", 0.0)) > 3000.0:
		w.react("$", Color("ff7a59"), 1.3)
	else:
		w.react("?", Color("ffc857"), 1.3)

func _line_size() -> int:
	var n := 0
	for cu in _cust:
		if ["to_line", "line", "pay"].has(str(cu.stage)):
			n += 1
	return n

## Fila do caixa: o primeiro paga, os outros esperam um atrás do outro e avançam quando alguém sai.
func _update_line() -> void:
	var line: Array = []
	for cu in _cust:
		if ["to_line", "line", "pay"].has(str(cu.stage)):
			line.append(cu)
	line.sort_custom(func(a, b): return int(a.q) < int(b.q))
	for idx in line.size():
		var cu: Dictionary = line[idx]
		var w: OfficeWorker = cu.w
		if int(cu.qi) != idx:
			cu.qi = idx
			if str(cu.stage) == "line" or str(cu.stage) == "pay":
				cu.stage = "line"
				w.go_stand([w.position, _counter_point() + Vector3(0, 0, 0.7 * float(idx))], 0.0)
			else:
				w.go_stand(_route_to_counter(w.position, idx), 0.0)
		elif w.mode == "stand":
			if str(cu.stage) == "to_line":
				cu.stage = "line"
			if idx == 0 and str(cu.stage) == "line":
				_enter(cu, "pay", 1.8)
				for sl in _sellers:
					if int(sl.i) == 0:
						(sl.w as OfficeWorker).react("$", Color("ffd166"), 1.4)

## Vendedores: o do caixa fica no balcão; os outros vão até o cliente que está olhando ou testando.
func _sellers_tick(dt: float) -> void:
	for sl in _sellers:
		var w: OfficeWorker = sl.w
		if not is_instance_valid(w):
			continue
		var lx := _lane(_cx - 1.6)
		match str(sl.state):
			"idle":
				sl.t = float(sl.t) - dt
				if float(sl.t) <= 0.0 and int(sl.i) > 0:
					for cu in _cust:
						if not bool(cu.assisted) and (str(cu.stage) == "browse" or str(cu.stage) == "test"):
							var cw: OfficeWorker = cu.w
							cu.assisted = true
							sl.target = cu
							var tp := Vector3(clampf(cw.position.x + 0.75, 0.6, room_w - 0.6), 0.0, cw.position.z + 0.1)
							w.go_stand([w.position, Vector3(lx, 0.0, w.position.z), Vector3(lx, 0.0, tp.z), tp], 0.0)
							sl.state = "go"
							break
					sl.t = randf_range(1.5, 3.0)
			"go":
				if w.mode == "stand":
					var tg: Variant = sl.target
					if tg != null and is_instance_valid((tg as Dictionary).w):
						var d: Vector3 = ((tg as Dictionary).w as OfficeWorker).position - w.position
						w.yaw_target = atan2(-d.x, -d.z)
						w.react("!", Color("5aa9ff"), 1.5)
					sl.state = "assist"
					sl.t = 3.5
			"assist":
				sl.t = float(sl.t) - dt
				if float(sl.t) <= 0.0:
					var home: Vector3 = sl.home
					w.go_stand([w.position, Vector3(lx, 0.0, w.position.z), Vector3(lx, 0.0, home.z), home], PI)
					sl.state = "back"
			"back":
				if w.mode == "stand":
					sl.state = "idle"
					sl.t = randf_range(2.5, 5.0)

func _leave(cu: Dictionary) -> void:
	var w: OfficeWorker = cu.w
	cu.stage = "out"
	w.go_path(_route_out(w.position), "leave")

func _give_bag(w: OfficeWorker) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.15, 0.19, 0.08)
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _acc
	mat.roughness = 0.6
	m.material_override = mat
	m.position = Vector3(0.27, 0.38, 0.0)
	w.add_child(m)

func _sale_popup(slot: int) -> void:
	var it: Dictionary = _items[slot] if slot < _items.size() and _items[slot] is Dictionary else {}
	if it.is_empty():
		return
	var lb := Label3D.new()
	lb.text = "+ %s" % Fmt.money(float(it.get("price", 0.0)))
	lb.font_size = 64
	lb.pixel_size = 0.0034
	lb.outline_size = 12
	lb.outline_modulate = Color(0.05, 0.05, 0.1, 0.95)
	lb.modulate = Color("ffd166")
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.shaded = false
	lb.position = Vector3(_cx, 1.25, _cz + 0.6)
	_world.add_child(lb)
	var tw := lb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "position:y", 1.95, 1.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "modulate:a", 0.0, 1.0).set_delay(0.7)
	tw.chain().tween_callback(lb.queue_free)

func _person(id: int, prof: String, nm: String) -> OfficeWorker:
	var w := OfficeWorker.new()
	_world.add_child(w)
	w.setup(id, prof, nm)
	workers[id] = w
	return w

func _store_plant(f: MeshBuilder, pos: Vector3) -> void:
	f.prism(pos + Vector3(0, 0.12, 0), 0.15, 0.24, 8, Color("d8d4cc"), 0.0, Color("3a2a20"))
	for k in 6:
		var a := TAU * float(k) / 6.0 + 0.3
		f.box(pos + Vector3(cos(a) * 0.11, 0.36 + 0.05 * float(k % 3), sin(a) * 0.11), Vector3(0.1, 0.34, 0.1), Color("4aa65e") if k % 2 == 0 else Color("2f8a4a"), a, 0.0, 0.35)
