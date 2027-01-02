class_name LightingProfile
extends RefCounted
## Luz do mundo (Fase 2). Dados puros: sem autoload, sem nós e sem depender da cena.
## O cenário (`visual_demo.gd`, `building.gd`) aplica; os testes conferem as regras:
##  - luz natural neutra: o céu não pinta a cena de azul (o ambiente mistura uma cor neutra com o céu);
##  - luz interna de 3500 a 4500 K, uma luz por ambiente (cada uma liga e desliga sozinha);
##  - sombras suaves por perfil gráfico e contraste moderado.

const K_INTERIOR_MIN := 3500.0
const K_INTERIOR_MAX := 4500.0
const K_DAYLIGHT := 5600.0       # sol do meio-dia: levemente quente, nunca azulado
const CONTRAST := 1.04           # pós-processamento moderado
const SATURATION := 1.0

## Cor equivalente a uma temperatura de cor (aproximação de Tanner Helland), normalizada para o canal maior ser 1.
static func kelvin_color(kelvin: float) -> Color:
	var t := clampf(kelvin, 1000.0, 15000.0) / 100.0
	var r := 255.0
	var g := 0.0
	var b := 255.0
	if t <= 66.0:
		g = 99.4708025861 * log(t) - 161.1195681661
		if t <= 19.0:
			b = 0.0
		else:
			b = 138.5177312231 * log(t - 10.0) - 305.0447927307
	else:
		r = 329.698727446 * pow(t - 60.0, -0.1332047592)
		g = 288.1221695283 * pow(t - 60.0, -0.0755148492)
	var c := Color(clampf(r, 0.0, 255.0) / 255.0, clampf(g, 0.0, 255.0) / 255.0, clampf(b, 0.0, 255.0) / 255.0)
	var m := maxf(c.r, maxf(c.g, c.b))
	return Color(c.r / m, c.g / m, c.b / m)

## Relação azul/vermelho de uma cor: 1 = neutro, maior que 1 = azulado, menor que 1 = amarelado.
static func blue_ratio(c: Color) -> float:
	return c.b / maxf(c.r, 0.001)

## Um ambiente por luz interna (na ordem em que entram conforme o perfil gráfico: o Eco usa só as primeiras).
## `pos` em metros, `energy` já compensa a perda de brilho da cor quente.
static func rooms() -> Array[Dictionary]:
	return [
		{"id": "recepcao", "label": "Recepção", "pos": Vector3(-14.0, 3.3, -5.0), "kelvin": 3500.0, "energy": 1.9, "range": 11.0, "upper": false},
		{"id": "showroom", "label": "Showroom", "pos": Vector3(-10.0, 3.3, -18.0), "kelvin": 3800.0, "energy": 1.45, "range": 11.0, "upper": false},
		{"id": "reuniao", "label": "Sala de reunião", "pos": Vector3(-3.85, 3.3, -7.0), "kelvin": 4500.0, "energy": 1.15, "range": 6.5, "upper": false},
		{"id": "escritorio_a", "label": "Escritório A", "pos": Vector3(4.0, 3.3, -6.0), "kelvin": 4200.0, "energy": 1.25, "range": 10.0, "upper": false},
		{"id": "escritorio_b", "label": "Escritório B", "pos": Vector3(14.0, 3.3, -6.0), "kelvin": 4200.0, "energy": 1.25, "range": 10.0, "upper": false},
		{"id": "escritorio_c", "label": "Escritório C", "pos": Vector3(4.0, 3.3, -17.0), "kelvin": 4200.0, "energy": 1.25, "range": 10.0, "upper": false},
		{"id": "escritorio_d", "label": "Escritório D", "pos": Vector3(14.0, 3.3, -17.0), "kelvin": 4200.0, "energy": 1.25, "range": 10.0, "upper": false},
		{"id": "andar_a", "label": "1º andar A", "pos": Vector3(-10.0, 7.2, -8.0), "kelvin": 4200.0, "energy": 1.25, "range": 12.0, "upper": true},
		{"id": "andar_b", "label": "1º andar B", "pos": Vector3(10.0, 7.2, -14.0), "kelvin": 4200.0, "energy": 1.25, "range": 14.0, "upper": true},
	]

