class_name GameContext
extends RefCounted
## Passa a sessão escolhida no menu (nova empresa ou carregada) para a cena de jogo, sem autoload.

static var pending: GameSession = null

static func set_pending(s: GameSession) -> void:
	pending = s

## Entrega a sessão pendente UMA vez; sem ela, devolve `fallback` (cenário de demonstração).
static func take(fallback: GameSession) -> GameSession:
	if pending == null:
		return fallback
	var s := pending
	pending = null
	return s
