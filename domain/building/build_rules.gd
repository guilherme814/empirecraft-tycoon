class_name BuildRules
extends RefCounted
## Regras de construção: grade, colisão, custo e edição dos itens colocados em `CompanyState.build_items`.
## Cada item colocado: {uid, id, floor, cx, cz, rot, tilt, color}. (cx, cz) é o canto mínimo da pegada, em células;
## rot 0..3 gira em passos de 90° em torno do centro; tilt (−45..45, de 15 em 15) é o ajuste fino por cima disso:
## o giro total é rot·90° + tilt. O dinheiro passa só por `_charge`/`_credit`, o único ponto a ligar ao livro-caixa
## quando a economia entrar (custo = US$ inteiros).
##
## Três estados de posicionamento (`check`): válido (verde), inválido (vermelho: colisão física, fora da área ou
## passagem bloqueada) e válido com aviso (amarelo: passagem estreitada ou sem espaço de acesso).
## Colisão física (paredes, colunas, móveis) é diferente de área funcional: corredores (`plan.walk`) aceitam móveis,
## mas a largura livre que sobra decide o aviso; a zona de acesso de um item (onde a cadeira recua) é avisada, não bloqueada.

const MAX_ITEMS := 600
const COORD_LIMIT := 2000
const TILT_STEP := 15
const TILT_MAX := 45
const MIN_PASS := 0.9        # largura mínima de passagem livre num corredor, em metros (regra de jogo provisória)
const PASS_EPS := 0.05       # estreitar menos que isso não conta
const SLICE_M := 0.2         # passo da varredura da passagem, em metros

# ------------------------------------------------------------------ rotação e pegada

## Ajuste fino válido: múltiplo de 15° entre −45° e 45°.
static func snap_tilt(t: int) -> int:
	return clampi(roundi(float(t) / float(TILT_STEP)) * TILT_STEP, -TILT_MAX, TILT_MAX)

## Giro total, em graus, no sentido de `Basis(Vector3.UP, a)`.
static func yaw_deg(rot: int, tilt: int) -> float:
	return float(posmod(rot, 4)) * 90.0 + float(tilt)

## Pegada do item (caixa girada pelo ajuste fino em torno do centro da célula).
static func footprint(item: Dictionary, cx: int, cz: int, rot: int, tilt: int, cell_m: float) -> Obb:
	var s := size_cells(item, rot)
	return Obb.make(center_m(item, cx, cz, rot, cell_m), Vector2(s) * cell_m, float(tilt))

static func footprint_of(cat: BuildCatalog, p: Dictionary) -> Obb:
	var it := cat.item(String(p.get("id", "")))
	if it.is_empty():
		return null
	return footprint(it, int(p.cx), int(p.cz), int(p.rot), int(p.get("tilt", 0)), cat.cell_m)

## Zonas de acesso do item já posicionadas no mundo (ex.: onde a cadeira recua).
static func access_zones(cat: BuildCatalog, item_id: String, cx: int, cz: int, rot: int, tilt: int) -> Array:
	var out: Array = []
	var zones := cat.access_of(item_id)
	if zones.is_empty():
		return out
	var it := cat.item(item_id)
	var c := center_m(it, cx, cz, rot, cat.cell_m)
	var a := deg_to_rad(yaw_deg(rot, tilt))
	var ca := cos(a)
	var sa := sin(a)
	for z in zones:
		var o: Vector2 = z.center
		var w := Vector2(o.x * ca + o.y * sa, -o.x * sa + o.y * ca)
		out.append({"label": String(z.label), "obb": Obb.make(c + w, z.size, yaw_deg(rot, tilt))})
	return out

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
		var fp := footprint(it, int(p.cx), int(p.cz), int(p.rot), int(p.get("tilt", 0)), cat.cell_m)
		if fp.has_point(point):
			var walk := bool(it.get("walkable", false))
			if best == 0 or (best_walk and not walk):
				best = int(p.uid)
				best_walk = walk
	return best

