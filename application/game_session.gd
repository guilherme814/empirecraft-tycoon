class_name GameSession
extends RefCounted
## Sessão de jogo: guarda o estado da empresa e o relógio. A interface consulta `state` e envia comandos pelos métodos abaixo.

var state: CompanyState = CompanyState.new()
var seconds_per_day: float = 3.0   # duração de um dia a 1x
var _acc: float = 0.0

## Avança o tempo de jogo. Chamado uma vez por quadro pela cena (delta em segundos reais).
func tick(delta: float) -> void:
	if state.paused:
		return
	_acc += delta * float(state.speed)
	while _acc >= seconds_per_day:
		_acc -= seconds_per_day
		state.advance_day()

# --- comandos (a interface nunca muda o estado por fora)
func cmd_toggle_pause() -> void:
	state.toggle_pause()

func cmd_set_speed(s: int) -> void:
	state.set_speed(s)

func cmd_mark_notifications_read() -> void:
	state.mark_all_read()
