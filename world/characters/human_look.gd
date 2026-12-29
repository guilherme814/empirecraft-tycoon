class_name HumanLook
extends RefCounted
## Aparência dos personagens (obra própria, gerada por código): corpo, roupas, cabeça, cabelo, acessórios e rosto.
## O esqueleto e as animações ficam em Human; aqui só há geometria. O modelo olha para +Z; o lado "L" é +X.
## O rosto (olhos, pálpebras, sobrancelhas, boca) é uma malha à parte, refeita a cada expressão.

const HEAD_REST_Y := 1.55
const TORSO_TOP := 1.475

const PALETTE_M := ["15171C", "1F2A44", "E4E6EA", "5A6B3A", "5A1F28"]
const PALETTE_F := ["15171C", "D8C7B0", "F2F2F0", "1F2A44", "5B3F73", "4A2E22"]
const PALETTE_M_NAMES := ["Preto", "Azul-marinho", "Cinza claro", "Verde-oliva", "Vinho"]
const PALETTE_F_NAMES := ["Preto", "Bege", "Branco", "Azul-marinho", "Roxo", "Marrom"]

## brow: sobe/desce a sobrancelha; tilt: ponta interna acima (+) ou abaixo (-); lid: pálpebra superior (negativo = olho arregalado);
## cheek: pálpebra inferior subindo (sorriso); curve: cantos da boca (+ sorriso); w: largura da boca; open: abertura; eye: escala do olho.
const EXPRESSIONS := {
	"neutro": {"brow": 0.0, "tilt": 0.0, "lid": 0.06, "cheek": 0.0, "curve": 0.0, "w": 0.046, "open": 0.0, "eye": 1.0},
	"sorriso": {"brow": 0.002, "tilt": 0.0, "lid": 0.18, "cheek": 0.7, "curve": 0.011, "w": 0.060, "open": 0.007, "eye": 1.0},
	"concentrado": {"brow": -0.003, "tilt": -0.002, "lid": 0.28, "cheek": 0.0, "curve": -0.001, "w": 0.040, "open": 0.0, "eye": 0.95},
	"surpreso": {"brow": 0.011, "tilt": 0.001, "lid": -0.15, "cheek": 0.0, "curve": 0.0, "w": 0.028, "open": 0.022, "eye": 1.12},
	"preocupado": {"brow": 0.004, "tilt": 0.007, "lid": 0.20, "cheek": 0.0, "curve": -0.008, "w": 0.042, "open": 0.002, "eye": 1.0},
	"determinado": {"brow": -0.004, "tilt": -0.007, "lid": 0.30, "cheek": 0.1, "curve": -0.003, "w": 0.050, "open": 0.0, "eye": 1.0},
}
const EXPRESSION_LABELS := {"neutro": "Neutro", "sorriso": "Sorriso", "concentrado": "Concentrado", "surpreso": "Surpreso", "preocupado": "Preocupado", "determinado": "Determinado"}

# anéis [y, cx, cz, rx, rz]
const PELVIS_M := [[0.80, 0, 0, 0.118, 0.094], [0.83, 0, 0, 0.156, 0.108], [0.86, 0, 0, 0.172, 0.116], [0.94, 0, 0, 0.170, 0.112], [1.03, 0, 0, 0.153, 0.099]]
const PELVIS_F := [[0.80, 0, 0, 0.120, 0.096], [0.83, 0, 0, 0.160, 0.112], [0.86, 0, 0, 0.182, 0.122], [0.94, 0, 0, 0.178, 0.118], [1.03, 0, 0, 0.140, 0.097]]
const SHIRT_M := [[1.0, 0, 0, 0.152, 0.098], [1.08, 0, 0, 0.150, 0.096], [1.20, 0, 0, 0.158, 0.100], [1.31, 0, 0, 0.176, 0.108],
	[1.39, 0, 0, 0.190, 0.104], [1.43, 0, 0, 0.160, 0.088], [1.455, 0, 0, 0.078, 0.060], [1.475, 0, 0, 0.052, 0.052]]
const SHIRT_F := [[1.0, 0, 0, 0.140, 0.094], [1.08, 0, 0, 0.132, 0.092], [1.20, 0, 0, 0.142, 0.094], [1.31, 0, 0, 0.156, 0.102],
	[1.39, 0, 0, 0.166, 0.098], [1.43, 0, 0, 0.142, 0.084], [1.455, 0, 0, 0.074, 0.058], [1.475, 0, 0, 0.051, 0.051]]
const JACKET_M := [[0.86, 0, 0, 0.190, 0.130], [0.96, 0, 0, 0.186, 0.124], [1.08, 0, 0, 0.168, 0.110], [1.20, 0, 0, 0.172, 0.108],
	[1.31, 0, 0, 0.190, 0.116], [1.39, 0, 0, 0.200, 0.110], [1.43, 0, 0, 0.168, 0.092], [1.455, 0, 0, 0.086, 0.064], [1.475, 0, 0, 0.056, 0.056]]
const JACKET_F := [[0.86, 0, 0, 0.186, 0.126], [0.96, 0, 0, 0.180, 0.120], [1.08, 0, 0, 0.150, 0.104], [1.20, 0, 0, 0.150, 0.102],
	[1.31, 0, 0, 0.168, 0.108], [1.39, 0, 0, 0.176, 0.102], [1.43, 0, 0, 0.148, 0.086], [1.455, 0, 0, 0.078, 0.060], [1.475, 0, 0, 0.054, 0.054]]
# cabeça, de baixo (queixo) para cima (coroa)
const HEAD := [[1.535, 0, 0.045, 0.030, 0.040], [1.552, 0, 0.040, 0.050, 0.058], [1.575, 0, 0.028, 0.072, 0.080], [1.605, 0, 0.012, 0.085, 0.092],
	[1.640, 0, 0.003, 0.092, 0.100], [1.675, 0, -0.002, 0.094, 0.104], [1.710, 0, -0.008, 0.088, 0.100], [1.740, 0, -0.012, 0.072, 0.086],
	[1.762, 0, -0.012, 0.044, 0.055], [1.772, 0, -0.012, 0.012, 0.016]]

