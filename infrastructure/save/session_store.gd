class_name SessionStore
extends RefCounted
## Liga a sessão de jogo ao SaveManager: grava a campanha e a reabre a partir de um slot.

## Grava a campanha (cria o slot na primeira vez). Devolve {ok, error, slot}.
static func save(session: GameSession, cat: CountryCatalog = null, saves: SaveManager = null) -> Dictionary:
	var mgr := saves if saves != null else SaveManager.new()
	var st := session.state
	if st.slot == "":
		st.slot = SaveManager.new_slot_id()
	var pack := CompanyFounding.to_save(st, cat)
	var r := mgr.write(st.slot, pack.meta, pack.data)
	r["slot"] = st.slot
	return r

## Abre uma campanha salva. Devolve {ok, error, session}.
static func load_slot(slot: String, saves: SaveManager = null) -> Dictionary:
	var mgr := saves if saves != null else SaveManager.new()
	var r := mgr.read(slot)
	if not bool(r.ok):
		return {"ok": false, "error": String(r.error), "session": null}
	var st := CompanyFounding.state_from_save(r.data)
	if st == null:
		return {"ok": false, "error": "o conteúdo do save é inválido ou de uma versão desconhecida", "session": null}
	st.slot = slot
	var gs := GameSession.new()
	gs.state = st
	return {"ok": true, "error": "", "session": gs}
