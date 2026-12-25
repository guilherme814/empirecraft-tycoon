class_name SaveManager
extends RefCounted
## Gerencia as campanhas salvas em disco (um arquivo JSON por campanha).
## - Formato versionado (`format_version`) com soma de verificação; saves de versão mais nova são recusados com mensagem clara.
## - Escrita atômica: grava em arquivo temporário, relê e valida, só então troca o definitivo (o anterior vira .bak até o fim).
##   Falha no meio nunca deixa um save pela metade nem destrói o save anterior.
## - Nunca apaga nem reescreve um save inválido por conta própria.

const FORMAT_VERSION := 1
const EXT := ".json"

var dir: String

func _init(base_dir: String = "user://saves") -> void:
	dir = base_dir

func _path(slot: String) -> String:
	return "%s/%s%s" % [dir, slot, EXT]

## Só letras, números, "_" e "-": impede caminhos como "../x" e nomes estranhos.
static func valid_slot(slot: String) -> bool:
	if slot == "" or slot.length() > 64:
		return false
	var re := RegEx.new()
	re.compile("^[A-Za-z0-9_\\-]+$")
	return re.search(slot) != null

static func new_slot_id() -> String:
	return "c%d_%04x" % [int(Time.get_unix_time_from_system()), randi() % 0xFFFF]

## O JSON devolve todo número como decimal; por isso a soma é calculada sobre a forma já normalizada (ida e volta),
## igual na gravação e na leitura. Quem lê um save deve converter com int()/float() explicitamente.
static func _checksum(meta: Dictionary, data: Dictionary) -> String:
	var norm: Variant = JSON.parse_string(JSON.stringify({"meta": meta, "data": data}, "", true))
	return JSON.stringify(norm, "", true).sha256_text()

## Lê e valida um save. Devolve {ok, error, meta, data, saved_at, slot}.
func read(slot: String) -> Dictionary:
	var res := {"ok": false, "error": "", "meta": {}, "data": {}, "saved_at": 0, "slot": slot}
	if not valid_slot(slot):
		res.error = "identificador inválido"
		return res
	var p := _path(slot)
	if not FileAccess.file_exists(p):
		res.error = "arquivo não encontrado"
		return res
	return _parse(FileAccess.get_file_as_string(p), slot)

func _parse(text: String, slot: String) -> Dictionary:
	var res := {"ok": false, "error": "", "meta": {}, "data": {}, "saved_at": 0, "slot": slot}
	var j := JSON.new()
	if text.strip_edges() == "" or j.parse(text) != OK or typeof(j.data) != TYPE_DICTIONARY:
		res.error = "arquivo corrompido ou vazio"
		return res
	var d: Dictionary = j.data
	var fv := int(d.get("format_version", 0))
	if fv < 1:
		res.error = "formato desconhecido"
		return res
	if fv > FORMAT_VERSION:
		res.error = "salvo por uma versão mais nova do jogo (formato %d)" % fv
		return res
	if typeof(d.get("meta")) != TYPE_DICTIONARY or typeof(d.get("data")) != TYPE_DICTIONARY:
		res.error = "estrutura incompleta"
		return res
	if String(d.get("checksum", "")) != _checksum(d.meta, d.data):
		res.error = "soma de verificação não confere (arquivo alterado ou incompleto)"
		return res
	res.ok = true
	res.meta = _migrate_meta(d.meta, fv)
	res.data = _migrate_data(d.data, fv)
	res.saved_at = int(d.get("saved_at", 0))
	return res

## Pontos de migração: cada versão futura do formato acrescenta o seu passo aqui.
func _migrate_meta(m: Dictionary, _from: int) -> Dictionary:
	return m

func _migrate_data(d: Dictionary, _from: int) -> Dictionary:
	return d

## Grava de forma atômica. Devolve {ok, error}.
func write(slot: String, meta: Dictionary, data: Dictionary, saved_at: int = -1) -> Dictionary:
	if not valid_slot(slot):
		return {"ok": false, "error": "identificador inválido"}
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		return {"ok": false, "error": "não foi possível criar a pasta de saves"}
	var ts := saved_at if saved_at >= 0 else int(Time.get_unix_time_from_system())
	var doc := {"format_version": FORMAT_VERSION, "saved_at": ts, "meta": meta, "data": data, "checksum": _checksum(meta, data)}
	var text := JSON.stringify(doc, "\t", true)
	var final_p := _path(slot)
	var tmp_p := final_p + ".tmp"
	var bak_p := final_p + ".bak"
	var f := FileAccess.open(tmp_p, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "não foi possível gravar (erro %d)" % FileAccess.get_open_error()}
	f.store_string(text)
	f.flush()
	f.close()
	# confere o que foi realmente gravado antes de trocar o definitivo
	if not bool(_parse(FileAccess.get_file_as_string(tmp_p), slot).ok):
		DirAccess.remove_absolute(tmp_p)
		return {"ok": false, "error": "a verificação após gravar falhou; o save anterior foi mantido"}
	var had_old := FileAccess.file_exists(final_p)
	if had_old:
		DirAccess.remove_absolute(bak_p)
		if DirAccess.rename_absolute(final_p, bak_p) != OK:
			DirAccess.remove_absolute(tmp_p)
			return {"ok": false, "error": "não foi possível preservar o save anterior"}
	if DirAccess.rename_absolute(tmp_p, final_p) != OK:
		if had_old:
			DirAccess.rename_absolute(bak_p, final_p)   # restaura o anterior
		DirAccess.remove_absolute(tmp_p)
		return {"ok": false, "error": "não foi possível concluir a gravação"}
	if had_old:
		DirAccess.remove_absolute(bak_p)
	return {"ok": true, "error": ""}

## Lista todos os saves (válidos e inválidos), do mais recente para o mais antigo.
## Entradas: {slot, valid, error, meta, saved_at}. Arquivos .tmp/.bak não contam como saves.
func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if not f.ends_with(EXT):
			continue
		var slot := f.get_basename()
		var r := read(slot)
		out.append({"slot": slot, "valid": r.ok, "error": r.error, "meta": r.meta, "saved_at": r.saved_at})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.saved_at) > int(b.saved_at))
	return out

func latest_valid() -> Dictionary:
	for e in list():
		if bool(e.valid):
			return e
	return {}

func delete(slot: String) -> bool:
	if not valid_slot(slot):
		return false
	return DirAccess.remove_absolute(_path(slot)) == OK