## Verifica se o item cabe naquele lugar. `ignore_uid`: item que está sendo movido (não colide consigo mesmo).
## Devolve {ok, reason, warn, warning, warnings}: `ok` false = vermelho (com `reason`); `ok` true e `warn` true = amarelo.
static func check(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, item_id: String, floor_id: String,
		cx: int, cz: int, rot: int, ignore_uid: int = 0, tilt: int = 0) -> Dictionary:
	var it := cat.item(item_id)
	if it.is_empty():
		return _red("Item desconhecido.")
	if not (it.floors as Array).has(floor_id) or not plan.has_floor(floor_id):
		return _red("Este item não pode ser colocado neste andar.")
	if absi(cx) > COORD_LIMIT or absi(cz) > COORD_LIMIT:
		return _red("Posição inválida.")
	tilt = snap_tilt(tilt)
	var fp := footprint(it, cx, cz, rot, tilt, cat.cell_m)
	if not fp.inside(plan.bounds(floor_id).grow(0.001)):
		return _red("Fora da área construível.")
	for h in plan.hard(floor_id):
		if fp.overlaps_rect(h):
			return _red("Bloqueado por uma parede ou coluna.")
	var walk := bool(it.get("walkable", false))
	if not walk:
		for s in plan.soft(floor_id):
			if fp.overlaps_rect(s):
				return _red("Bloqueado por um móvel fixo ou área reservada.")
	var others: Array = []   # {p, it, fp} dos itens que já estão no andar
	for p in items_on(st, floor_id):
		if int(p.uid) == ignore_uid:
			continue
		var other := cat.item(String(p.id))
		if other.is_empty():
			continue
		var ofp := footprint(other, int(p.cx), int(p.cz), int(p.rot), int(p.get("tilt", 0)), cat.cell_m)
		others.append({"p": p, "it": other, "fp": ofp})
		if walk != bool(other.get("walkable", false)):
			continue   # móvel sobre tapete é permitido
		if fp.overlaps(ofp):
			return _red("Já existe um item neste lugar.")
	if walk:
		return {"ok": true, "reason": "", "warn": false, "warning": "", "warnings": []}
	# áreas funcionais: corredores e acesso
	var warnings: Array[String] = []
	var pass_res := _passage(plan, floor_id, fp, others)
	if String(pass_res.red) != "":
		return _red(String(pass_res.red))
	if String(pass_res.yellow) != "":
		warnings.append(String(pass_res.yellow))
	if not bool(it.get("ignores_access", false)):
		var blocked := _blocked_access_of_others(cat, fp, others)
		if not blocked.is_empty():
			warnings.append("Bloqueia o acesso a %s." % (blocked[0] if blocked.size() == 1 else "%d itens" % blocked.size()))
	var own := _own_access_blocked(cat, plan, floor_id, item_id, cx, cz, rot, tilt, others)
	if own != "":
		warnings.append("Sem espaço livre para %s." % own)
	return {"ok": true, "reason": "", "warn": not warnings.is_empty(), "warning": (warnings[0] if not warnings.is_empty() else ""), "warnings": warnings}

static func _red(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "warn": false, "warning": "", "warnings": []}

