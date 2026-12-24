extends RefCounted
## Orçamento e integridade da demonstração visual (sem renderizar): geometria, animações, esqueleto, assentos.

static func _tris(mesh: Mesh) -> int:
	var t := 0
	for i in mesh.get_surface_count():
		t += int(mesh.surface_get_array_len(i) / 3)
	return t

static func _scene_tris(n: Node) -> int:
	var t := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		t += _tris((n as MeshInstance3D).mesh)
	elif n is MultiMeshInstance3D:
		var mm := (n as MultiMeshInstance3D).multimesh
		t += _tris(mm.mesh) * mm.instance_count
	for c in n.get_children():
		t += _scene_tris(c)
	return t

static func _count(n: Node, cls: String) -> int:
	var c := 1 if n.is_class(cls) else 0
	for ch in n.get_children():
		c += _count(ch, cls)
	return c

static func run(t) -> void:
	Mats.tex_size = 128
	for lvl in 3:
		var prof := QualityProfile.settings(lvl)
		t.ok(prof.has("tex_size") and prof.has("interior_lights"), "perfil %d completo" % lvl)
	var prof := QualityProfile.settings(QualityProfile.Level.BALANCED)
	var b := Building.new()
	b.build(prof)
	t.ok(b.upper != null and b.roof != null, "zonas Upper e Roof existem (corte)")
	t.eq(b.bench_seats.size(), 48, "48 assentos no escritório do térreo")
	t.eq(b.doors.size(), 1, "uma porta automática")
	t.ok(b.interior_lights.size() >= 4, "luzes internas criadas")
	for k in ["door", "reception_front", "reception_staff", "meeting_door"]:
		t.ok(b.anchors.has(k), "âncora " + k)
	var tris := _scene_tris(b)
	t.ok(tris > 20000, "cena tem geometria (%d triângulos)" % tris)
	t.ok(tris < 450000, "orçamento de triângulos (físico, sem culling): %d < 450000" % tris)
	t.ok(_count(b, "MeshInstance3D") + _count(b, "MultiMeshInstance3D") < 80, "poucos nós de desenho (instâncias agrupadas)")
	# camadas de detalhe das bancadas: versão completa e versão leve
	var full := b.get_node_or_null("Bench_A_full") as MultiMeshInstance3D
	var lite := b.get_node_or_null("Bench_A_lite") as MultiMeshInstance3D
	t.ok(full != null and lite != null, "bancadas com LOD completo e leve")
	if full != null and lite != null:
		t.ok(full.visibility_range_end > 0.0 and lite.visibility_range_begin == full.visibility_range_end, "LOD das bancadas troca na mesma distância")
		t.ok(_tris(lite.multimesh.mesh) < _tris(full.multimesh.mesh), "LOD leve tem menos triângulos")
	b.free()
	# funcionário
	var h := Human.new()
	h.setup({"name": "Teste", "skin": "E8B796", "hair": "3B2314", "hair_style": "long", "glasses": true, "female": true}, 18.0)
	t.eq(h.skeleton.get_bone_count(), 17, "esqueleto com 17 ossos")
	for a in ["idle", "walk", "talk", "sit_type", "sit_talk"]:
		t.ok(h.anim.has_animation(a), "animação " + a)
	var tc := h.triangle_counts()
	t.ok(tc.x > tc.y and tc.y > 500, "LOD humano: alto %d > baixo %d" % [tc.x, tc.y])
	t.ok(tc.x < 9000, "humano alto < 9000 triângulos (%d)" % tc.x)
	var walk := h.anim.get_animation("walk")
	t.ok(walk.loop_mode == Animation.LOOP_LINEAR and absf(walk.length - 1.1) < 0.01, "caminhada em laço")
	# LOD de comportamento: pausa e retoma a animação sem perder o estado
	t.ok(h.animating and h.anim.speed_scale == 1.0, "humano nasce animando")
	h.set_animating(false)
	t.ok(not h.animating and h.anim.speed_scale == 0.0, "animação pausada fora da câmera")
	h.set_animating(true)
	t.ok(h.animating and h.anim.speed_scale == 1.0, "animação retomada")
	for lv in 3:
		t.ok(QualityProfile.settings(lv).has("human_anim_range"), "perfil %d tem alcance de animação" % lv)
	t.ok(float(QualityProfile.settings(0).human_anim_range) < float(QualityProfile.settings(2).human_anim_range), "Eco anima menos gente que Alto")
	h.free()
