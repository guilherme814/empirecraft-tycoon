class_name BuildHistory
extends RefCounted
## Histórico de desfazer/refazer da construção. Domínio puro; não vai para o save (um jogo carregado começa sem histórico).
## Pilha estrita: só o último passo pode ser desfeito, então o estado sempre bate com o que o passo espera.
## Entradas: {op:"place", item, price} | {op:"remove", item, refund} | {op:"edit", uid, before, after}
##           | {op:"group", entries:[...]} (vários passos desfeitos/refeitos juntos). Todas levam `label`.
## Dinheiro: desfazer uma colocação devolve o preço pago por inteiro; desfazer uma venda cobra de volta o reembolso.

const MAX := 50

var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []

func clear() -> void:
	_undo.clear()
	_redo.clear()

## Registra um passo novo. Qualquer passo novo invalida o que havia para refazer.
func record(entry: Dictionary) -> void:
	_undo.append(entry)
	while _undo.size() > MAX:
		_undo.remove_at(0)
	_redo.clear()

func can_undo() -> bool:
	return not _undo.is_empty()

func can_redo() -> bool:
	return not _redo.is_empty()

func undo_label() -> String:
	return String(_undo.back().get("label", "")) if not _undo.is_empty() else ""

func redo_label() -> String:
	return String(_redo.back().get("label", "")) if not _redo.is_empty() else ""

func undo_count() -> int:
	return _undo.size()

func redo_count() -> int:
	return _redo.size()

## Desfaz o último passo. {ok, error, label}. Se o passo não pode mais ser desfeito por motivo permanente, ele é descartado.
func undo(st: CompanyState, cat: BuildCatalog, plan: BuildPlan) -> Dictionary:
	if _undo.is_empty():
		return {"ok": false, "error": "Nada para desfazer.", "label": ""}
	var e: Dictionary = _undo.back()
	var r := _revert(st, cat, plan, e)
	if bool(r.ok):
		_undo.pop_back()
		_redo.append(e)
	elif bool(r.get("drop", false)):
		_undo.pop_back()
	r["label"] = String(e.get("label", ""))
	return r

func redo(st: CompanyState, cat: BuildCatalog, plan: BuildPlan) -> Dictionary:
	if _redo.is_empty():
		return {"ok": false, "error": "Nada para refazer.", "label": ""}
	var e: Dictionary = _redo.back()
	var r := _apply(st, cat, plan, e)
	if bool(r.ok):
		_redo.pop_back()
		_undo.append(e)
	elif bool(r.get("drop", false)):
		_redo.pop_back()
	r["label"] = String(e.get("label", ""))
	return r

# ------------------------------------------------------------------ desfazer

static func _revert(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, e: Dictionary) -> Dictionary:
	match String(e.op):
		"place":
			var uid := int(e.item.uid)
			if not BuildRules.drop(st, uid):
				return _fail("O item já não existe.", true)
			BuildRules.refund(st, int(e.price))
			return _ok()
		"remove":
			return _put_back(st, cat, plan, e.item, int(e.refund))
		"edit":
			return _set_to(st, cat, plan, int(e.uid), e.before)
		"group":
			return _group(st, cat, plan, e.entries, true)
	return _fail("Passo desconhecido.", true)

# ------------------------------------------------------------------ refazer

static func _apply(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, e: Dictionary) -> Dictionary:
	match String(e.op):
		"place":
			return _put_back(st, cat, plan, e.item, int(e.price))
		"remove":
			var uid := int(e.item.uid)
			if not BuildRules.drop(st, uid):
				return _fail("O item já não existe.", true)
			BuildRules.refund(st, int(e.refund))
			return _ok()
		"edit":
			return _set_to(st, cat, plan, int(e.uid), e.after)
		"group":
			return _group(st, cat, plan, e.entries, false)
	return _fail("Passo desconhecido.", true)

## Põe um item de volta (desfazer venda / refazer colocação), cobrando `cost`. Confere saldo e lugar antes de mexer.
static func _put_back(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, item: Dictionary, cost: int) -> Dictionary:
	if BuildRules.index_of(st, int(item.uid)) >= 0:
		return _fail("O item já existe.", true)
	var chk := BuildRules.check(st, cat, plan, String(item.id), String(item.floor), int(item.cx), int(item.cz), int(item.rot), 0, int(item.get("tilt", 0)))
	if not bool(chk.ok):
		return _fail("Não foi possível: %s" % String(chk.reason), true)
	if not BuildRules.spend(st, cost):
		return _fail("Dinheiro insuficiente (faltam %s)." % MoneyText.usd(cost - st.money), false)
	if not BuildRules.restore(st, item):
		BuildRules.refund(st, cost)
		return _fail("Limite de itens da sede atingido.", false)
	return _ok()

static func _set_to(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, uid: int, to: Dictionary) -> Dictionary:
	var r := BuildRules.edit(st, cat, plan, uid, int(to.cx), int(to.cz), int(to.rot), String(to.get("color", "")), int(to.get("tilt", 0)))
	if not bool(r.ok):
		return _fail(String(r.error), String(r.error) == "Item não encontrado.")
	return _ok()

## Grupo: aplica os passos em ordem (refazer) ou ao contrário (desfazer). Se algum falhar, desfaz o que já fez.
static func _group(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, entries: Array, reverting: bool) -> Dictionary:
	var order: Array = entries.duplicate()
	if reverting:
		order.reverse()
	var done: Array = []
	for en in order:
		var r := _revert(st, cat, plan, en) if reverting else _apply(st, cat, plan, en)
		if not bool(r.ok):
			for d in done:   # volta ao estado anterior (o inverso de cada passo já feito)
				if reverting:
					_apply(st, cat, plan, d)
				else:
					_revert(st, cat, plan, d)
			return r
		done.append(en)
	return _ok()

static func _ok() -> Dictionary:
	return {"ok": true, "error": ""}

static func _fail(msg: String, drop: bool) -> Dictionary:
	return {"ok": false, "error": msg, "drop": drop}