## Largura livre do corredor: maior vão contínuo entre os obstáculos, medido em fatias ao longo do corredor.
## Vermelho se o item deixa menos que MIN_PASS (e piora o que já havia); amarelo se só estreita.
static func _passage(plan: BuildPlan, floor_id: String, fp: Obb, others: Array) -> Dictionary:
	var res := {"red": "", "yellow": ""}
	for z in plan.walk(floor_id):
		var zr: Rect2 = z
		if not fp.overlaps_rect(zr):
			continue
		var along_x := zr.size.x >= zr.size.y
		var a0: float = zr.position.x if along_x else zr.position.y
		var alen: float = zr.size.x if along_x else zr.size.y
		var cross: float = zr.size.y if along_x else zr.size.x
		var blockers: Array = []
		for h in plan.hard(floor_id):
			if zr.intersects(h, false):
				blockers.append(Obb.from_rect(h))
		for sft in plan.soft(floor_id):
			if zr.intersects(sft, false):
				blockers.append(Obb.from_rect(sft))
		for o in others:
			if not bool((o.it as Dictionary).get("walkable", false)) and zr.intersects((o.fp as Obb).aabb, false):
				blockers.append(o.fp)
		var lo := maxf(a0, (fp.aabb.position.x if along_x else fp.aabb.position.y))
		var hi := minf(a0 + alen, (fp.aabb.end.x if along_x else fp.aabb.end.y))
		var base_min := cross
		var new_min := cross
		var t := lo + SLICE_M * 0.5
		while t < hi:
			var org := Vector2(t, zr.position.y) if along_x else Vector2(zr.position.x, t)
			var dir := Vector2(0, 1) if along_x else Vector2(1, 0)
			var ivs: Array = []
			for b in blockers:
				var sp: Vector2 = (b as Obb).line_span(org, dir)
				if sp.x < sp.y:
					ivs.append(Vector2(clampf(sp.x, 0.0, cross), clampf(sp.y, 0.0, cross)))
			base_min = minf(base_min, _max_gap(ivs, cross))
			var sp2: Vector2 = fp.line_span(org, dir)
			if sp2.x < sp2.y:
				ivs.append(Vector2(clampf(sp2.x, 0.0, cross), clampf(sp2.y, 0.0, cross)))
			new_min = minf(new_min, _max_gap(ivs, cross))
			t += SLICE_M
		if new_min < base_min - PASS_EPS:
			if new_min < MIN_PASS:
				res.red = "Bloqueia a passagem dos funcionários (restam %s m)." % _m1(new_min)
				return res
			if String(res.yellow) == "":
				res.yellow = "Estreita a passagem (restam %s m)." % _m1(new_min)
	return res

static func _m1(v: float) -> String:
	return String.num(v, 1).replace(".", ",")

## Maior vão contínuo de [0, length] que os intervalos não cobrem.
static func _max_gap(ivs: Array, length: float) -> float:
	ivs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var best := 0.0
	var cur := 0.0
	for iv in ivs:
		if iv.x > cur:
			best = maxf(best, iv.x - cur)
		cur = maxf(cur, iv.y)
	return maxf(best, length - cur)

## Um nome por item (com zona de acesso) cuja área de acesso o novo item invade.
static func _blocked_access_of_others(cat: BuildCatalog, fp: Obb, others: Array) -> Array[String]:
	var out: Array[String] = []
	for o in others:
		var p: Dictionary = o.p
		var id := String(p.id)
		for z in access_zones(cat, id, int(p.cx), int(p.cz), int(p.rot), int(p.get("tilt", 0))):
			if fp.overlaps(z.obb):
				out.append(String((o.it as Dictionary).get("name", id)))   # um por item, mesmo que o nome se repita
				break
	return out

## Rótulo da primeira zona de acesso do próprio item que está obstruída; "" se está livre.
static func _own_access_blocked(cat: BuildCatalog, plan: BuildPlan, floor_id: String, item_id: String,
		cx: int, cz: int, rot: int, tilt: int, others: Array) -> String:
	var b := plan.bounds(floor_id).grow(0.001)
	for z in access_zones(cat, item_id, cx, cz, rot, tilt):
		var zo: Obb = z.obb
		var blocked := not zo.inside(b)
		if not blocked:
			for h in plan.hard(floor_id):
				if zo.overlaps_rect(h):
					blocked = true
					break
		if not blocked:
			for sft in plan.soft(floor_id):
				if zo.overlaps_rect(sft):
					blocked = true
					break
		if not blocked:
			for o in others:
				var oit: Dictionary = o.it
				if bool(oit.get("walkable", false)) or bool(oit.get("ignores_access", false)):
					continue
				if zo.overlaps(o.fp):
					blocked = true
					break
		if blocked:
			return String(z.label) if String(z.label) != "" else "usar o item"
	return ""

# ------------------------------------------------------------------ comandos

