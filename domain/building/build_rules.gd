class_name BuildRules
extends RefCounted
## Regras de construção: grade, colisão, custo e edição dos itens colocados em `CompanyState.build_items`.
## Cada item colocado: {uid, id, floor, cx, cz, rot, color}. (cx, cz) é o canto mínimo da pegada, em células;
## rot 0..3 gira em passos de 90° em torno do centro. O dinheiro passa só por `_charge`/`_credit`, o único ponto a ligar
## ao livro-caixa quando a economia entrar (custo = US$ inteiros).

const MAX_ITEMS := 600
const COORD_LIMIT := 2000

# ------------------------------------------------------------------ geometria

static func size_cells(item: Dictionary, rot: int) -> Vector2i:
	var sz: Array = item.get("size", [1, 1])
	var w := int(sz[0])
	var d := int(sz[1])
	return Vector2i(d, w) if posmod(rot, 2) == 1 else Vector2i(w, d)

static func rect_m(item: Dictionary, cx: int, cz: int, rot: int, cell_m: float) -> Rect2:
	var s := size_cells(item, rot)
	return Rect2(Vector2(float(cx), float(cz)) * cell_m, Vector2(s) * cell_m)

static func center_m(item: Dictionary, cx: int, cz: int, rot: int, cell_m: float) -> Vector2:
	var r := rect_m(item, cx, cz, rot, cell_m)
	return r.position + r.size * 0.5

## Canto (célula) que deixa o centro da pegada mais perto de `center`.
static func origin_for_center(item: Dictionary, center: Vector2, rot: int, cell_m: float) -> Vector2i:
	var s := size_cells(item, rot)
	return Vector2i(roundi(center.x / cell_m - float(s.x) * 0.5), roundi(center.y / cell_m - float(s.y) * 0.5))

## Novo canto ao girar de `rot_from` para `rot_to`, mantendo o centro (a menos de meia célula).
static func rotated_origin(item: Dictionary, cx: int, cz: int, rot_from: int, rot_to: int) -> Vector2i:
	var a := size_cells(item, rot_from)
	var b := size_cells(item, rot_to)
	return Vector2i(cx + int((a.x - b.x) / 2), cz + int((a.y - b.y) / 2))

# ------------------------------------------------------------------ consulta

static func index_of(st: CompanyState, uid: int) -> int:
	for i in st.build_items.size():
		if int(st.build_items[i].get("uid", 0)) == uid:
			return i
	return -1

static func placed(st: CompanyState, uid: int) -> Dictionary:
	var i := index_of(st, uid)
	return st.build_items[i] if i >= 0 else {}

static func items_on(st: CompanyState, floor_id: String) -> Array:
	var out: Array = []
	for p in st.build_items:
		if String(p.get("floor", "")) == floor_id:
			out.append(p)
	return out

## Item colocado cuja pegada contém o ponto (metros). Devolve 0 se não houver. Móvel sobre tapete tem prioridade.
static func uid_at(st: CompanyState, cat: BuildCatalog, floor_id: String, point: Vector2) -> int:
	var best := 0
	var best_walk := true
	for p in items_on(st, floor_id):
		var it := cat.item(String(p.id))
		if it.is_empty():
			continue
		var r := rect_m(it, int(p.cx), int(p.cz), int(p.rot), cat.cell_m)
		if r.has_point(point):
			var walk := bool(it.get("walkable", false))
			if best == 0 or (best_walk and not walk):
				best = int(p.uid)
				best_walk = walk
	return best

## Verifica se o item cabe naquele lugar. `ignore_uid`: item que está sendo movido (não colide consigo mesmo).
static func check(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, item_id: String, floor_id: String,
		cx: int, cz: int, rot: int, ignore_uid: int = 0) -> Dictionary:
	var it := cat.item(item_id)
	if it.is_empty():
		return {"ok": false, "reason": "Item desconhecido."}
	if not (it.floors as Array).has(floor_id) or not plan.has_floor(floor_id):
		return {"ok": false, "reason": "Este item não pode ser colocado neste andar."}
	if absi(cx) > COORD_LIMIT or absi(cz) > COORD_LIMIT:
		return {"ok": false, "reason": "Posição inválida."}
	var r := rect_m(it, cx, cz, rot, cat.cell_m)
	if not plan.bounds(floor_id).grow(0.001).encloses(r):
		return {"ok": false, "reason": "Fora da área construível."}
	for h in plan.hard(floor_id):
		if r.intersects(h, false):
			return {"ok": false, "reason": "Bloqueado por uma parede ou coluna."}
	var walk := bool(it.get("walkable", false))
	if not walk:
		for s in plan.soft(floor_id):
			if r.intersects(s, false):
				return {"ok": false, "reason": "Bloqueado por um móvel fixo ou passagem."}
	for p in items_on(st, floor_id):
		if int(p.uid) == ignore_uid:
			continue
		var other := cat.item(String(p.id))
		if other.is_empty():
			continue
		if walk != bool(other.get("walkable", false)):
			continue   # móvel sobre tapete é permitido
		if r.intersects(rect_m(other, int(p.cx), int(p.cz), int(p.rot), cat.cell_m), false):
			return {"ok": false, "reason": "Já existe um item neste lugar."}
	return {"ok": true, "reason": ""}

