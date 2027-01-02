extends RefCounted
## Iluminação (Fase 2): temperatura de cor, luz natural neutra, luz interna por ambiente e sombras por perfil.
## Confere os números de `LightingProfile` e o liga/desliga independente de cada ambiente no prédio.

static func run(t) -> void:
	_kelvin(t)
	_rooms(t)
	_natural(t)
	_shadows(t)
	_building_rooms(t)
	_glass(t)
	_bounce(t)
	_pbr(t)
	_room_emit(t)

static func _kelvin(t) -> void:
	var c35 := LightingProfile.kelvin_color(3500.0)
	var c45 := LightingProfile.kelvin_color(4500.0)
	var c66 := LightingProfile.kelvin_color(6600.0)
	t.near(c35.r, 1.0, "3500 K: o vermelho é o canal maior")
	t.ok(c35.g < 1.0 and c35.b < c35.g, "3500 K é amarelada (R > G > B)")
	t.ok(c35.b < c45.b and c45.b < c66.b, "quanto maior o Kelvin, mais azul")
	t.ok(LightingProfile.blue_ratio(c35) < LightingProfile.blue_ratio(c45), "azul/vermelho sobe com o Kelvin")
	t.ok(absf(c66.r - c66.b) < 0.02 and absf(c66.g - c66.b) < 0.02, "6600 K é o branco neutro")
	t.ok(LightingProfile.blue_ratio(LightingProfile.kelvin_color(9000.0)) > 1.05, "9000 K é azulada")
	for k in [1000.0, 2700.0, 5600.0, 15000.0]:
		var c := LightingProfile.kelvin_color(k)
		t.ok(maxf(c.r, maxf(c.g, c.b)) <= 1.0001 and minf(c.r, minf(c.g, c.b)) >= 0.0, "cor de %d K dentro de 0..1" % int(k))

static func _rooms(t) -> void:
	var rooms := LightingProfile.rooms()
	t.ok(rooms.size() >= 9, "há um ambiente por luz interna (%d)" % rooms.size())
	var ids := {}
	for r in rooms:
		var id := String(r.id)
		t.ok(not ids.has(id), "id de ambiente único: " + id)
		ids[id] = true
		var k := float(r.kelvin)
		t.ok(k >= LightingProfile.K_INTERIOR_MIN and k <= LightingProfile.K_INTERIOR_MAX, "%s: %d K entre 3500 e 4500" % [id, int(k)])
		t.ok(float(r.energy) > 0.0 and float(r.range) > 0.0, "%s: energia e alcance positivos" % id)
		t.ok(LightingProfile.blue_ratio(LightingProfile.kelvin_color(k)) < 0.9, "%s: a luz é quente, não azulada" % id)
	# o perfil Eco usa as primeiras luzes: as quatro primeiras têm que cobrir recepção, showroom, reunião e um escritório
	var eco := QualityProfile.settings(QualityProfile.Level.ECO)
	t.ok(int(eco.interior_lights) <= rooms.size(), "Eco não pede mais luzes do que há ambientes")
	for i in int(eco.interior_lights):
		t.ok(String(rooms[i].id) in ["recepcao", "showroom", "reuniao", "escritorio_a"], "Eco mantém os ambientes principais (%s)" % rooms[i].id)

