class_name HudFormat
extends RefCounted
## Formatação única de números da HUD (dinheiro, percentuais, quantidades), para todas as telas falarem a mesma língua.

static func _group(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return out

## US$ 74,446,863
static func usd(n: int) -> String:
	return ("-" if n < 0 else "") + "US$ " + _group(n)

## +US$ 1,250,000 / dia   (zero = neutro, sem sinal)
static func usd_delta_per_day(n: int) -> String:
	var sign_s := "+" if n > 0 else ("-" if n < 0 else "")
	return "%sUS$ %s / dia" % [sign_s, _group(n)]

static func pct(v: float, signed: bool = false) -> String:
	var s := "%.2f%%" % v
	if signed and v > 0.0:
		s = "+" + s
	return s

static func count(n: int) -> String:
	return _group(n)
