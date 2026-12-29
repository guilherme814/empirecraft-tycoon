extends RefCounted
## Aparência dos personagens: paletas, aparência determinística, expressões, orçamento de triângulos e geometria sã.

static func _finite_mesh(m: Mesh) -> bool:
	for i in m.get_surface_count():
		var arr: Array = m.surface_get_arrays(i)
		for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z)):
				return false
	return true

static func _tris(m: Mesh) -> int:
	var t := 0
	for i in m.get_surface_count():
		t += int(m.surface_get_array_len(i) / 3)
	return t

static func _make(spec: Dictionary) -> Human:
	var h := Human.new()
	h.setup(spec, 18.0)
	return h

static func run(t) -> void:
	Mats.tex_size = 128
	_palettes(t)
	_complete(t)
	_geometry(t)
	_expressions(t)
	_combos(t)

static func _palettes(t) -> void:
	t.eq(HumanLook.PALETTE_M.size(), 5, "paleta masculina da ficha: 5 cores")
	t.eq(HumanLook.PALETTE_F.size(), 6, "paleta feminina da ficha: 6 cores")
	t.eq(HumanLook.PALETTE_M_NAMES.size(), HumanLook.PALETTE_M.size(), "nomes da paleta masculina")
	t.eq(HumanLook.PALETTE_F_NAMES.size(), HumanLook.PALETTE_F.size(), "nomes da paleta feminina")
	for hx in HumanLook.PALETTE_M + HumanLook.PALETTE_F:
		t.ok(String(hx).length() == 6 and String(hx).is_valid_hex_number(false), "cor válida " + String(hx))
	for hx in HrCatalog.TOPS:
		t.ok(HumanLook.PALETTE_M.has(hx) or HumanLook.PALETTE_F.has(hx), "roupa do RH está na paleta: " + String(hx))
	t.eq(HrCatalog.TOPS.size(), 8, "RH mantém 8 roupas (a semente dos sorteios não muda)")
	t.eq(HrCatalog.PANTS.size(), 5, "RH mantém 5 calças (a semente dos sorteios não muda)")
	t.ok(HumanLook.shade("808080", 0.2) != HumanLook.shade("808080", -0.2), "shade clareia e escurece")

static func _complete(t) -> void:
	var a := HumanLook.complete({"name": "Lucas"})
	var b := HumanLook.complete({"name": "Lucas"})
	t.ok(a == b, "aparência é determinística para o mesmo nome")
	t.ok(a.has("shoes") and a.has("sole") and a.has("belt"), "sapato, sola e cinto têm padrão")
	t.eq(a.badge, true, "funcionário recebe crachá")
	t.eq(HumanLook.complete({"name": "Carlos", "employee": false}).badge, false, "visitante não tem crachá")
	t.eq(HumanLook.complete({"name": "Pedro", "lanyard": true, "employee": false}).badge, true, "lanyard antigo vira crachá")
	t.eq(HumanLook.complete({"name": "Teste", "rolled": false}).rolled, false, "o que o chamador definiu vale")
	var fem := HumanLook.complete({"name": "Ana", "female": true})
	t.ok(fem.has("earrings") and fem.has("freckles") and fem.has("bracelet"), "mulher recebe brinco, sardas e pulseira (sim ou não)")
	t.ok(not fem.has("stubble") and not fem.has("logo"), "barba rala e logotipo são só do estilo masculino")
	t.eq(String(HumanLook.complete({"name": "Z", "hair_style": "bald"}).hair_style), "bald", "estilo careca é mantido")
	# variedade: nem todos iguais, nem nenhum
	var stub := 0
	var wavy := 0
	var earr := 0
	for i in 60:
		var m := HumanLook.complete({"name": "Func %d" % i})
		if m.stubble:
			stub += 1
		if String(m.get("hair_style", "short")) == "wavy":
			wavy += 1
		var f := HumanLook.complete({"name": "Func %d" % i, "female": true})
		if f.earrings:
			earr += 1
	t.ok(stub > 8 and stub < 45, "barba rala varia entre funcionários (%d de 60)" % stub)
	t.ok(wavy > 20, "cabelo ondulado aparece (%d de 60)" % wavy)
	t.ok(earr > 8 and earr < 45, "brincos variam (%d de 60)" % earr)

static func _geometry(t) -> void:
	var rings := [[0.0, 0, 0, 0.1, 0.1], [0.1, 0, 0, 0.12, 0.12], [0.2, 0, 0, 0.1, 0.1]]
	var b := MeshBuilder.new()
	b.loft("c:808080", rings, 8)
	t.eq(b.triangle_count(), 2 * 8 * 2, "loft: 2 faixas x 8 segmentos x 2 triângulos")
	var b2 := MeshBuilder.new()
	b2.loft("c:808080", rings, 8, {"cap_top": true, "cap_bot": true})
	t.eq(b2.triangle_count(), 32 + 16, "loft com as duas tampas")
	var b3 := MeshBuilder.new()
	b3.loft("c:808080", [[-0.1, 0, 0, 0.1, 0.1], [0.0, 0, 0, 0.1, 0.1], [0.1, 0, 0, 0.12, 0.12], [0.2, 0, 0, 0.1, 0.1], [0.3, 0, 0, 0.1, 0.1]], 8, {"pads": true})
	t.eq(b3.triangle_count(), 2 * 8 * 2, "pads: o primeiro e o último anel só suavizam as normais")
	var b4 := MeshBuilder.new()
	b4.loft("c:808080", rings, 4, {"a_from": [0.0, 0.0, 0.0], "a_to": [PI, PI, PI]})
	t.eq(b4.triangle_count(), 2 * 4 * 2, "painel parcial usa só o ângulo pedido")
	# normais apontam para fora
	var mesh := b.build()
	var arr: Array = mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var out := true
	for i in vs.size():
		if Vector3(vs[i].x, 0, vs[i].z).normalized().dot(ns[i]) < 0.5:
			out = false
	t.ok(out, "normais do loft apontam para fora do eixo")
	var tb := MeshBuilder.new()
	tb.torus("c:808080", Vector3.ZERO, 0.03, 0.005, 10, 4)
	t.eq(tb.triangle_count(), 10 * 4 * 2, "argola: segmentos x tubo x 2")
	var r := HumanLook.ring_at(rings, 0.05)
	t.near(float(r[3]), 0.11, "ring_at interpola o raio")
	t.near(float(r[0]), 0.05, "ring_at devolve o y pedido")
	t.eq(HumanLook.smooth(rings, 2).size(), 2 * 2 + 1, "smooth subdivide cada faixa em 2")
	t.eq(HumanLook.slice(rings, 0.05, 0.15).size(), 2 + 1 + 2, "slice: 2 pads + anel interior + 2 pontas = 5")

