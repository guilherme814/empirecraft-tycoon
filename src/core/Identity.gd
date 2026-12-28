class_name Identity
extends RefCounted
## Identidade visual da empresa (logotipo) e catálogo de decoração do escritório.
## Tudo vem de data/identity.json; combinações controladas, sem editor livre.

static func default_logo() -> Dictionary:
	return {"symbol": "shield", "c1": "ff9a2e", "c2": "1b2036", "style": "caps", "shape": "round", "pattern": "none", "grad": "flat"}

static func default_decor() -> Dictionary:
	return {"desk": "white", "chair": "common", "pc": "single", "light": "warm", "deco": "plants"}

static func _ids(arr: Array) -> Array:
	var out: Array = []
	for x in arr:
		out.append(str(x.id))
	return out

static func clean_logo(d: Dictionary) -> Dictionary:
	var out := default_logo()
	var cat := GameData.identity()
	if _ids(cat.symbols).has(str(d.get("symbol", ""))):
		out.symbol = str(d.symbol)
	for k in ["c1", "c2"]:
		if (cat.colors as Array).has(str(d.get(k, ""))):
			out[k] = str(d[k])
	if _ids(cat.styles).has(str(d.get("style", ""))):
		out.style = str(d.style)
	for pair in [["shape", "shapes"], ["pattern", "patterns"], ["grad", "grads"]]:
		if _ids(cat.get(pair[1], [])).has(str(d.get(pair[0], ""))):
			out[pair[0]] = str(d[pair[0]])
	return out

static func clean_decor(d: Dictionary) -> Dictionary:
	var out := default_decor()
	for g in GameData.identity().decor:
		var opts := _ids(g.options)
		if opts.has(str(d.get(g.group, ""))):
			out[str(g.group)] = str(d[g.group])
	return out

static func option_cost(group: String, id: String) -> float:
	for g in GameData.identity().decor:
		if g.group == group:
			for o in g.options:
				if o.id == id:
					return float(o.cost)
	return 0.0

static func change_cost(old_logo: Dictionary, new_logo: Dictionary, old_decor: Dictionary, new_decor: Dictionary) -> float:
	var t := 0.0
	if old_logo != new_logo:
		t += float(GameData.identity().logo_fee)
	for g in GameData.identity().decor:
		var k: String = g.group
		if str(old_decor.get(k, "")) != str(new_decor.get(k, "")):
			t += option_cost(k, str(new_decor.get(k, "")))
	return t

static func color(hex: String) -> Color:
	return Color(hex)