static func place(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, item_id: String, floor_id: String,
		cx: int, cz: int, rot: int, color: String = "", tilt: int = 0) -> Dictionary:
	if st.build_items.size() >= MAX_ITEMS:
		return {"ok": false, "error": "Limite de itens da sede atingido."}
	var chk := check(st, cat, plan, item_id, floor_id, cx, cz, posmod(rot, 4), 0, tilt)
	if not bool(chk.ok):
		return {"ok": false, "error": String(chk.reason)}
	var price := cat.price_of(item_id)
	if st.money < price:
		return {"ok": false, "error": "Dinheiro insuficiente."}
	var col := _valid_color(cat, item_id, color)
	var uid := st.build_next_uid
	st.build_next_uid += 1
	_charge(st, price)
	var entry := {"uid": uid, "id": item_id, "floor": floor_id, "cx": cx, "cz": cz, "rot": posmod(rot, 4),
		"tilt": snap_tilt(tilt), "color": col}
	st.build_items.append(entry)
	st.changed.emit()
	return {"ok": true, "error": "", "uid": uid, "cost": price, "item": entry.duplicate(), "warn": bool(chk.warn), "warning": String(chk.warning)}

## Move, gira e/ou troca a cor de um item já colocado (sem custo).
static func edit(st: CompanyState, cat: BuildCatalog, plan: BuildPlan, uid: int, cx: int, cz: int, rot: int, color: String,
		tilt: int = 0) -> Dictionary:
	var i := index_of(st, uid)
	if i < 0:
		return {"ok": false, "error": "Item não encontrado."}
	var p: Dictionary = st.build_items[i]
	var chk := check(st, cat, plan, String(p.id), String(p.floor), cx, cz, posmod(rot, 4), uid, tilt)
	if not bool(chk.ok):
		return {"ok": false, "error": String(chk.reason)}
	var before := p.duplicate()
	p["cx"] = cx
	p["cz"] = cz
	p["rot"] = posmod(rot, 4)
	p["tilt"] = snap_tilt(tilt)
	p["color"] = _valid_color(cat, String(p.id), color)
	st.build_items[i] = p
	st.changed.emit()
	return {"ok": true, "error": "", "before": before, "after": p.duplicate(), "warn": bool(chk.warn), "warning": String(chk.warning)}

static func remove(st: CompanyState, cat: BuildCatalog, uid: int) -> Dictionary:
	var i := index_of(st, uid)
	if i < 0:
		return {"ok": false, "error": "Item não encontrado.", "refund": 0}
	var refund := cat.refund_of(String(st.build_items[i].id))
	var gone: Dictionary = (st.build_items[i] as Dictionary).duplicate()
	st.build_items.remove_at(i)
	_credit(st, refund)
	st.changed.emit()
	return {"ok": true, "error": "", "refund": refund, "item": gone}

## Usados só pelo histórico (desfazer/refazer): mexem na lista sem passar pela regra de custo normal.
static func drop(st: CompanyState, uid: int) -> bool:
	var i := index_of(st, uid)
	if i < 0:
		return false
	st.build_items.remove_at(i)
	st.changed.emit()
	return true

static func restore(st: CompanyState, entry: Dictionary) -> bool:
	if index_of(st, int(entry.get("uid", 0))) >= 0 or st.build_items.size() >= MAX_ITEMS:
		return false
	st.build_items.append(entry.duplicate())
	st.build_next_uid = maxi(st.build_next_uid, int(entry.uid) + 1)
	st.changed.emit()
	return true

## Só o dinheiro, para o histórico. Devolve false se faltar saldo (nada é cobrado).
static func spend(st: CompanyState, amount: int) -> bool:
	if st.money < amount:
		return false
	_charge(st, amount)
	return true

static func refund(st: CompanyState, amount: int) -> void:
	_credit(st, amount)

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
			"tilt": snap_tilt(int(p.get("tilt", 0))), "color": color if BuildCatalog._is_hex(color) else ""})
		seen[uid] = true
	return out

static func next_uid_after(items: Array) -> int:
	var m := 0
	for p in items:
		m = maxi(m, int(p.get("uid", 0)))
	return m + 1
