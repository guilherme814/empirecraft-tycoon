class_name StudioSession
extends RefCounted
## Estado e comandos do Studio de Smartphone: o rascunho em edição, a avaliação atual e os rascunhos salvos.
## Sem nós e sem arquivos além do catálogo: a interface só lê `ev` e chama os comandos daqui. Quem faz as contas é o domínio.

signal changed()

const NEW_NAME := "Novo smartphone"

var state: CompanyState
var techs: TechCatalog
var cat: SmartphoneCatalog
var draft: SmartphoneDraft
var ev: Dictionary = {}
var dirty: bool = false          # há alterações não salvas
var load_error: String = ""

static func create(st: CompanyState, tc: TechCatalog = null, sc: SmartphoneCatalog = null) -> StudioSession:
	var s := StudioSession.new()
	s.state = st
	s.techs = tc if tc != null else TechDataLoader.load_catalog()
	s.cat = sc if sc != null else ProductDataLoader.load_catalog(s.techs)
	if not s.cat.is_valid():
		s.load_error = "Catálogo de componentes inválido: " + "; ".join(s.cat.errors)
		return s
	s.draft = SmartphoneDraft.make_default(s.cat, s.techs, s.year(), s.efficiency())
	s._evaluate()
	return s

func ready() -> bool:
	return load_error == "" and draft != null

func year() -> int:
	return state.date_today().x

func efficiency() -> float:
	return float(ResearchEfficiency.from_state(state).total)

func ctx() -> Dictionary:
	return {"year": year(), "efficiency": efficiency(), "techs": techs}

func status_of(comp: Dictionary) -> String:
	return SmartphoneDraft.component_status(comp, techs, year(), efficiency())

func has_errors() -> bool:
	return not bool(ev.get("ok", false))

func plan() -> Dictionary:
	return DevPlan.estimate(ev)

func drafts() -> Array:
	return DraftBook.load_all(state, cat)

func _evaluate() -> void:
	ev = SmartphoneEval.evaluate(draft, cat, ctx())

func _touch(text: String = "") -> void:
	if text != "":
		draft.log_change(state.day_index + 1, text)
	dirty = true
	_evaluate()
	changed.emit()

# ------------------------------------------------------------------ comandos

func new_draft() -> void:
	draft = SmartphoneDraft.make_default(cat, techs, year(), efficiency())
	dirty = false
	_evaluate()
	changed.emit()

func apply_template(kind: String) -> void:
	var keep := draft.name
	var t := SmartphoneTemplates.build(kind, cat, techs, year(), efficiency())
	t.id = draft.id
	t.created_day = draft.created_day
	t.name = keep
	t.color = draft.color
	draft = t
	_touch("Modelo %s aplicado" % SmartphoneDraft.SEGMENT_NAMES.get(kind, kind))

func choose(category: String, comp_id: String) -> void:
	var c := cat.component(comp_id)
	if c.is_empty() or String(c.category) != category or cat.is_multi(category):
		return
	if String(draft.selections.get(category, "")) == comp_id:
		return
	draft.set_choice(category, comp_id)
	_touch("%s: %s" % [_label(category), String(c.name)])

func toggle_extra(comp_id: String) -> void:
	var c := cat.component(comp_id)
	if c.is_empty() or String(c.category) != "camera_extra":
		return
	var before := (draft.selections.get("camera_extra", []) as Array).size()
	draft.toggle_extra(comp_id)
	if (draft.selections.get("camera_extra", []) as Array).size() != before:
		_touch("Câmera extra: %s" % String(c.name))

func set_segment(seg: String) -> void:
	if SmartphoneDraft.SEGMENTS.has(seg) and draft.segment != seg:
		draft.segment = seg
		_touch("Segmento: %s" % SmartphoneDraft.SEGMENT_NAMES[seg])

## Preço de venda; 0 volta ao preço sugerido.
func set_price(p: int) -> void:
	p = maxi(0, p)
	if draft.price != p:
		draft.price = p
		_touch("Preço: %s" % (MoneyText.usd(p) if p > 0 else "sugerido"))

func set_color(c: String) -> void:
	if SmartphoneDraft.COLORS.has(c) and draft.color != c:
		draft.color = c
		_touch("Cor: %s" % c)

func rename(n: String) -> void:
	n = n.strip_edges().substr(0, SmartphoneDraft.NAME_MAX)
	if n != "" and n != draft.name:
		draft.name = n
		dirty = true
		changed.emit()

## Grava (cria ou substitui). Devolve {ok, error, id}.
func save() -> Dictionary:
	if draft.name.strip_edges() == "":
		draft.name = NEW_NAME
	var r := DraftBook.save(state, draft, cat)
	if bool(r.ok):
		dirty = false
		changed.emit()
	return r

func load_draft(id: String) -> bool:
	for d in drafts():
		if (d as SmartphoneDraft).id == id:
			draft = d
			dirty = false
			_evaluate()
			changed.emit()
			return true
	return false

func delete_draft(id: String) -> bool:
	var was_open := draft.id == id
	var ok := DraftBook.remove(state, id)
	if ok and was_open:
		draft.id = ""      # o que estava aberto passa a ser um projeto novo, ainda não salvo
		dirty = true
	if ok:
		changed.emit()
	return ok

func _label(category: String) -> String:
	for c in cat.categories:
		if String(c.id) == category:
			return String(c.label)
	return category
