class_name DraftBook
extends RefCounted
## Rascunhos de smartphone guardados na campanha (CompanyState.drafts, como dicionários). Domínio puro.

const MAX_DRAFTS := 30

static func next_id(st: CompanyState) -> String:
	var n := 1
	for d in st.drafts:
		var id := String(d.get("id", ""))
		if id.begins_with("sp"):
			n = maxi(n, int(id.substr(2)) + 1)
	return "sp%d" % n

## Grava (cria ou substitui) o rascunho. Devolve {ok, error, id}.
static func save(st: CompanyState, d: SmartphoneDraft, cat: SmartphoneCatalog) -> Dictionary:
	var probe := SmartphoneDraft.from_dict(d.to_dict() if d.id != "" else _with_id(d, "tmp"), cat)
	if probe == null:
		return {"ok": false, "error": "Rascunho inválido.", "id": ""}
	if d.id == "":
		if st.drafts.size() >= MAX_DRAFTS:
			return {"ok": false, "error": "Limite de %d rascunhos atingido." % MAX_DRAFTS, "id": ""}
		d.id = next_id(st)
		d.created_day = st.day_index + 1
	var data := d.to_dict()
	for i in st.drafts.size():
		if String(st.drafts[i].id) == d.id:
			st.drafts[i] = data
			st.changed.emit()
			return {"ok": true, "error": "", "id": d.id}
	st.drafts.append(data)
	st.changed.emit()
	return {"ok": true, "error": "", "id": d.id}

static func remove(st: CompanyState, id: String) -> bool:
	for i in st.drafts.size():
		if String(st.drafts[i].id) == id:
			st.drafts.remove_at(i)
			st.changed.emit()
			return true
	return false

## Rascunhos que ainda são válidos para o catálogo atual (os inválidos são ignorados, nunca apagados).
static func load_all(st: CompanyState, cat: SmartphoneCatalog) -> Array:
	var out: Array = []
	for data in st.drafts:
		var d := SmartphoneDraft.from_dict(data, cat)
		if d != null:
			out.append(d)
	return out

static func _with_id(d: SmartphoneDraft, id: String) -> Dictionary:
	var x := d.to_dict()
	x["id"] = id
	return x
