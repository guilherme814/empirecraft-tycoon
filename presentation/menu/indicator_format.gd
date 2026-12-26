class_name IndicatorFormat
extends RefCounted
## Texto de um indicador de país para a interface (percentual, nível, moeda, dias), usando a formatação única da HUD.

static func text(cat: CountryCatalog, ind: Dictionary, value: float) -> String:
	match String(ind.get("kind", "")):
		"percent":
			return "%d%%" % int(round(value))
		"level":
			return cat.level_label(String(ind.get("scale", "")), value)
		"days":
			return "%d dias" % int(round(value))
		"currency":
			var u := String(ind.get("unit", ""))
			return HudFormat.usd(int(round(value))) + ("/" + u if u != "" else "")
	return str(value)
