class_name StoreCustomer
extends OfficeWorker
## Cliente visual: entra, examina a exposição, aguarda no caixa e sai.
## Não altera vendas/estoque; Stores.daily permanece a única autoridade econômica.

var interaction_state: String = "entering"
var _routes: Array = []
var _exit_route: Array = []
var _stage: int = 0
var _dwell_left: float = 0.0
var _checkout_pending: bool = false
var _local_rng := RandomNumberGenerator.new()

func start_shopping(routes: Array, exit_route: Array, seed_value: int) -> void:
	_routes = routes.duplicate(true)
	_exit_route = exit_route.duplicate(true)
	_stage = 0
	_checkout_pending = false
	interaction_state = "entering"
	_local_rng.seed = seed_value
	if _routes.is_empty():
		interaction_state = "leaving"
		go_path(_exit_route, "leave")
		return
	_dwell_left = _local_rng.randf_range(2.0, 4.0)
	go_route(_routes[0], "stand", "customer")

func tick(dt: float, now: float) -> void:
	super.tick(dt, now)
	if mode != "stand" or kind != "customer":
		return
	_dwell_left -= dt
	if _dwell_left > 0.0:
		return
	if _checkout_pending:
		_checkout_pending = false
		interaction_state = "leaving"
		if not _exit_route.is_empty():
			go_path(_exit_route, "leave")
		else:
			mode = "gone"
			flag_gone = true
		return
	_stage += 1
	if _stage < _routes.size():
		interaction_state = "examining"
		_dwell_left = _local_rng.randf_range(2.5, 5.0)
		go_route(_routes[_stage], "stand", "customer")
	else:
		# Pausa curta no caixa para representar atendimento; nenhuma venda é criada aqui.
		interaction_state = "checkout"
		_checkout_pending = true
		_dwell_left = _local_rng.randf_range(1.8, 3.0)