# ------------------------------------------------------------------ dados e utilidades

static func _roll(h: int, salt: int, pct: int) -> bool:
	var r := ((h + salt * 7919) * 1103515245 + 12345) % 2147483648
	return int((r >> 8) % 100) < pct

## Completa a aparência com valores determinísticos (a partir do nome); o que o chamador definiu sempre vale.
static func complete(s: Dictionary) -> Dictionary:
	var sp := s.duplicate()
	var h := absi(String(sp.get("name", "x")).hash())
	var female: bool = sp.get("female", false)
	var employee: bool = sp.get("employee", true)
	var jacket := sp.has("jacket")
	sp["employee"] = employee
	if not sp.has("badge"):
		sp["badge"] = bool(sp.get("lanyard", employee))
	if not sp.has("belt"):
		sp["belt"] = true
	if not sp.has("rolled"):
		sp["rolled"] = _roll(h, 1, 60) if not female or jacket else false
	if not sp.has("watch"):
		sp["watch"] = ("L" if _roll(h, 2, 60) else "") if not female else ""
	if not female:
		if not sp.has("logo"):
			sp["logo"] = employee and not jacket
		if not sp.has("stubble"):
			sp["stubble"] = _roll(h, 3, 45) and not bool(sp.get("beard", false))
		if String(sp.get("hair_style", "short")) == "short" and not sp.has("hair_keep") and _roll(h, 4, 70):
			sp["hair_style"] = "wavy"
	else:
		if not sp.has("earrings"):
			sp["earrings"] = _roll(h, 5, 45)
		if not sp.has("freckles"):
			sp["freckles"] = _roll(h, 6, 30)
		if not sp.has("bracelet"):
			sp["bracelet"] = _roll(h, 7, 50)
		if String(sp.get("hair_style", "bun")) == "bun" and not sp.has("hair_keep") and _roll(h, 8, 70):
			sp["hair_style"] = "messy_bun"
	if not sp.has("shoes"):
		sp["shoes"] = "EDEDEA" if female else "15171A"
	if not sp.has("sole"):
		sp["sole"] = "FAFAF8" if female else "E9E9E6"
	return sp

static func shade(hex: String, f: float) -> String:
	var c := Color.html(hex)
	c = c.lightened(f) if f >= 0.0 else c.darkened(-f)
	return c.to_html(false).to_upper()

static func expression_names() -> Array:
	return EXPRESSIONS.keys()

# ------------------------------------------------------------------ anéis

static func _cr(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)

## Subdivide a lista de anéis com Catmull-Rom (contorno mais suave).
static func smooth(rings: Array, sub: int) -> Array:
	if sub <= 1:
		return rings.duplicate(true)
	var out: Array = []
	var n := rings.size()
	for i in n - 1:
		var a: Array = rings[maxi(i - 1, 0)]
		var b: Array = rings[i]
		var c: Array = rings[i + 1]
		var d: Array = rings[mini(i + 2, n - 1)]
		for k in sub:
			var t := float(k) / float(sub)
			var r: Array = []
			for q in 5:
				r.append(_cr(float(a[q]), float(b[q]), float(c[q]), float(d[q]), t))
			r[0] = lerpf(float(b[0]), float(c[0]), t)
			out.append(r)
	out.append((rings[n - 1] as Array).duplicate())
	return out

static func ring_at(rings: Array, y: float) -> Array:
	if y <= float(rings[0][0]):
		return (rings[0] as Array).duplicate()
	for i in rings.size() - 1:
		var y1: float = rings[i + 1][0]
		if y <= y1:
			var y0: float = rings[i][0]
			var t := (y - y0) / maxf(y1 - y0, 0.00001)
			var r: Array = []
			for q in 5:
				r.append(lerpf(float(rings[i][q]), float(rings[i + 1][q]), t))
			r[0] = y
			return r
	return (rings[rings.size() - 1] as Array).duplicate()

## Fatia entre y0 e y1, com um anel extra em cada ponta só para suavizar as normais (opção pads).
static func slice(rings: Array, y0: float, y1: float) -> Array:
	var out: Array = [ring_at(rings, y0 - 0.02), ring_at(rings, y0)]
	for r in rings:
		if float(r[0]) > y0 + 0.0001 and float(r[0]) < y1 - 0.0001:
			out.append((r as Array).duplicate())
	out.append(ring_at(rings, y1))
	out.append(ring_at(rings, y1 + 0.02))
	return out

static func _front_z(rings: Array, y: float, grow: float = 0.0) -> float:
	var r := ring_at(rings, y)
	return float(r[2]) + float(r[4]) + grow

## Faixa fina (fita, linha) entre dois pontos, com largura `w` e espessura `t`.
static func _ribbon(b: MeshBuilder, key: String, p0: Vector3, p1: Vector3, w: float, t: float) -> void:
	var d := p1 - p0
	var l := d.length()
	if l < 0.0001:
		return
	var zax := d / l
	var xax := zax.cross(Vector3(0, 0, 1))
	if xax.length() < 0.01:
		xax = zax.cross(Vector3(1, 0, 0))
	xax = xax.normalized()
	var yax := zax.cross(xax).normalized()
	b.box(key, Vector3.ZERO, Vector3(w, t, l), Transform3D(Basis(xax, yax, zax), (p0 + p1) * 0.5))

static func _line2(b: MeshBuilder, key: String, p0: Vector3, p1: Vector3, w: float, d: float) -> void:
	var v := p1 - p0
	var ang := atan2(v.y, v.x)
	b.box(key, Vector3.ZERO, Vector3(v.length(), w, d), Transform3D(Basis(Vector3(0, 0, 1), ang), (p0 + p1) * 0.5))