static func _expressions(t) -> void:
	t.eq(HumanLook.expression_names().size(), 6, "seis expressões, como na ficha")
	for n in ["neutro", "sorriso", "concentrado", "surpreso", "preocupado", "determinado"]:
		t.ok(HumanLook.EXPRESSIONS.has(n) and HumanLook.EXPRESSION_LABELS.has(n), "expressão " + n)
	var h := _make({"name": "Lucas"})
	var base := _tris(h._face.mesh)
	t.ok(base > 100, "rosto tem geometria (%d)" % base)
	t.eq(h.expression, "neutro", "nasce neutro")
	h.set_expression("surpreso")
	t.eq(h.expression, "surpreso", "set_expression muda a expressão")
	t.ok(_tris(h._face.mesh) != base, "boca aberta muda a malha do rosto")
	var has_cavity := func(m: Mesh) -> bool:
		for i in m.get_surface_count():
			if m.surface_get_name(i) == "c:2A0E10:0.8":
				return true
		return false
	t.ok(has_cavity.call(h._face.mesh), "surpreso mostra o interior da boca")
	h.set_expression("neutro")
	t.ok(not has_cavity.call(h._face.mesh), "neutro tem a boca fechada")
	h.set_expression("surpreso")
	h.set_expression("inexistente")
	t.eq(h.expression, "surpreso", "expressão inválida é ignorada")
	h.clear_expression()
	t.eq(h.expression, "neutro", "clear_expression volta ao automático")
	# automático: acompanha a animação
	h.play("sit_type")
	t.eq(h.expression, "concentrado", "digitando = concentrado")
	h.play("talk")
	t.eq(h.expression, "sorriso", "conversando = sorriso")
	h.play("idle")
	t.eq(h.expression, "neutro", "parado = neutro")
	h.set_expression("preocupado")
	h.play("sit_type")
	t.eq(h.expression, "preocupado", "expressão fixa não é trocada pela animação")
	# todas as expressões geram malha sã, e as diferentes são mesmo diferentes
	var seen := {}
	for n in HumanLook.expression_names():
		h.set_expression(String(n))
		t.ok(_finite_mesh(h._face.mesh), "malha finita: " + String(n))
		var sig := "%d:%s" % [_tris(h._face.mesh), str(h._face.mesh.get_aabb())]
		seen[sig] = true
	t.ok(seen.size() >= 4, "as expressões produzem rostos distintos (%d variantes)" % seen.size())
	t.ok(h._face_att != null and h._face_att.bone_name == "Head", "rosto preso ao osso da cabeça")
	var tc := h.triangle_counts()
	t.ok(tc.x > _tris(h._hi.mesh), "contagem de triângulos inclui o rosto")
	h.free()

static func _combos(t) -> void:
	var styles := ["short", "long", "bun", "wavy", "messy_bun", "bald"]
	var worst := 0
	var worst_lo := 1 << 30
	var n := 0
	for female in [false, true]:
		for jacket in [false, true]:
			for st in styles:
				var sp := {"name": "N%d" % n, "female": female, "hair_style": st, "skin": "C68E6B", "hair": "2A1A12", "top": "1F2A44", "pants": "15171C", "hair_keep": true,
					"rolled": n % 2 == 0, "watch": "L" if n % 3 == 0 else "", "badge": true, "glasses": n % 4 == 0, "beard": n % 5 == 0,
					"stubble": n % 2 == 1, "freckles": female, "earrings": female, "bracelet": female, "logo": not female, "tie": "8C1D2B" if (jacket and not female) else ""}
				if jacket:
					sp["jacket"] = "15171C"
				var h := _make(sp)
				var tc := h.triangle_counts()
				worst = maxi(worst, tc.x)
				worst_lo = mini(worst_lo, tc.y)
				t.ok(tc.x < 9000, "orçamento alto %s/%s/%s: %d < 9000" % ["F" if female else "M", "paleto" if jacket else "camisa", st, tc.x])
				t.ok(tc.y >= 500 and tc.y < tc.x, "LOD baixo menor que o alto: %d < %d" % [tc.y, tc.x])
				t.ok(_finite_mesh(h._hi.mesh) and _finite_mesh(h._lo.mesh), "malhas finitas")
				var bb := h._hi.mesh.get_aabb()
				t.ok(bb.size.y > 1.6 and bb.size.y < 1.95, "altura plausível (%.2f m)" % bb.size.y)
				t.ok(bb.size.x > 0.35 and bb.size.x < 0.62, "largura plausível (%.2f m)" % bb.size.x)
				h.free()
				n += 1
	t.ok(worst < 9000, "pior caso do humano alto: %d triângulos" % worst)
	t.ok(worst_lo >= 500, "menor LOD baixo: %d triângulos" % worst_lo)
