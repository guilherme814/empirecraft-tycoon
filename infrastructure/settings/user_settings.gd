class_name UserSettings
extends RefCounted
## Preferências do jogador (arquivo local). Estado estático lido uma vez no arranque; sem autoload.

const PATH := "user://settings.cfg"

## -1 = automático (perfil padrão do aparelho); 0/1/2 = Eco/Equilibrado/Alto (QualityProfile.Level).
static var quality_level: int = -1
static var reduce_motion: bool = false

static func load_all(path: String = PATH) -> void:
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return   # primeira execução ou arquivo ausente: mantém os padrões
	quality_level = clampi(int(c.get_value("graphics", "quality_level", -1)), -1, 2)
	reduce_motion = bool(c.get_value("accessibility", "reduce_motion", false))

static func save_all(path: String = PATH) -> bool:
	var c := ConfigFile.new()
	c.set_value("graphics", "quality_level", quality_level)
	c.set_value("accessibility", "reduce_motion", reduce_motion)
	return c.save(path) == OK

## Nível efetivo de qualidade (preferência ou padrão do aparelho).
static func effective_quality() -> int:
	return quality_level if quality_level >= 0 else QualityProfile.default_level()
