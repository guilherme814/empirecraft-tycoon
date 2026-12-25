class_name NavState
extends RefCounted
## Estado de navegação da HUD (sem nós): departamento ativo, seção, histórico e memória da última seção.
## A barra inferior é a navegação principal; cada departamento tem subseções. "Voltar" desfaz a última subnavegação
## e, sem histórico, fecha o painel.

signal changed()

const MAX_HISTORY := 32

var dept: String = ""            ## departamento do painel (vazio = nenhum já aberto nesta sessão)
var section: int = 0
var is_open: bool = false
var _last: Dictionary = {}       ## dept -> última seção vista (memória)
var _history: Array = []         ## entradas anteriores [dept, seção]

## Navegação principal: abre o departamento na última seção vista e zera o histórico.
func open_dept(id: String) -> void:
	_history.clear()
	dept = id
	section = int(_last.get(id, 0))
	is_open = true
	changed.emit()

## Toque na barra inferior: abre; se já é o ativo e está aberto, fecha.
func toggle_dept(id: String) -> void:
	if is_open and dept == id:
		close()
	else:
		open_dept(id)

## Subnavegação: troca de seção empilhando a atual no histórico.
func open_section(idx: int) -> void:
	if not is_open or idx == section:
		return
	_push()
	section = idx
	_last[dept] = idx
	changed.emit()

## Abre uma seção de outro departamento mantendo o histórico (atalhos entre painéis).
func jump(id: String, idx: int) -> void:
	if is_open:
		_push()
	else:
		_history.clear()
	dept = id
	section = idx
	_last[id] = idx
	is_open = true
	changed.emit()

func can_back() -> bool:
	return not _history.is_empty()

## Retorna à subcategoria anterior. Sem histórico, fecha o painel. Devolve true se voltou a uma tela.
func back() -> bool:
	if _history.is_empty():
		close()
		return false
	var e: Array = _history.pop_back()
	dept = String(e[0])
	section = int(e[1])
	_last[dept] = section
	changed.emit()
	return true

func close() -> void:
	if not is_open:
		return
	is_open = false
	_history.clear()
	_last[dept] = section
	changed.emit()

func history_size() -> int:
	return _history.size()

func _push() -> void:
	_history.append([dept, section])
	if _history.size() > MAX_HISTORY:
		_history.pop_front()