# ------------------------------------------------------------------ corpo

static func build_body(b: MeshBuilder, bi: Dictionary, sp: Dictionary, hi: bool) -> void:
	var female: bool = sp.get("female", false)
	var skin_hex := String(sp.get("skin", "E8B796"))
	var skin := "skin:" + skin_hex
	var jacket := sp.has("jacket")
	var top_hex := String(sp.get("top", "DCE3EC"))
	var jacket_hex := String(sp.get("jacket", top_hex))
	var pants_hex := String(sp.get("pants", "2B2F36"))
	var pants := "cloth:" + pants_hex
	var tee := "cloth:" + top_hex
	var coat := "cloth:" + jacket_hex
	var sleeve := coat if jacket else tee
	var sleeve_hex := jacket_hex if jacket else top_hex
	var sub := 2 if hi else 1
	var seg := 18 if hi else 10
	var pad := {"pads": true}
	var pelvis := smooth(PELVIS_F if female else PELVIS_M, sub)
	var inner := smooth(SHIRT_F if female else SHIRT_M, sub)
	# --- quadril e calça
	b.bone = bi["Hips"]
	var po := pad.duplicate()
	po["cap_bot"] = true
	b.loft(pants, slice(pelvis, 0.80, 1.03), seg, po)
	if bool(sp.get("belt", true)):
		var bo := pad.duplicate()
		bo["grow"] = 0.004
		b.loft("leather:1A1A1C", slice(pelvis, 0.995, 1.04), seg, bo)
		if hi:
			b.box("c:B9BCC2:0.25:0.9", Vector3(0, 1.018, _front_z(pelvis, 1.018, 0.006)), Vector3(0.034, 0.03, 0.007))
			b.box("c:1A1A1C:0.5", Vector3(0, 1.018, _front_z(pelvis, 1.018, 0.0095)), Vector3(0.02, 0.018, 0.003))
	# --- tronco por baixo (camisa ou blusa), dividido nos pivôs dos ossos
	for part in [["Hips", 1.0, 1.05], ["Spine", 1.05, 1.27], ["Chest", 1.27, TORSO_TOP]]:
		b.bone = bi[String(part[0])]
		var o := pad.duplicate()
		if part[0] == "Chest":
			o["cap_top"] = true
		b.loft(tee, slice(inner, float(part[1]), float(part[2])), seg, o)
	# --- paletó/blazer aberto
	if jacket:
		_jacket(b, bi, sp, hi, female, coat, sub, seg)
	# --- detalhes da camisa
	if hi:
		b.bone = bi["Chest"]
		if not female and not jacket:
			_shirt_details(b, bi, sp, inner, tee, top_hex, skin)
		elif jacket:
			_suit_shirt(b, sp, inner, top_hex, skin, female)
		else:
			_round_neck(b, inner, skin)
		if bool(sp.get("badge", false)):
			_badge(b, bi, inner, skin_hex)
	# --- pescoço
	b.bone = bi["Neck"]
	b.cylinder(skin, Vector3(0, 1.495, 0), 0.044, 0.049, 0.115, 10 if hi else 6)
	# --- braços
	for side in ["L", "R"]:
		_arm(b, bi, sp, side, hi, skin, sleeve, sleeve_hex, jacket)
	# --- pernas e sapatos
	for side in ["L", "R"]:
		_leg(b, bi, sp, side, hi, pants, female)
	# --- cabeça, cabelo e acessórios
	_head(b, bi, sp, hi, skin, skin_hex, female)

static func _jacket(b: MeshBuilder, bi: Dictionary, sp: Dictionary, hi: bool, female: bool, coat: String, sub: int, seg: int) -> void:
	var rings := smooth(JACKET_F if female else JACKET_M, sub)
	var k := 0.72 if not female else 1.0
	var edge_pts := [[0.86, 0.050], [1.05, 0.040], [1.25, 0.044], [1.43, 0.060], [1.48, 0.060]]
	var edge := func(y: float) -> float:
		for i in edge_pts.size() - 1:
			if y <= float(edge_pts[i + 1][0]):
				var t: float = (y - float(edge_pts[i][0])) / (float(edge_pts[i + 1][0]) - float(edge_pts[i][0]))
				return lerpf(float(edge_pts[i][1]), float(edge_pts[i + 1][1]), t) * k
		return float(edge_pts[edge_pts.size() - 1][1]) * k
	for part in [["Hips", 0.86, 1.05], ["Spine", 1.05, 1.27], ["Chest", 1.27, TORSO_TOP]]:
		b.bone = bi[String(part[0])]
		var sl := slice(rings, float(part[1]), float(part[2]))
		var af: Array = []
		var at: Array = []
		for i in range(1, sl.size() - 1):
			var r: Array = sl[i]
			var d := asin(clampf(float(edge.call(float(r[0]))) / float(r[3]), 0.0, 0.95))
			af.append(PI * 0.5 + d)
			at.append(PI * 0.5 + TAU - d)
		b.loft(coat, sl, seg, {"pads": true, "a_from": af, "a_to": at})
		if hi and part[0] != "Hips":
			# lapela: faixa entre a borda da abertura e a borda externa
			var y0 := maxf(float(part[1]), 1.06)
			if y0 < float(part[2]):
				var sl2 := slice(rings, y0, float(part[2]))
				for sx in [-1.0, 1.0]:
					var af2: Array = []
					var at2: Array = []
					for i in range(1, sl2.size() - 1):
						var r: Array = sl2[i]
						var y: float = r[0]
						var xin: float = edge.call(y)
						var xout := lerpf(xin + 0.004, (0.100 if female else 0.088), clampf((y - 1.05) / 0.38, 0.0, 1.0))
						var din := asin(clampf(xin / float(r[3]), 0.0, 0.95))
						var dout := asin(clampf(xout / float(r[3]), 0.0, 0.97))
						if sx > 0.0:
							af2.append(PI * 0.5 - dout)
							at2.append(PI * 0.5 - din)
						else:
							af2.append(PI * 0.5 + din)
							at2.append(PI * 0.5 + dout)
					var lap := "cloth:" + shade(String(sp.jacket), 0.10)
					b.loft(lap, sl2, 3, {"pads": true, "grow": 0.004, "a_from": af2, "a_to": at2})
	# gola do paletó
	if hi:
		b.bone = bi["Neck"]
		b.loft(coat, [[1.43, 0, 0, 0.062, 0.060], [1.455, 0, 0, 0.062, 0.060], [1.50, 0, -0.004, 0.056, 0.054], [1.525, 0, -0.004, 0.054, 0.052]], 10,
			{"pads": true, "a_from": [PI * 0.5 + 0.75, PI * 0.5 + 0.75], "a_to": [PI * 0.5 + TAU - 0.75, PI * 0.5 + TAU - 0.75]})

