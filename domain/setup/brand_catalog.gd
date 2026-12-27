class_name BrandCatalog
extends RefCounted
## Biblioteca de logotipos e cores da marca da empresa do jogador. Domínio puro: só dados.
## Os logotipos são marcas geométricas ORIGINAIS desenhadas por código (`LogoPainter`); nenhum é de terceiros.

const CATEGORIES := [
	{"id": "tech", "label": "Tecnologia"}, {"id": "electronics", "label": "Eletrônicos"}, {"id": "hardware", "label": "Hardware"},
	{"id": "software", "label": "Software"}, {"id": "ai", "label": "IA"}, {"id": "industrial", "label": "Industrial"},
]

const LOGOS := [
	{"id": "tech_cube", "cat": "tech", "name": "Cubo"}, {"id": "tech_node", "cat": "tech", "name": "Rede"},
	{"id": "tech_orbit", "cat": "tech", "name": "Órbita"}, {"id": "tech_hex", "cat": "tech", "name": "Hexágono"},
	{"id": "el_bolt", "cat": "electronics", "name": "Raio"}, {"id": "el_wave", "cat": "electronics", "name": "Ondas"},
	{"id": "el_plug", "cat": "electronics", "name": "Tomada"}, {"id": "el_screen", "cat": "electronics", "name": "Tela"},
	{"id": "hw_chip", "cat": "hardware", "name": "Chip"}, {"id": "hw_gear", "cat": "hardware", "name": "Engrenagem"},
	{"id": "hw_grid", "cat": "hardware", "name": "Matriz"}, {"id": "hw_core", "cat": "hardware", "name": "Núcleo"},
	{"id": "sw_code", "cat": "software", "name": "Código"}, {"id": "sw_cloud", "cat": "software", "name": "Nuvem"},
	{"id": "sw_layers", "cat": "software", "name": "Camadas"}, {"id": "sw_pixel", "cat": "software", "name": "Pixels"},
	{"id": "ai_neural", "cat": "ai", "name": "Rede neural"}, {"id": "ai_spark", "cat": "ai", "name": "Faísca"},
	{"id": "ai_eye", "cat": "ai", "name": "Visão"}, {"id": "ai_loop", "cat": "ai", "name": "Ciclo"},
	{"id": "in_factory", "cat": "industrial", "name": "Fábrica"}, {"id": "in_crane", "cat": "industrial", "name": "Guindaste"},
	{"id": "in_shield", "cat": "industrial", "name": "Escudo"}, {"id": "in_nut", "cat": "industrial", "name": "Porca"},
]

const COLORS := [
	{"id": "emerald", "name": "Esmeralda", "hex": "22C55E"}, {"id": "blue", "name": "Azul", "hex": "3B82F6"},
	{"id": "violet", "name": "Violeta", "hex": "8B5CF6"}, {"id": "red", "name": "Vermelho", "hex": "EF4444"},
	{"id": "orange", "name": "Laranja", "hex": "F97316"}, {"id": "gold", "name": "Dourado", "hex": "F2B33D"},
	{"id": "cyan", "name": "Ciano", "hex": "22D3EE"}, {"id": "pink", "name": "Rosa", "hex": "EC4899"},
	{"id": "white", "name": "Branco", "hex": "F1F5F9"}, {"id": "slate", "name": "Grafite", "hex": "94A3B8"},
]

static func logos_in(cat: String) -> Array:
	var out: Array = []
	for l in LOGOS:
		if String(l.cat) == cat:
			out.append(l)
	return out

static func has_logo(id: String) -> bool:
	for l in LOGOS:
		if String(l.id) == id:
			return true
	return false

static func has_color(id: String) -> bool:
	for c in COLORS:
		if String(c.id) == id:
			return true
	return false

static func logo(id: String) -> Dictionary:
	for l in LOGOS:
		if String(l.id) == id:
			return l
	return {}

static func color(id: String) -> Color:
	for c in COLORS:
		if String(c.id) == id:
			return Color.html("#" + String(c.hex))
	return Color.html("#" + String(COLORS[0].hex))

static func color_name(id: String) -> String:
	for c in COLORS:
		if String(c.id) == id:
			return String(c.name)
	return ""

static func default_logo() -> String:
	return String(LOGOS[0].id)

static func default_color() -> String:
	return String(COLORS[0].id)

static func category_of(logo_id: String) -> String:
	return String(logo(logo_id).get("cat", "tech"))