## Contorno do símbolo em coordenadas -1..1 (y para baixo).
static func points(symbol: String) -> PackedVector2Array:
	match symbol:
		"shield":
			return PackedVector2Array([Vector2(-0.8, -0.85), Vector2(0.8, -0.85), Vector2(0.8, 0.05), Vector2(0, 0.95), Vector2(-0.8, 0.05)])
		"hexagon":
			return _ngon(6, 0.95, -PI / 2.0)
		"diamond":
			return PackedVector2Array([Vector2(0, -1), Vector2(0.8, 0), Vector2(0, 1), Vector2(-0.8, 0)])
		"circle":
			return _ngon(20, 0.95, 0.0)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var r := 0.98 if i % 2 == 0 else 0.42
				var a := -PI / 2.0 + TAU * float(i) / 10.0
				pts.append(Vector2(cos(a) * r, sin(a) * r))
			return pts
		"bolt":
			return PackedVector2Array([Vector2(0.2, -1), Vector2(-0.6, 0.15), Vector2(-0.05, 0.15), Vector2(-0.25, 1), Vector2(0.6, -0.2), Vector2(0.05, -0.2)])
		"triangle":
			return PackedVector2Array([Vector2(0, -0.95), Vector2(0.95, 0.8), Vector2(-0.95, 0.8)])
		"pentagon":
			return _ngon(5, 0.97, -PI / 2.0)
		"octagon":
			return _ngon(8, 0.95, PI / 8.0)
		"arrow":
			return PackedVector2Array([Vector2(0, -1), Vector2(0.85, 0.0), Vector2(0.38, 0.0), Vector2(0.38, 0.95), Vector2(-0.38, 0.95), Vector2(-0.38, 0.0), Vector2(-0.85, 0.0)])
		"cross":
			return PackedVector2Array([Vector2(-0.3, -0.95), Vector2(0.3, -0.95), Vector2(0.3, -0.3), Vector2(0.95, -0.3), Vector2(0.95, 0.3), Vector2(0.3, 0.3), Vector2(0.3, 0.95), Vector2(-0.3, 0.95), Vector2(-0.3, 0.3), Vector2(-0.95, 0.3), Vector2(-0.95, -0.3), Vector2(-0.3, -0.3)])
		"chevron":
			return PackedVector2Array([Vector2(-0.9, -0.9), Vector2(-0.1, -0.9), Vector2(0.9, 0.0), Vector2(-0.1, 0.9), Vector2(-0.9, 0.9), Vector2(0.1, 0.0)])
		"play":
			return PackedVector2Array([Vector2(-0.7, -0.95), Vector2(0.95, 0.0), Vector2(-0.7, 0.95)])
		"mono_m":
			return _pts([-0.95, 0.9, -0.95, -0.9, -0.5, -0.9, 0, 0, 0.5, -0.9, 0.95, -0.9, 0.95, 0.9, 0.55, 0.9, 0.55, -0.2, 0.15, 0.55, -0.15, 0.55, -0.55, -0.2, -0.55, 0.9])
		"mono_e":
			return _pts([-0.9, -0.9, 0.9, -0.9, 0.9, -0.5, -0.5, -0.5, -0.5, -0.2, 0.6, -0.2, 0.6, 0.2, -0.5, 0.2, -0.5, 0.5, 0.9, 0.5, 0.9, 0.9, -0.9, 0.9])
		"mono_t":
			return _pts([-0.95, -0.9, 0.95, -0.9, 0.95, -0.5, 0.3, -0.5, 0.3, 0.95, -0.3, 0.95, -0.3, -0.5, -0.95, -0.5])
		"snake":
			return _pts([0.9, -0.9, -0.5, -0.9, -0.9, -0.5, -0.9, -0.1, -0.5, 0.2, 0.4, 0.2, 0.4, 0.5, -0.9, 0.5, -0.9, 0.9, 0.5, 0.9, 0.9, 0.5, 0.9, 0.1, 0.5, -0.2, -0.4, -0.2, -0.4, -0.5, 0.9, -0.5])
		"gem":
			return _pts([-0.5, -0.9, 0.5, -0.9, 0.95, -0.2, 0, 0.95, -0.95, -0.2])
		"drop":
			var dp := PackedVector2Array([Vector2(0, -1.0)])
			for i in 19:
				var a := deg_to_rad(-40.0 + 260.0 * float(i) / 18.0)
				dp.append(Vector2(cos(a) * 0.7, 0.28 + sin(a) * 0.7))
			return dp
		"wave":
			return _pts([-0.95, -0.2, -0.5, -0.7, 0, -0.2, 0.5, -0.7, 0.95, -0.2, 0.95, 0.4, 0.5, -0.1, 0, 0.4, -0.5, -0.1, -0.95, 0.4])
		"peak":
			return _pts([-0.95, 0.8, -0.35, -0.5, 0, 0.05, 0.35, -0.95, 0.95, 0.8])
		"crown":
			return PackedVector2Array([Vector2(-0.9, 0.7), Vector2(-0.9, -0.5), Vector2(-0.45, 0.0), Vector2(0, -0.8), Vector2(0.45, 0.0), Vector2(0.9, -0.5), Vector2(0.9, 0.7)])
		"apple_mark":
			return _pts([-0.08, -0.78, 0.10, -0.98, 0.42, -0.92, 0.25, -0.68, 0.56, -0.72, 0.84, -0.36, 0.80, 0.28, 0.54, 0.78, 0.16, 0.94, 0.00, 0.82, -0.18, 0.94, -0.56, 0.78, -0.82, 0.28, -0.84, -0.34, -0.58, -0.70, -0.28, -0.70])
		"orbit_mark":
			return _pts([-0.95, -0.35, -0.76, -0.74, 0.72, 0.28, 0.95, 0.35, 0.76, 0.74, -0.72, -0.28])
		"spark_mark":
			return _pts([0.0, -1.0, 0.22, -0.22, 0.95, 0.0, 0.22, 0.22, 0.0, 1.0, -0.22, 0.22, -0.95, 0.0, -0.22, -0.22])
		"window_mark":
			return _pts([-0.9, -0.9, -0.08, -0.9, -0.08, -0.08, 0.9, -0.08, 0.9, 0.9, 0.08, 0.9, 0.08, 0.08, -0.9, 0.08])
		"mi_mark":
			return _pts([-0.95, 0.9, -0.95, -0.9, -0.48, -0.9, 0.0, -0.12, 0.42, -0.9, 0.95, -0.9, 0.95, 0.9, 0.48, 0.9, 0.48, -0.12, 0.0, 0.72, -0.48, -0.12, -0.48, 0.9])
		"petal_mark":
			return _pts([0.0, -0.98, 0.22, -0.54, 0.62, -0.78, 0.53, -0.28, 0.98, 0.0, 0.53, 0.28, 0.62, 0.78, 0.22, 0.54, 0.0, 0.98, -0.22, 0.54, -0.62, 0.78, -0.53, 0.28, -0.98, 0.0, -0.53, -0.28, -0.62, -0.78, -0.22, -0.54])
		"wave_mark":
			return _pts([-0.95, -0.18, -0.65, -0.68, -0.28, -0.25, 0.0, -0.68, 0.32, -0.25, 0.68, -0.68, 0.95, -0.18, 0.58, 0.48, 0.3, 0.02, 0.0, 0.48, -0.3, 0.02, -0.58, 0.48])
		"circuit_mark":
			return _pts([-0.52, -0.9, 0.52, -0.9, 0.9, -0.52, 0.9, 0.52, 0.52, 0.9, -0.52, 0.9, -0.9, 0.52, -0.9, -0.52])
		"eye_mark":
			return _pts([-1.0, 0.0, -0.62, -0.52, 0.0, -0.82, 0.62, -0.52, 1.0, 0.0, 0.62, 0.52, 0.0, 0.82, -0.62, 0.52])
		"controller_mark":
			return _pts([-0.95, -0.12, -0.72, -0.62, -0.22, -0.66, -0.08, -0.36, 0.08, -0.36, 0.22, -0.66, 0.72, -0.62, 0.95, -0.12, 0.78, 0.68, 0.45, 0.78, 0.2, 0.38, -0.2, 0.38, -0.45, 0.78, -0.78, 0.68])
		"pixel_mark":
			return _pts([-0.9, -0.9, -0.18, -0.9, -0.18, -0.42, 0.18, -0.42, 0.18, -0.9, 0.9, -0.9, 0.9, -0.18, 0.42, -0.18, 0.42, 0.18, 0.9, 0.18, 0.9, 0.9, 0.18, 0.9, 0.18, 0.42, -0.18, 0.42, -0.18, 0.9, -0.9, 0.9, -0.9, 0.18, -0.42, 0.18, -0.42, -0.18, -0.9, -0.18])
		"plus_mark":
			return _pts([-0.28, -0.95, 0.28, -0.95, 0.28, -0.28, 0.95, -0.28, 0.95, 0.28, 0.28, 0.28, 0.28, 0.95, -0.28, 0.95, -0.28, 0.28, -0.95, 0.28, -0.95, -0.28, -0.28, -0.28])
		"lenovo_mark":
			return _pts([-0.82, -0.95, -0.24, -0.95, -0.24, 0.45, 0.88, 0.45, 0.88, 0.95, -0.82, 0.95])
		"aperture_mark":
			return _pts([0.0, -0.98, 0.52, -0.52, 0.98, -0.16, 0.68, 0.45, 0.52, 0.9, -0.16, 0.78, -0.68, 0.45, -0.98, -0.16, -0.52, -0.52])
	return _ngon(6, 0.95, -PI / 2.0)

static func _pts(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(float(flat[i]), float(flat[i + 1])))
	return out

static func _ngon(n: int, r: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := rot + TAU * float(i) / float(n)
		pts.append(Vector2(cos(a) * r, sin(a) * r))
	return pts

## Nome conforme o estilo tipográfico.
static func format_name(name: String, style: String) -> String:
	match style:
		"caps": return name.to_upper()
		"lower": return name.to_lower()
		"wide":
			var out := ""
			for ch in name.to_upper():
				out += str(ch) + "\u2009"
			return out.strip_edges()
		_: return name

## Logotipo vetorial próprio para cada concorrente. As formas são originais e data-driven.
static func brand_logo(name: String) -> Dictionary:
	var brands: Dictionary = GameData.brand_logos().get("brands", {})
	if brands.has(name):
		return (brands[name] as Dictionary).duplicate(true)
	var fallback := default_logo()
	fallback["symbol"] = "hexagon"
	fallback["c1"] = Color.from_hsv(float(abs(name.hash()) % 360) / 360.0, 0.55, 0.85).to_html(false)
	fallback["c2"] = "1b2036"
	return fallback

static func brand_color(name: String) -> Color:
	return Color(str(brand_logo(name).get("c1", "d7dbe4")))