static func _shirt_details(b: MeshBuilder, bi: Dictionary, sp: Dictionary, inner: Array, tee: String, top_hex: String, skin: String) -> void:
	# decote em V de pele, colarinho, botões e logotipo do peito
	var rs := [ring_at(inner, 1.39), ring_at(inner, 1.42), ring_at(inner, 1.45), ring_at(inner, TORSO_TOP)]
	var spans := [0.0, 0.18, 0.58, 0.9]
	var af: Array = []
	var at: Array = []
	for s in spans:
		af.append(PI * 0.5 - s)
		at.append(PI * 0.5 + s)
	b.loft(skin, rs, 6, {"grow": 0.002, "a_from": af, "a_to": at})
	var col := "cloth:" + top_hex
	b.bone = bi["Neck"]
	b.loft(col, [[1.44, 0, 0, 0.058, 0.056], [1.462, 0, 0, 0.060, 0.058], [1.485, 0, -0.003, 0.055, 0.053], [1.495, 0, -0.003, 0.054, 0.052]], 12,
		{"pads": true, "a_from": [PI * 0.5 + 0.55, PI * 0.5 + 0.55], "a_to": [PI * 0.5 + TAU - 0.55, PI * 0.5 + TAU - 0.55]})
	b.bone = bi["Chest"]
	for sx in [-1.0, 1.0]:
		var n := Vector3(sx * 0.4, 0.3, 0.85).normalized()
		b.quad(col, Vector3(sx * 0.048, 1.500, 0.036), Vector3(sx * 0.010, 1.488, 0.056), Vector3(sx * 0.008, 1.410, 0.098), Vector3(sx * 0.066, 1.442, 0.082),
			n, Vector2(0, 0), Vector2(0.04, 0), Vector2(0.04, 0.09), Vector2(0, 0.09))
	var pl := "cloth:" + shade(top_hex, -0.10)
	b.bone = bi["Spine"]
	var pr := [ring_at(inner, 1.02), ring_at(inner, 1.12), ring_at(inner, 1.27)]
	b.loft(pl, pr, 2, {"grow": 0.0015, "a_from": [PI * 0.5 - 0.05, PI * 0.5 - 0.05, PI * 0.5 - 0.05], "a_to": [PI * 0.5 + 0.05, PI * 0.5 + 0.05, PI * 0.5 + 0.05]})
	b.bone = bi["Chest"]
	b.loft(pl, [ring_at(inner, 1.27), ring_at(inner, 1.34), ring_at(inner, 1.41)], 2, {"grow": 0.0015, "a_from": [PI * 0.5 - 0.05, PI * 0.5 - 0.05, PI * 0.5 - 0.05], "a_to": [PI * 0.5 + 0.05, PI * 0.5 + 0.05, PI * 0.5 + 0.05]})
	for y in [1.34, 1.27, 1.20, 1.13, 1.06]:
		b.bone = bi["Chest"] if y > 1.27 else bi["Spine"]
		var zf := _front_z(inner, y, 0.003)
		b.cylinder("c:D8D8D4:0.4", Vector3.ZERO, 0.0055, 0.0055, 0.003, 8, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, zf)))
	if bool(sp.get("logo", false)):
		b.bone = bi["Chest"]
		_logo(b, inner)

static func _logo(b: MeshBuilder, inner: Array) -> void:
	# cubo isométrico em linhas finas, no peito esquerdo (+X)
	var c := Vector3(0.072, 1.31, _front_z(inner, 1.31, 0.002) - 0.0085)
	var r := 0.0155
	var k := "c:D5D8DE:0.5"
	var v: Array = []
	for i in 6:
		var a := PI * 0.5 + TAU * float(i) / 6.0
		v.append(c + Vector3(cos(a) * r, sin(a) * r, 0.0))
	for i in 6:
		_line2(b, k, v[i], v[(i + 1) % 6], 0.0024, 0.0016)
	var m := c + Vector3(0, -0.0, 0.0)
	_line2(b, k, m, v[1], 0.0022, 0.0016)
	_line2(b, k, m, v[3], 0.0022, 0.0016)
	_line2(b, k, m, v[5], 0.0022, 0.0016)

static func _suit_shirt(b: MeshBuilder, sp: Dictionary, inner: Array, top_hex: String, skin: String, female: bool) -> void:
	# o tronco de baixo já é a camisa/blusa; só falta o V de pele no decote e, nos homens, gravata
	var rs := [ring_at(inner, 1.39), ring_at(inner, 1.42), ring_at(inner, 1.45), ring_at(inner, TORSO_TOP)]
	var spans := [0.0, 0.2, 0.6, 0.9] if not female else [0.0, 0.3, 0.75, 1.0]
	var af: Array = []
	var at: Array = []
	for s in spans:
		af.append(PI * 0.5 - s)
		at.append(PI * 0.5 + s)
	b.loft(skin, rs, 6, {"grow": 0.002, "a_from": af, "a_to": at})
	if String(sp.get("tie", "")) != "":
		var tc := "c:" + String(sp.tie) + ":0.4"
		b.box(tc, Vector3(0, 1.255, 0.114), Vector3(0.034, 0.2, 0.01))
		b.box(tc, Vector3(0, 1.36, 0.113), Vector3(0.042, 0.03, 0.014))

