class_name QualityProfile
extends RefCounted
## Perfis de qualidade (Eco / Equilibrado / Alto). Dados puros: quem consome decide como aplicar.
## Não depende de autoload.

enum Level { ECO, BALANCED, HIGH }
const NAMES: Array[String] = ["Eco", "Equilibrado", "Alto"]

static func settings(level: int) -> Dictionary:
	match level:
		Level.ECO:
			return {"name": "Eco", "tex_size": 128, "sun_shadow": false, "shadow_dist": 0.0, "glow": false, "msaa": 0,
				"interior_lights": 4, "detail_range": 20.0, "human_hi_range": 12.0, "human_anim_range": 22.0, "trees": 5, "dust": false}
		Level.HIGH:
			return {"name": "Alto", "tex_size": 256, "sun_shadow": true, "shadow_dist": 70.0, "glow": true, "msaa": 2,
				"interior_lights": 9, "detail_range": 40.0, "human_hi_range": 26.0, "human_anim_range": 60.0, "trees": 12, "dust": true}
		_:
			return {"name": "Equilibrado", "tex_size": 256, "sun_shadow": true, "shadow_dist": 45.0, "glow": true, "msaa": 1,
				"interior_lights": 7, "detail_range": 28.0, "human_hi_range": 18.0, "human_anim_range": 38.0, "trees": 9, "dust": false}

static func default_level() -> int:
	return Level.BALANCED
