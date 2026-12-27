class_name MoneyText
extends RefCounted
## Texto de dinheiro do domínio (mensagens e notificações). A HUD usa o mesmo formato por HudFormat.usd, que delega para cá.

static func group(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return out

## US$ 74,446,863   (negativo: -US$ 1,200)
static func usd(n: int) -> String:
	return ("-" if n < 0 else "") + "US$ " + group(n)