static func _round_neck(b: MeshBuilder, inner: Array, skin: String) -> void:
	var rs := [ring_at(inner, 1.43), ring_at(inner, 1.455), ring_at(inner, TORSO_TOP)]
	var spans := [0.0, 0.5, 0.85]
	var af: Array = []
	var at: Array = []
	for s in spans:
		af.append(PI * 0.5 - s)
		at.append(PI * 0.5 + s)
	b.loft(skin, rs, 6, {"grow": 0.002, "a_from": af, "a_to": at})

static func _badge(b: MeshBuilder, bi: Dictionary, inner: Array, skin_hex: String) -> void:
	b.bone = bi["Chest"]
	var navy := "c:1F2A44:0.6"
	var zc := _front_z(inner, 1.27, 0.0)
	for sx in [-1.0, 1.0]:
		var pts := [Vector3(sx * 0.052, 1.490, 0.012), Vector3(sx * 0.044, 1.45, 0.058), Vector3(sx * 0.022, 1.385, 0.092), Vector3(0, 1.282, zc + 0.002)]
		for i in pts.size() - 1:
			_ribbon(b, navy, pts[i], pts[i + 1], 0.011, 0.003)
	b.box("c:B9BCC2:0.3:0.9", Vector3(0, 1.268, zc + 0.003), Vector3(0.014, 0.012, 0.005))
	var zcard := _front_z(inner, 1.2, 0.0) + 0.006
	b.box("c:F2F4F7:0.5", Vector3(0, 1.205, zcard), Vector3(0.056, 0.084, 0.004))
	b.box(navy, Vector3(0, 1.238, zcard + 0.0025), Vector3(0.056, 0.016, 0.001))
	b.box("skin:" + skin_hex, Vector3(-0.012, 1.206, zcard + 0.0025), Vector3(0.022, 0.026, 0.001))
	b.box("c:9AA1AD:0.6", Vector3(0.012, 1.210, zcard + 0.0025), Vector3(0.016, 0.003, 0.001))
	b.box("c:9AA1AD:0.6", Vector3(0.0, 1.172, zcard + 0.0025), Vector3(0.040, 0.003, 0.001))
	b.box("c:9AA1AD:0.6", Vector3(0.0, 1.164, zcard + 0.0025), Vector3(0.030, 0.003, 0.001))

# ------------------------------------------------------------------ braços e pernas

static func _arm(b: MeshBuilder, bi: Dictionary, sp: Dictionary, side: String, hi: bool, skin: String, sleeve: String, sleeve_hex: String, jacket: bool) -> void:
	var sx := 1.0 if side == "L" else -1.0
	var cl := 10 if hi else 6
	var rolled: bool = sp.get("rolled", false)
	b.bone = bi["UpperArm" + side]
	b.limb(sleeve, Vector3(sx * 0.202, 1.385, 0), Vector3(sx * 0.200, 1.12, 0), 0.049, 0.044, cl)
	b.ellipsoid(sleeve, Vector3(sx * 0.203, 1.376, 0), Vector3(0.047, 0.046, 0.050), 5 if hi else 3, 10 if hi else 6)
	b.bone = bi["LowerArm" + side]
	b.ellipsoid(sleeve, Vector3(sx * 0.200, 1.12, 0), Vector3(0.047, 0.047, 0.047), 4, 8)
	if rolled:
		b.limb(skin, Vector3(sx * 0.200, 1.06, 0), Vector3(sx * 0.200, 0.88, 0), 0.041, 0.030, cl)
		b.limb(sleeve, Vector3(sx * 0.200, 1.125, 0), Vector3(sx * 0.200, 1.045, 0), 0.050, 0.051, cl, true)
		if hi:
			b.limb("cloth:" + shade(sleeve_hex, -0.12), Vector3(sx * 0.200, 1.052, 0), Vector3(sx * 0.200, 1.038, 0), 0.052, 0.052, cl, true)
	else:
		b.limb(sleeve, Vector3(sx * 0.200, 1.12, 0), Vector3(sx * 0.200, 0.90, 0), 0.045, 0.034, cl)
		b.limb(skin, Vector3(sx * 0.200, 0.91, 0), Vector3(sx * 0.200, 0.87, 0), 0.031, 0.030, cl)
		if hi:
			b.limb("cloth:" + shade(sleeve_hex, -0.10), Vector3(sx * 0.200, 0.935, 0), Vector3(sx * 0.200, 0.895, 0), 0.0375, 0.0375, cl, true)
	if hi:
		if String(sp.get("watch", "")) == side:
			b.torus("leather:2A2A2E", Vector3(sx * 0.200, 0.915, 0), 0.0315, 0.0058, 14, 5)
			var wx := Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(sx * 0.2345, 0.915, 0))
			b.cylinder("c:7A7F88:0.3:0.9", Vector3.ZERO, 0.0175, 0.0175, 0.008, 14, wx)
			b.cylinder("c:0B0D10:0.15", Vector3.ZERO, 0.0145, 0.0145, 0.0095, 14, Transform3D(wx.basis, wx.origin + Vector3(sx * 0.0012, 0, 0)))
		elif bool(sp.get("bracelet", false)) and String(sp.get("watch", "")) == "" and side == "R":
			b.torus("c:C9A24A:0.3:0.9", Vector3(sx * 0.200, 0.905, 0), 0.0315, 0.0026, 14, 4)
	b.bone = bi["Hand" + side]
	if hi:
		b.ellipsoid(skin, Vector3(sx * 0.200, 0.822, 0.004), Vector3(0.030, 0.040, 0.019), 4, 8)
		var lens := [0.060, 0.068, 0.064, 0.052]
		for i in 4:
			var fx := sx * (0.200 + (float(i) - 1.5) * 0.0145)
			b.limb(skin, Vector3(fx, 0.795, 0.004), Vector3(fx, 0.795 - float(lens[i]), 0.014), 0.0085, 0.0062, 5)
		b.limb(skin, Vector3(sx * 0.174, 0.835, 0.012), Vector3(sx * 0.164, 0.782, 0.026), 0.0095, 0.0075, 5)
	else:
		b.ellipsoid(skin, Vector3(sx * 0.200, 0.815, 0.008), Vector3(0.030, 0.055, 0.022), 3, 6)