static func _natural(t) -> void:
	var day := LightingProfile.natural(0.0)
	var night := LightingProfile.natural(1.0)
	# luz natural neutra: sem azul no sol, no preenchimento, no ambiente e na névoa
	t.ok(LightingProfile.blue_ratio(day.sun_color) > 0.8 and LightingProfile.blue_ratio(day.sun_color) <= 1.0, "sol do dia neutro (%.2f)" % LightingProfile.blue_ratio(day.sun_color))
	t.ok(LightingProfile.blue_ratio(day.fill_color) <= 1.03, "preenchimento dos personagens não é azulado")
	t.ok(LightingProfile.blue_ratio(day.ambient_color) <= 1.0, "cor do ambiente neutra ou levemente quente")
	t.ok(LightingProfile.blue_ratio(day.fog_color) <= 1.1, "névoa do dia quase neutra")
	# o ambiente efetivo (cor neutra + parte do céu) não pode pintar a cena de azul: era 1,34 com o céu inteiro
	var amb := LightingProfile.effective_ambient(day)
	t.ok(LightingProfile.blue_ratio(amb) <= 1.10, "ambiente efetivo do dia: azul/vermelho %.2f <= 1,10" % LightingProfile.blue_ratio(amb))
	t.ok(float(day.ambient_sky) <= 0.5, "o céu contribui com no máximo metade do ambiente")
	# a noite é escura e o luar continua levemente frio, mas sem azul saturado (com o céu inteiro daria 2,0)
	var amb_n := LightingProfile.effective_ambient(night)
	t.ok(LightingProfile.blue_ratio(amb_n) <= 1.3, "ambiente da noite sem azul saturado (%.2f <= 1,3)" % LightingProfile.blue_ratio(amb_n))
	t.ok(float(night.sun_energy) < float(day.sun_energy) * 0.2, "a lua é bem mais fraca que o sol")
	t.ok(float(night.interior) > float(day.interior), "as luzes internas sobem à noite")
	t.ok(float(night.fill_energy) > float(day.fill_energy), "o preenchimento dos personagens sobe à noite")
	# transição contínua entre dia e noite
	var mid := LightingProfile.natural(0.5)
	t.ok(float(mid.sun_energy) < float(day.sun_energy) and float(mid.sun_energy) > float(night.sun_energy), "meio do caminho entre dia e noite")
	t.ok(LightingProfile.natural(-3.0).sun_energy == day.sun_energy and LightingProfile.natural(9.0).sun_energy == night.sun_energy, "hora fora de 0..1 é limitada")
	# o fim de tarde do menu continua quente, só no menu e só de dia
	var golden := LightingProfile.natural(0.0, 1.0)
	t.ok(LightingProfile.blue_ratio(golden.sun_color) < 0.7, "fim de tarde do menu é quente")
	t.ok(float(golden.sun_energy) > float(day.sun_energy), "sol do fim de tarde mais forte")
	t.ok(LightingProfile.natural(1.0, 1.0).sun_energy == night.sun_energy, "de noite o fim de tarde não aparece")
	t.near(LightingProfile.CONTRAST, 1.04, "contraste moderado", 0.05)
	t.ok(LightingProfile.CONTRAST <= 1.08 and LightingProfile.SATURATION <= 1.05, "pós-processamento moderado")

static func _shadows(t) -> void:
	var eco := LightingProfile.shadows(QualityProfile.Level.ECO)
	var bal := LightingProfile.shadows(QualityProfile.Level.BALANCED)
	var high := LightingProfile.shadows(QualityProfile.Level.HIGH)
	t.ok(int(eco.filter) <= int(bal.filter) and int(bal.filter) < int(high.filter), "o filtro de sombra melhora com o perfil")
	t.ok(float(eco.blur) <= float(bal.blur) and float(bal.blur) < float(high.blur), "o desfoque da sombra cresce com o perfil")
	t.ok(float(high.opacity) < float(bal.opacity) and float(bal.opacity) < float(eco.opacity), "o perfil alto deixa mais luz entrar na sombra")
	for s in [eco, bal, high]:
		t.ok(int(s.filter) >= 1 and int(s.filter) <= 5, "filtro de sombra válido (1 a 5)")
		t.ok(float(s.opacity) > 0.5 and float(s.opacity) <= 1.0, "sombra nunca some nem fica transparente demais")
	t.ok(int(bal.filter) >= 2, "o perfil equilibrado já usa sombra suave")