# ------------------------------------------------------------------ comandos

static func place(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, item_id: String, floor_id: String,
		cx: int, cz: int, rot: int, color: String = "") -> Dictionary:
	if st.build_items.size() >= MAX_ITEMS:
		return {"ok": false, "error": "Limite de itens da sede atingido."}
	var chk := check(st, cat, plan, item_id, floor_id, cx, cz, posmod(rot, 4))
	if not bool(chk.ok):
		return {"ok": false, "error": String(chk.reason)}
	var price := cat.price_of(item_id)
	if st.money < price:
		return {"ok": false, "error": "Dinheiro insuficiente."}
	var col := _valid_color(cat, item_id, color)
	var uid := st.build_next_uid
	st.build_next_uid += 1
	_charge(st, price)
	st.build_items.append({"uid": uid, "id": item_id, "floor": floor_id, "cx": cx, "cz": cz, "rot": posmod(rot, 4), "color": col})
	st.changed.emit()
	return {"ok": true, "error": "", "uid": uid, "cost": price}

## Move, gira e/ou troca a cor de um item já colocado (sem custo).
static func edit(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, uid: int, cx: int, cz: int, rot: int, color: String) -> Dictionary:
	var i := index_of(st, uid)
	if i < 0:
		return {"ok": false, "error": "Item não encontrado."}
	var p: Dictionary = st.build_items[i]
	var chk := check(st, cat, plan, String(p.id), String(p.floor), cx, cz, posmod(rot, 4), uid)
	if not bool(chk.ok):
		return {"ok": false, "error": String(chk.reason)}
	p["cx"] = cx
	p["cz"] = cz
	p["rot"] = posmod(rot, 4)
	p["color"] = _valid_color(cat, String(p.id), color)
	st.build_items[i] = p
	st.changed.emit()
	return {"ok": true, "error": ""}

static func remove(st: CompanyState, cat: BuildCatalog, uid: int) -> Dictionary:
	var i := index_of(st, uid)
	if i < 0:
		return {"ok": false, "error": "Item não encontrado.", "refund": 0}
	var refund := cat.refund_of(String(st.build_items[i].id))
	st.build_items.remove_at(i)
	_credit(st, refund)
	st.changed.emit()
	return {"ok": true, "error": "", "refund": refund}

static func _valid_color(cat: BuildCatalog, item_id: String, color: String) -> String:
	var cols := cat.colors_of(item_id)
	if cols.is_empty():
		return ""
	return color if cols.has(color) else cat.default_color(item_id)

static func _charge(st: CompanyState, amount: int) -> void:
	st.money -= maxi(0, amount)

static func _credit(st: CompanyState, amount: int) -> void:
	st.money += maxi(0, amount)

## Valor investido nos itens colocados (para a interface; não é patrimônio contábil).
static func invested(st: CompanyState, cat: BuildCatalog) -> int:
	var total := 0
	for p in st.build_items:
		total += cat.price_of(String(p.get("id", "")))
	return total

# ------------------------------------------------------------------ save

## Lê a lista do save sem confiar nela: descarta o que for inválido ou repetido, mantém ids desconhecidos
## (um catálogo futuro pode conhecê-los).
static func sanitize(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	var seen: Dictionary = {}
	for p in raw:
		if typeof(p) != TYPE_DICTIONARY or out.size() >= MAX_ITEMS:
			continue
		var uid := int(p.get("uid", 0))
		var id := String(p.get("id", ""))
		var fl := String(p.get("floor", ""))
		if uid <= 0 or seen.has(uid) or id == "" or not BuildCatalog.FLOORS.has(fl):
			continue
		var color := String(p.get("color", ""))
		out.append({"uid": uid, "id": id, "floor": fl, "cx": clampi(int(p.get("cx", 0)), -COORD_LIMIT, COORD_LIMIT),
			"cz": clampi(int(p.get("cz", 0)), -COORD_LIMIT, COORD_LIMIT), "rot": posmod(int(p.get("rot", 0)), 4),
			"color": color if BuildCatalog._is_hex(color) else ""})
		seen[uid] = true
	return out

static func next_uid_after(items: Array) -> int:
	var m := 0
	for p in items:
		m = maxi(m, int(p.get("uid", 0)))
	return m + 1
