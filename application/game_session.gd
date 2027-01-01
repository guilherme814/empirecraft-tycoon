class_name GameSession
extends RefCounted
## Sessão de jogo: guarda o estado da empresa e o relógio. A interface consulta `state` e envia comandos pelos métodos abaixo.

var state: CompanyState = CompanyState.new()
var seconds_per_day: float = 3.0   # duração de um dia a 1x
var _acc: float = 0.0
var seat_capacity: int = 0          # postos de trabalho da sede (a cena informa); limita a contratação

# --- RH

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

func cmd_hire(candidate_id: String) -> Dictionary:
	for c in HrRules.candidates(state):
		if String(c.id) == candidate_id:
			return HrRules.hire(state, c, seat_capacity)
	return {"ok": false, "error": "Candidato indisponível."}

func cmd_fire(employee_id: String) -> Dictionary:
	return HrRules.fire(state, employee_id)

## Rascunhos de smartphone. O catálogo vem de quem chama (a interface), para a sessão não ler arquivo.
func cmd_save_draft(d: SmartphoneDraft, cat: SmartphoneCatalog) -> Dictionary:
	return DraftBook.save(state, d, cat)

func cmd_delete_draft(id: String) -> bool:
	return DraftBook.remove(state, id)

func cmd_mark_notifications_read() -> void:
	state.mark_all_read()

# --- construção (o catálogo e a planta vêm de quem chama: a cena conhece o prédio, a sessão não lê arquivo)
var build_catalog: BuildCatalog = null
var build_plan: BuildPlan = null

func build_ready() -> bool:
	return build_catalog != null and build_catalog.is_valid() and build_plan != null

func cmd_build_place(item_id: String, floor_id: String, cx: int, cz: int, rot: int, color: String, tilt: int = 0) -> Dictionary:
	if not build_ready():
		return {"ok": false, "error": "Construção indisponível."}
	var r := BuildRules.place(state, build_catalog, build_plan, item_id, floor_id, cx, cz, rot, color, tilt)
	if bool(r.ok):
		_history().record({"op": "place", "item": r.item, "price": int(r.cost), "label": "colocar %s" % _name_of(item_id)})
	return r

func cmd_build_edit(uid: int, cx: int, cz: int, rot: int, color: String, tilt: int = 0) -> Dictionary:
	if not build_ready():
		return {"ok": false, "error": "Construção indisponível."}
	var r := BuildRules.edit(state, build_catalog, build_plan, uid, cx, cz, rot, color, tilt)
	if bool(r.ok) and r.before != r.after:
		_history().record({"op": "edit", "uid": uid, "before": r.before, "after": r.after, "label": "alterar %s" % _name_of(String(r.after.id))})
	return r

func cmd_build_remove(uid: int) -> Dictionary:
	if not build_ready():
		return {"ok": false, "error": "Construção indisponível.", "refund": 0}
	var r := BuildRules.remove(state, build_catalog, uid)
	if bool(r.ok):
		_history().record({"op": "remove", "item": r.item, "refund": int(r.refund), "label": "vender %s" % _name_of(String(r.item.id))})
	return r

## Histórico de desfazer/refazer da construção. Atrelado ao estado: se a campanha for trocada, recomeça vazio.
var build_history: BuildHistory = BuildHistory.new()
var _history_state: CompanyState = null

func _history() -> BuildHistory:
	if _history_state != state:
		build_history.clear()
		_history_state = state
	return build_history

func _name_of(item_id: String) -> String:
	return String(build_catalog.item(item_id).get("name", item_id)) if build_catalog != null else item_id

func build_can_undo() -> bool:
	return _history().can_undo()

func build_can_redo() -> bool:
	return _history().can_redo()

func cmd_build_undo() -> Dictionary:
	if not build_ready():
		return {"ok": false, "error": "Construção indisponível.", "label": ""}
	return _history().undo(state, build_catalog, build_plan)

func cmd_build_redo() -> Dictionary:
	if not build_ready():
		return {"ok": false, "error": "Construção indisponível.", "label": ""}
	return _history().redo(state, build_catalog, build_plan)
