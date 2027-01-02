extends RefCounted
## Iluminação (Fase 2): temperatura de cor, luz natural neutra, luz interna por ambiente e sombras por perfil.
## Confere os números de `LightingProfile` e o liga/desliga independente de cada ambiente no prédio.

static func run(t) -> void:
	_kelvin(t)
	_rooms(t)
	_natural(t)
	_shadows(t)
	_building_rooms(t)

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
	b.free()
	# perfil Eco: só alguns ambientes têm luz; os outros respondem falso, sem erro
	var eco := Building.new()
	eco.build(QualityProfile.settings(QualityProfile.Level.ECO))
	t.ok(eco.room_lights.size() == int(QualityProfile.settings(QualityProfile.Level.ECO).interior_lights), "Eco cria só as luzes do perfil")
	t.ok(not eco.set_room_light("andar_b", false), "ambiente sem luz no Eco devolve falso")
	eco.free()
