class_name StudioSession
extends RefCounted
## Estado e comandos do Studio de Smartphone: o rascunho em edição, a avaliação atual e os rascunhos salvos.
## Sem nós e sem arquivos além do catálogo: a interface só lê `ev` e chama os comandos daqui. Quem faz as contas é o domínio.

signal changed()

const NEW_NAME := "Novo smartphone"

var state: CompanyState
var game_session: GameSession
var techs: TechCatalog
var cat: SmartphoneCatalog
var draft: SmartphoneDraft
var ev: Dictionary = {}
var dirty: bool = false          # há alterações não salvas
var load_error: String = ""

static func create(st: CompanyState, tc: TechCatalog = null, sc: SmartphoneCatalog = null, gs: GameSession = null) -> StudioSession:
	var s := StudioSession.new()
	s.state = st
	s.game_session = gs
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
	var factor := WorkforceSimulation.development_factor(state)
	return DevPlan.estimate(ev, 1.0 / maxf(0.25, factor)) if factor > 0.0 else DevPlan.estimate(ev)

func development_report() -> Dictionary:
	if game_session == null:
		return {"active": {}, "last_completed": {}}
	return game_session.query_product_development()

func can_start_development() -> Dictionary:
	if not ready():
		return {"ok": false, "error": load_error if load_error != "" else "Studio ainda não está pronto."}
	if game_session == null:
		return {"ok": false, "error": "Sessão de jogo não conectada ao Studio."}
	if not bool(ev.get("complete", false)) or not bool(ev.get("ok", false)):
		return {"ok": false, "error": "Corrija as incompatibilidades do aparelho antes de desenvolver."}
	if state.employees.is_empty():
		return {"ok": false, "error": "Contrate ao menos um funcionário para iniciar o desenvolvimento."}
	var development := development_report()
	if not (development.get("active", {}) as Dictionary).is_empty():
		return {"ok": false, "error": "Já existe um produto em desenvolvimento."}
	var investment := int(ev.get("dev", {}).get("rnd_investment", 0))
	var initial_payment := maxi(1, int(ceil(float(investment) * 0.05)))
	if investment < 1000 or state.money - FinanceModel.operating_reserve(state) < initial_payment:
		return {"ok": false, "error": "Caixa livre insuficiente para o sinal de P&D. Preserve a reserva operacional."}
	return {"ok": true, "error": ""}

func start_development() -> Dictionary:
	var gate := can_start_development()
	if not bool(gate.get("ok", false)):
		return gate
	var factor := WorkforceSimulation.development_factor(state)
	if factor <= 0.0:
		return {"ok": false, "error": "A equipe não tem capacidade de desenvolvimento disponível."}
	var safe_id := String(draft.id).to_lower()
	var id_regex := RegEx.new()
	id_regex.compile("[^a-z0-9_-]")
	safe_id = id_regex.sub(safe_id, "_", true)
	if safe_id == "":
		safe_id = "new_%d" % (state.day_index + 1)
	var product_id := "studio_" + safe_id
	var suffix := 2
	while _product_id_exists(product_id):
		product_id = "studio_%s_%d" % [safe_id, suffix]
		suffix += 1
	var product_offer := {
		"id": product_id, "draft_id": String(draft.id), "name": draft.name.strip_edges(), "category": "smartphone",
		"price": int(ev.get("price", ev.get("suggested_price", 0))),
		"unit_cost": int(ceil(float(ev.get("cost", {}).get("unit_total", 0.0)))),
		"capacity": maxi(1, state.employee_count() * 12), "quality": clampf(float(ev.get("overall", 0.0)), 0.0, 100.0),
		"awareness": 0.08, "rnd_investment": int(ev.get("dev", {}).get("rnd_investment", 0)), "active": true
	}
	var development_plan := DevPlan.estimate(ev, 1.0 / maxf(0.25, factor))
	return game_session.cmd_start_product_development(product_offer, development_plan)

func _product_id_exists(product_id: String) -> bool:
	for product in state.market_products:
		if String(product.get("id", "")) == product_id:
			return true
	return false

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