static func _building_rooms(t) -> void:
	Mats.tex_size = 128
	var b := Building.new()
	b.build(QualityProfile.settings(QualityProfile.Level.HIGH))
	var n := b.room_lights.size()
	t.eq(n, LightingProfile.rooms().size(), "no perfil Alto todo ambiente tem a sua luz")
	t.ok(b.room_light_on("escritorio_a") and b.room_light_on("recepcao"), "as luzes começam ligadas")
	var rec: OmniLight3D = b.room_lights["recepcao"].light
	var esc: OmniLight3D = b.room_lights["escritorio_a"].light
	var e_rec := rec.light_energy
	t.ok(e_rec > 0.0 and esc.light_energy > 0.0, "luzes acesas têm energia")
	t.ok(LightingProfile.blue_ratio(esc.light_color) < 0.9, "a luz do escritório é quente (%.2f)" % LightingProfile.blue_ratio(esc.light_color))
	# independência: apagar um ambiente não mexe nos outros
	t.ok(b.set_room_light("escritorio_a", false), "apagar um ambiente existente devolve verdadeiro")
	t.ok(not b.room_light_on("escritorio_a") and esc.light_energy == 0.0 and not esc.visible, "o escritório A apagou")
	t.ok(b.room_light_on("recepcao") and rec.light_energy == e_rec and rec.visible, "a recepção continua como estava")
	t.ok(b.room_light_on("escritorio_b"), "o escritório B continua aceso")
	# a escala (noite) vale para as acesas e não acende as apagadas
	b.set_interior_energy(1.5)
	t.near(rec.light_energy, e_rec * 1.5, "à noite a recepção sobe 50%")
	t.ok(esc.light_energy == 0.0, "à noite a luz apagada continua apagada")
	b.set_room_light("escritorio_a", true)
	t.ok(esc.light_energy > 0.0 and esc.visible, "religar devolve a energia da hora atual")
	t.ok(not b.set_room_light("nao_existe", false), "ambiente inexistente devolve falso")
	# os LEDs do forro são criados por ambiente e acompanham o liga/desliga da luz dele
	var led_a := Mats.m("emit_room:escritorio_a")
	var led_b := Mats.m("emit_room:escritorio_b")
	var on_a := led_a.emission_energy_multiplier
	b.set_room_light("escritorio_a", false)
	t.ok(led_a.emission_energy_multiplier < on_a * 0.1, "apagar a luz do escritório A apaga o LED dele")
	t.ok(led_b.emission_energy_multiplier > on_a * 0.5, "o LED do escritório B continua aceso")
	b.set_room_light("escritorio_a", true)
	t.near(led_a.emission_energy_multiplier, on_a, "religar a luz religa o LED")
	var strips := 0
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for si in mesh.get_surface_count():
			var sm := mesh.surface_get_material(si)
			if sm != null and String(sm.resource_name).begins_with("emit_room:"):
				strips += 1
	t.ok(strips >= 3, "o prédio usa os LEDs por ambiente (%d superfícies)" % strips)
	b.free()
	# perfil Eco: só alguns ambientes têm luz; os outros respondem falso, sem erro
	var eco := Building.new()
	eco.build(QualityProfile.settings(QualityProfile.Level.ECO))
	t.ok(eco.room_lights.size() == int(QualityProfile.settings(QualityProfile.Level.ECO).interior_lights), "Eco cria só as luzes do perfil")
	t.ok(not eco.set_room_light("andar_b", false), "ambiente sem luz no Eco devolve falso")
	eco.free()

static func _glass(t) -> void:
	var near := LightingProfile.glass(4.0, 0.0)
	var far := LightingProfile.glass(90.0, 0.0)
	t.ok(float(near.alpha) < float(far.alpha), "vidro perto é mais transparente que longe (%.2f < %.2f)" % [near.alpha, far.alpha])
	t.ok(float(near.specular) < float(far.specular), "o reflexo do vidro cresce com a distância")
	t.ok(float(near.rough) > float(far.rough), "vidro longe é mais liso (espelho suave)")
	t.ok(float(near.dark_alpha) < float(far.dark_alpha), "vidro escuro segue a mesma regra")
	t.near(float(LightingProfile.glass(LightingProfile.GLASS_NEAR, 0.0).alpha), float(near.alpha), "no limite perto já é o vidro mais transparente")
	t.near(float(LightingProfile.glass(LightingProfile.GLASS_FAR, 0.0).alpha), float(far.alpha), "no limite longe já é o vidro mais opaco")
	var prev := -1.0
	var mono := true
	for i in 30:
		var a := float(LightingProfile.glass(float(i) * 3.0, 0.0).alpha)
		if a < prev - 0.0001:
			mono = false
		prev = a
	t.ok(mono, "a opacidade do vidro nunca diminui com a distância (sem saltos)")
	var day_far := LightingProfile.glass(60.0, 0.0)
	var night_far := LightingProfile.glass(60.0, 1.0)
	t.ok(float(night_far.alpha) < float(day_far.alpha), "à noite, por fora, o vidro deixa ver o interior aceso")
	t.near(float(LightingProfile.glass(4.0, 1.0).alpha), float(LightingProfile.glass(4.0, 0.0).alpha), "por dentro a noite não muda o vidro")
	for d in [0.0, 14.0, 40.0, 60.0, 500.0]:
		var g := LightingProfile.glass(d, 0.5)
		t.ok(float(g.alpha) > 0.0 and float(g.alpha) < 1.0 and float(g.dark_alpha) < 1.0 and float(g.specular) <= 1.0, "valores do vidro válidos a %d m" % int(d))
	Mats.clear()
	Mats.set_glass_view(far)
	t.near(Mats.m("glass").albedo_color.a, float(far.alpha), "Mats aplica a opacidade do vidro claro")
	t.near(Mats.m("glass_dark").albedo_color.a, float(far.dark_alpha), "Mats aplica a opacidade do vidro escuro")
	Mats.set_glass_view(near)
	t.near(Mats.m("glass").albedo_color.a, float(near.alpha), "Mats volta ao vidro transparente perto")
	t.near(Mats.m("glass").metallic_specular, float(near.specular), "Mats aplica o reflexo")
	Mats.clear()