static func _leg(b: MeshBuilder, bi: Dictionary, sp: Dictionary, side: String, hi: bool, pants: String, female: bool) -> void:
	var sx := 1.0 if side == "L" else -1.0
	var cl := 10 if hi else 6
	var wide := 0.006 if female else 0.0
	b.bone = bi["UpperLeg" + side]
	b.limb(pants, Vector3(sx * 0.088, 0.92, 0), Vector3(sx * 0.09, 0.485, 0), 0.086 + wide, 0.064 + wide, cl)
	b.bone = bi["LowerLeg" + side]
	b.limb(pants, Vector3(sx * 0.09, 0.48, 0), Vector3(sx * 0.09, 0.09, 0), 0.062 + wide, 0.044 + wide * 1.5, cl)
	b.ellipsoid(pants, Vector3(sx * 0.09, 0.48, 0.005), Vector3(0.06 + wide, 0.06, 0.06 + wide), 3, 8)
	b.bone = bi["Foot" + side]
	var shoe := "c:" + String(sp.get("shoes", "15171A")) + ":0.45"
	var sole := "c:" + String(sp.get("sole", "E9E9E6")) + ":0.6"
	if hi:
		b.limb(pants, Vector3(sx * 0.09, 0.115, 0), Vector3(sx * 0.09, 0.07, 0), 0.044 + wide * 1.5, 0.047 + wide * 1.5, cl, true)
		b.ellipsoid(shoe, Vector3(sx * 0.09, 0.052, 0.045), Vector3(0.046, 0.040, 0.112), 5, 10)
		b.ellipsoid(shoe, Vector3(sx * 0.09, 0.036, 0.115), Vector3(0.044, 0.030, 0.062), 4, 9)
		b.ellipsoid(sole, Vector3(sx * 0.09, 0.014, 0.058), Vector3(0.050, 0.017, 0.140), 3, 10)
		var lace := "c:" + ("E8E8E8" if female else "2A2D33") + ":0.7"
		for i in 3:
			b.box(lace, Vector3(sx * 0.09, 0.087 - float(i) * 0.004, 0.058 + float(i) * 0.026), Vector3(0.042, 0.004, 0.008))
	else:
		b.ellipsoid(shoe, Vector3(sx * 0.09, 0.05, 0.055), Vector3(0.048, 0.045, 0.125), 3, 7)
		b.ellipsoid(sole, Vector3(sx * 0.09, 0.014, 0.058), Vector3(0.05, 0.017, 0.14), 2, 7)

# ------------------------------------------------------------------ cabeça

static func _head(b: MeshBuilder, bi: Dictionary, sp: Dictionary, hi: bool, skin: String, skin_hex: String, female: bool) -> void:
	b.bone = bi["Head"]
	var sc := 0.93 if female else 1.0
	var rings: Array = []
	for r in HEAD:
		rings.append([r[0], r[1], r[2], float(r[3]) * sc, r[4]])
	rings = smooth(rings, 2 if hi else 1)
	b.loft(skin, rings, 16 if hi else 9, {"cap_top": true, "cap_bot": true})
	var hair := "hair:" + String(sp.get("hair", "3B2314"))
	if hi:
		# nariz
		b.limb(skin, Vector3(0, 1.658, 0.098), Vector3(0, 1.620, 0.113), 0.0075, 0.0105, 6)
		b.ellipsoid(skin, Vector3(0, 1.616, 0.113), Vector3(0.0125, 0.0105, 0.0125), 4, 8)
		for sx in [-1, 1]:
			b.ellipsoid(skin, Vector3(sx * 0.0115, 1.613, 0.105), Vector3(0.0075, 0.0065, 0.0075), 3, 6)
			# orelhas
			b.ellipsoid(skin, Vector3(sx * (0.090 * sc + 0.007), 1.643, -0.004), Vector3(0.010, 0.030, 0.020), 3, 7)
		if bool(sp.get("earrings", false)):
			for sx in [-1, 1]:
				b.torus("c:C9A24A:0.3:0.9", Vector3.ZERO, 0.011, 0.0017, 12, 4, Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(sx * (0.090 * sc + 0.011), 1.606, -0.004)))
		# barba rala / sombra de barba
		if bool(sp.get("stubble", false)):
			var tone := "c:" + Color.html(skin_hex).lerp(Color.html(String(sp.get("hair", "1C1410"))), 0.26).darkened(0.03).to_html(false) + ":0.92"
			var sr: Array = []
			var af: Array = []
			var at: Array = []
			var spans := [1.4, 1.4, 1.38, 1.25, 0.95, 0.55, 0.0]
			var ys := [1.536, 1.552, 1.575, 1.592, 1.605, 1.615, 1.622]
			for i in ys.size():
				sr.append(ring_at(rings, float(ys[i])))
				af.append(PI * 0.5 - float(spans[i]))
				at.append(PI * 0.5 + float(spans[i]))
			b.loft(tone, sr, 8, {"grow": 0.0013, "a_from": af, "a_to": at})
		# sardas
		if bool(sp.get("freckles", false)):
			var fc := "c:" + Color.html(skin_hex).darkened(0.2).to_html(false) + ":0.8"
			var spots := [[-0.040, 1.632], [-0.030, 1.624], [-0.046, 1.620], [-0.022, 1.635], [-0.036, 1.612], [-0.014, 1.630], [-0.052, 1.630]]
			for sp2 in spots:
				for sx in [-1.0, 1.0]:
					var x: float = float(sp2[0]) * sx
					var y: float = sp2[1]
					var r := ring_at(rings, y)
					var zz := float(r[2]) + float(r[4]) * sqrt(maxf(1.0 - pow(x / float(r[3]), 2.0), 0.0)) + 0.0004
					b.ellipsoid(fc, Vector3(x, y, zz), Vector3(0.0035, 0.0035, 0.0012), 2, 5)
	_hair(b, hair, sp, hi, female)
	if bool(sp.get("glasses", false)) and hi:
		for sx in [-1, 1]:
			var gxf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(sx * 0.037, 1.652, 0.104))
			b.cylinder("plastic_black", Vector3.ZERO, 0.03, 0.03, 0.004, 12, gxf, false)
			b.cylinder("glass", Vector3.ZERO, 0.025, 0.025, 0.006, 12, Transform3D(gxf.basis, gxf.origin + Vector3(0, 0, 0.001)), true)
		b.box("plastic_black", Vector3(0, 1.656, 0.107), Vector3(0.02, 0.004, 0.004))
		for sx in [-1, 1]:
			b.box("plastic_black", Vector3(sx * 0.092, 1.652, 0.05), Vector3(0.004, 0.004, 0.11))