## Luz natural e ambiente para uma hora do dia: `night` 0 = dia, 1 = noite; `golden` 1 = fim de tarde do menu principal.
## Devolve só dados (cores e números); quem chama joga nos nós.
static func natural(night: float, golden: float = 0.0) -> Dictionary:
	var n := clampf(night, 0.0, 1.0)
	var g := clampf(golden, 0.0, 1.0) * (1.0 - n)
	var w := {}
	w.sky_top = Color(0.36, 0.56, 0.84).lerp(Color(0.03, 0.04, 0.09), n)
	w.sky_horizon = Color(0.80, 0.85, 0.90).lerp(Color(0.12, 0.15, 0.22), n)
	# chão quente: o ambiente vindo de baixo imita o rebote do piso bege no teto (luz indireta aproximada)
	w.ground_horizon = Color(0.74, 0.70, 0.64).lerp(Color(0.07, 0.09, 0.13), n)
	w.ground_bottom = Color(0.34, 0.31, 0.27).lerp(Color(0.025, 0.03, 0.045), n)
	w.sun_color = kelvin_color(K_DAYLIGHT).lerp(Color(0.72, 0.78, 0.92), n)
	w.sun_energy = lerpf(1.25, 0.24, n)
	# O ambiente mistura uma cor neutra com o céu. Com o céu inteiro (1,0), o azul dele tingia o escritório todo.
	w.ambient_color = Color(0.86, 0.85, 0.83).lerp(Color(0.18, 0.18, 0.20), n)
	w.ambient_sky = lerpf(0.35, 0.30, n)
	w.ambient_energy = lerpf(1.0, 0.75, n)
	w.fog_color = Color(0.82, 0.85, 0.89).lerp(Color(0.06, 0.08, 0.13), n)
	w.fill_color = kelvin_color(6500.0)
	w.fill_energy = lerpf(0.18, 0.7, n)
	w.glow = lerpf(0.5, 1.0, n)
	w.emissive = lerpf(1.0, 1.7, n)
	w.interior = lerpf(1.0, 1.5, n)
	if g > 0.0:
		w.sky_top = (w.sky_top as Color).lerp(Color(0.17, 0.32, 0.64), g)
		w.sky_horizon = (w.sky_horizon as Color).lerp(Color(0.98, 0.70, 0.46), g)
		w.ground_horizon = (w.ground_horizon as Color).lerp(Color(0.78, 0.60, 0.48), g)
		w.sun_energy = lerpf(float(w.sun_energy), 1.9, g)
		w.sun_color = (w.sun_color as Color).lerp(Color(1.0, 0.72, 0.44), g)
		w.fog_color = (w.fog_color as Color).lerp(Color(0.95, 0.74, 0.56), g)
	return w

## Cor efetiva do ambiente: mistura da cor neutra com a média do céu (é o que o Godot faz com `ambient_light_sky_contribution`).
static func effective_ambient(w: Dictionary) -> Color:
	var sky := ((w.sky_top as Color) + (w.sky_horizon as Color) + (w.ground_horizon as Color)) / 3.0
	return (w.ambient_color as Color).lerp(sky, float(w.ambient_sky))

## Kelvin de um ambiente (para os LEDs do teto acompanharem a luz do ambiente). 4200 K se o id for desconhecido.
static func kelvin_of(id: String) -> float:
	for r in rooms():
		if String(r.id) == id:
			return float(r.kelvin)
	return 4200.0

## Distâncias do vidro (m, da câmera ao centro do prédio): perto/dentro = transparente; longe = espelho suave do céu.
const GLASS_NEAR := 14.0
const GLASS_FAR := 60.0

## Parâmetros do vidro para a distância da câmera. `alpha`/`dark_alpha` = opacidade do vidro claro e do escuro,
## `rough` = rugosidade, `specular` = força do reflexo, `tint` = cor. À noite, por fora, o vidro fica mais claro
## para o interior aceso aparecer, porque o céu escuro quase não reflete.
static func glass(distance: float, night: float) -> Dictionary:
	var t := smoothstep(GLASS_NEAR, GLASS_FAR, distance)
	var n := clampf(night, 0.0, 1.0)
	var see_in := 1.0 - 0.45 * n * t
	return {
		"alpha": lerpf(0.10, 0.34, t) * see_in,
		"dark_alpha": lerpf(0.40, 0.66, t) * see_in,
		"rough": lerpf(0.07, 0.02, t),
		"specular": lerpf(0.55, 1.0, t),
		"tint": Color(0.62, 0.78, 0.86).lerp(Color(0.50, 0.66, 0.76), t),
	}

## Sombras suaves por perfil gráfico. `filter` é o nível de RenderingServer.ShadowQuality (0 duro ... 5 ultra).
static func shadows(level: int) -> Dictionary:
	match level:
		QualityProfile.Level.ECO:
			return {"filter": 1, "blur": 1.0, "opacity": 1.0}
		QualityProfile.Level.HIGH:
			return {"filter": 4, "blur": 2.0, "opacity": 0.78}
		_:
			return {"filter": 2, "blur": 1.5, "opacity": 0.84}