static func _bounce(t) -> void:
	# rebote do piso: o chão do dia é quente (bege), e o ambiente efetivo continua neutro
	var w := LightingProfile.natural(0.0, 0.0)
	var gh: Color = w.ground_horizon
	t.ok(gh.r > gh.b, "o rebote do piso de dia é quente (R %.2f > B %.2f)" % [gh.r, gh.b])
	t.ok(LightingProfile.blue_ratio(w.ground_bottom) < 1.0, "a parte de baixo do céu também é quente")
	t.ok(LightingProfile.blue_ratio(LightingProfile.effective_ambient(w)) <= 1.10, "o ambiente continua neutro com o rebote quente")

static func _pbr(t) -> void:
	Mats.clear()
	for k in ["marble", "floor_lobby", "granite", "wood_warm", "concrete", "paving", "floor_office"]:
		var m := Mats.m(k)
		t.ok(m.roughness_texture != null, "%s tem mapa de rugosidade" % k)
		t.ok(m.normal_texture != null and m.albedo_texture != null, "%s tem albedo e normal" % k)
		t.ok(m.roughness > 0.0 and m.roughness <= 1.0, "%s: rugosidade base válida (%.2f)" % [k, m.roughness])
	# a média da rugosidade final fica perto da pedida (mármore 0,14; tapete 0,96)
	var marble := Mats.m("marble")
	var img := marble.roughness_texture.get_image()
	var sum := 0.0
	var mn := 1.0
	var mx := 0.0
	var cnt := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var v := img.get_pixel(x, y).r
			sum += v
			mn = minf(mn, v)
			mx = maxf(mx, v)
			cnt += 1
	var eff := marble.roughness * (sum / float(cnt))
	t.ok(absf(eff - 0.14) < 0.03, "rugosidade média do mármore perto de 0,14 (%.3f)" % eff)
	t.ok(mx - mn > 0.15, "o mármore varia de verdade (polido e manchado: %.2f)" % (mx - mn))
	t.ok(Mats.m("c:808080:0.5").roughness_texture == null and Mats.m("plastic_white").roughness_texture == null, "cores simples continuam uniformes")
	t.ok(Mats.m("glass").roughness_texture == null, "vidro não tem mapa de rugosidade")
	Mats.clear()

static func _room_emit(t) -> void:
	Mats.clear()
	var a := Mats.m("emit_room:escritorio_a")
	var b := Mats.m("emit_room:andar_a")
	t.ok(a != b, "cada ambiente tem o seu material de LED")
	t.ok(a.emission_enabled and a.emission_energy_multiplier > 1.0, "LED aceso emite")
	t.ok(LightingProfile.blue_ratio(a.emission) < 1.0, "o LED do teto é branco quente, não azul-claro (B/R %.2f)" % LightingProfile.blue_ratio(a.emission))
	Mats.set_room_emit("escritorio_a", false)
	t.ok(a.emission_energy_multiplier < 0.2, "LED apagado quase não emite")
	t.near(b.emission_energy_multiplier, Mats.ROOM_EMIT, "apagar um ambiente não apaga o outro")
	Mats.set_emissive_scale(1.7)
	t.ok(a.emission_energy_multiplier < 0.2, "a noite não reacende um LED apagado")
	t.near(b.emission_energy_multiplier, Mats.ROOM_EMIT * 1.7, "à noite o LED aceso brilha mais")
	Mats.set_room_emit("escritorio_a", true)
	t.near(a.emission_energy_multiplier, Mats.ROOM_EMIT * 1.7, "religar devolve o brilho atual")
	Mats.set_emissive_scale(1.0)
	Mats.clear()