static func _tilt(rx: float, ry: float, rz: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(rx), deg_to_rad(ry), deg_to_rad(rz)))

static func _hair(b: MeshBuilder, hair: String, sp: Dictionary, hi: bool, female: bool) -> void:
	var style := String(sp.get("hair_style", "short"))
	var rr := 8 if hi else 4
	var ss := 16 if hi else 7
	match style:
		"short":
			b.ellipsoid(hair, Vector3(0, 1.703, -0.016), Vector3(0.101, 0.088, 0.110), rr, ss)
			b.ellipsoid(hair, Vector3(0, 1.74, 0.040), Vector3(0.085, 0.040, 0.060), 3, 8)
		"long":
			b.ellipsoid(hair, Vector3(0, 1.703, -0.016), Vector3(0.101, 0.088, 0.110), rr, ss)
			b.ellipsoid(hair, Vector3(0, 1.57, -0.075), Vector3(0.105, 0.19, 0.06), rr, ss)
			for sx in [-1, 1]:
				b.ellipsoid(hair, Vector3(sx * 0.090, 1.62, 0.0), Vector3(0.022, 0.085, 0.075), 3, 7)
		"bun":
			b.ellipsoid(hair, Vector3(0, 1.698, -0.020), Vector3(0.099, 0.086, 0.108), rr, ss)
			b.ellipsoid(hair, Vector3(0, 1.79, -0.07), Vector3(0.052, 0.05, 0.052), 4, 8)
		"wavy":
			b.ellipsoid(hair, Vector3(0, 1.703, -0.016), Vector3(0.102, 0.088, 0.111), rr, ss)
			b.ellipsoid(hair, Vector3.ZERO, Vector3(0.066, 0.030, 0.066), 4, 8, Transform3D(_tilt(-12, 0, 4), Vector3(0.0, 1.774, 0.030)))
			b.ellipsoid(hair, Vector3.ZERO, Vector3(0.074, 0.030, 0.060), 4, 8, Transform3D(_tilt(10, 0, -3), Vector3(0, 1.783, -0.030)))
			for sx in [-1.0, 1.0]:
				b.ellipsoid(hair, Vector3.ZERO, Vector3(0.044, 0.031, 0.062), 4, 8, Transform3D(_tilt(0, 0, -sx * 18), Vector3(sx * 0.050, 1.768, 0.004)))
				b.ellipsoid(hair, Vector3(sx * 0.080, 1.735, -0.016), Vector3(0.032, 0.048, 0.070), 4, 8)
			if hi:
				b.ellipsoid(hair, Vector3.ZERO, Vector3(0.058, 0.020, 0.030), 3, 8, Transform3D(_tilt(8, -8, -14), Vector3(0.024, 1.741, 0.076)))
				b.ellipsoid(hair, Vector3.ZERO, Vector3(0.036, 0.018, 0.026), 3, 7, Transform3D(_tilt(8, 10, 18), Vector3(-0.030, 1.748, 0.066)))
				for sx in [-1.0, 1.0]:
					b.ellipsoid(hair, Vector3(sx * 0.093, 1.690, 0.004), Vector3(0.010, 0.034, 0.020), 3, 6)
			b.ellipsoid(hair, Vector3(0, 1.640, -0.090), Vector3(0.072, 0.058, 0.032), 4, 8)
		"messy_bun":
			b.ellipsoid(hair, Vector3(0, 1.700, -0.022), Vector3(0.100, 0.086, 0.108), rr, ss)
			b.ellipsoid(hair, Vector3.ZERO, Vector3(0.058, 0.026, 0.068), 4, 8, Transform3D(_tilt(-8, 0, -16), Vector3(0.040, 1.748, 0.042)))
			b.ellipsoid(hair, Vector3.ZERO, Vector3(0.040, 0.022, 0.060), 3, 8, Transform3D(_tilt(-6, 0, 14), Vector3(-0.02, 1.752, 0.034)))
			b.ellipsoid(hair, Vector3(0, 1.800, -0.075), Vector3(0.060, 0.050, 0.056), 4, 9)
			if hi:
				b.ellipsoid(hair, Vector3(0.032, 1.815, -0.092), Vector3(0.030, 0.026, 0.030), 3, 7)
				b.ellipsoid(hair, Vector3(-0.036, 1.790, -0.098), Vector3(0.030, 0.026, 0.030), 3, 7)
				for sx in [-1.0, 1.0]:
					b.ellipsoid(hair, Vector3(sx * 0.088, 1.715, 0.000), Vector3(0.012, 0.036, 0.052), 3, 7)
				# mechas soltas ao lado do rosto e na nuca
				b.limb(hair, Vector3(0.088, 1.700, 0.030), Vector3(0.093, 1.610, 0.034), 0.0042, 0.0030, 4)
				b.limb(hair, Vector3(0.093, 1.610, 0.034), Vector3(0.088, 1.560, 0.044), 0.0030, 0.0018, 4)
				b.limb(hair, Vector3(-0.088, 1.700, 0.030), Vector3(-0.092, 1.625, 0.028), 0.0040, 0.0028, 4)
				b.limb(hair, Vector3(0.010, 1.752, -0.092), Vector3(0.024, 1.640, -0.100), 0.0045, 0.0030, 4)
				b.limb(hair, Vector3(-0.014, 1.752, -0.092), Vector3(-0.026, 1.620, -0.098), 0.0045, 0.0030, 4)
		"bald":
			pass
	if bool(sp.get("beard", false)) and hi:
		b.ellipsoid(hair, Vector3(0, 1.575, 0.045), Vector3(0.07, 0.045, 0.06), 4, 8)
		b.box(hair, Vector3(0, 1.598, 0.098), Vector3(0.05, 0.008, 0.01))

# ------------------------------------------------------------------ rosto (malha à parte)

static func _mouth_pts(w: float, curve: float, open_a: float, my: float, upper: bool, n: int) -> Array:
	var pts: Array = []
	for i in n + 1:
		var t := -1.0 + 2.0 * float(i) / float(n)
		var x := t * w * 0.5
		var y := my + (curve * (t * t - 0.4) if upper else curve * 0.6 * (t * t - 0.4))
		var o := (open_a * 0.5) * pow(maxf(1.0 - t * t, 0.0), 0.7)
		y += o if upper else -o
		pts.append(Vector3(x, y, 0.1066 - 6.4 * x * x))
	return pts

static func build_face(b: MeshBuilder, sp: Dictionary, expr: String) -> void:
	var e: Dictionary = EXPRESSIONS.get(expr, EXPRESSIONS["neutro"])
	var female: bool = sp.get("female", false)
	var skin_hex := String(sp.get("skin", "E8B796"))
	var skin := "skin:" + skin_hex
	var hair := "hair:" + String(sp.get("hair", "3B2314"))
	var ex := 0.034 if female else 0.036
	var ey := 1.652
	var es := float(e.eye)
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * ex, ey, 0.0)
		# globo ocular, íris e pupila
		b.ellipsoid("c:F4F2EF:0.3", c + Vector3(0, 0, 0.090), Vector3(0.0145, 0.0095, 0.008) * es, 4, 8)
		b.ellipsoid("c:5A3A22:0.3", c + Vector3(0, 0, 0.0965), Vector3(0.0072, 0.0072, 0.003) * es, 3, 8)
		b.ellipsoid("c:0A0807:0.2", c + Vector3(0, 0, 0.0985), Vector3(0.0035, 0.0035, 0.0015), 2, 6)
		# pálpebras
		var lid := float(e.lid)
		b.ellipsoid(skin, c + Vector3(0, 0.0140 * es - 0.012 * lid, 0.0905), Vector3(0.0165, 0.0098, 0.0095), 4, 8)
		var ck := float(e.cheek)
		if ck > 0.0:
			b.ellipsoid(skin, c + Vector3(0, -0.0112 + 0.0085 * ck, 0.0905), Vector3(0.0158, 0.0085, 0.0095), 3, 8)
		# sobrancelha (arqueada nas mulheres)
		var base := 1.684 if female else 1.680
		var inner_y := base + float(e.brow) + float(e.tilt)
		var outer_y := base + float(e.brow) - float(e.tilt)
		var th := 0.0036 if female else 0.0048
		var p_in := Vector3(sx * 0.014, inner_y, 0.1015)
		var p_out := Vector3(sx * 0.056, outer_y - (0.002 if female else 0.0), 0.0840)
		var p_mid := Vector3(sx * 0.036, (inner_y + outer_y) * 0.5 + (0.0032 if female else 0.0012), 0.0955)
		b.limb(hair, p_in, p_mid, th, th * 1.02, 4)
		b.limb(hair, p_mid, p_out, th * 1.02, th * 0.6, 4)
	# boca
	var w := float(e.w)
	var open_a := float(e.open)
	var curve := float(e.curve)
	var my := 1.5855
	var lipc := Color.html(skin_hex).lerp(Color.html("B04A55") if female else Color.html("A0524E"), 0.62 if female else 0.42)
	var lip := "c:" + lipc.to_html(false) + ":0.5"
	var up := _mouth_pts(w, curve, open_a, my, true, 6)
	var lo := _mouth_pts(w, curve, open_a, my, false, 6)
	if open_a >= 0.004:
		b.ellipsoid("c:2A0E10:0.8", Vector3(0, my + curve * -0.2, 0.0965), Vector3(w * 0.42, open_a * 0.5 + 0.0015, 0.006), 3, 8)
		if curve > 0.006:
			b.box("c:F2EFEA:0.3", Vector3(0, my - curve * 0.4 + open_a * 0.5 - 0.0018, 0.099), Vector3(w * 0.62, 0.0035, 0.003))
	for i in up.size() - 1:
		b.limb(lip, up[i] + Vector3(0, 0.0026, 0), up[i + 1] + Vector3(0, 0.0026, 0), 0.0040, 0.0040, 6)
		b.limb(lip, lo[i] + Vector3(0, -0.0034, 0), lo[i + 1] + Vector3(0, -0.0034, 0), 0.0050, 0.0050, 6)
	if open_a < 0.004:
		for i in up.size() - 1:
			b.limb("c:5A2B2B:0.7", up[i], up[i + 1], 0.0016, 0.0016, 4)
