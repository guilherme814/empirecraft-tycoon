class_name UpdateStateStore
extends RefCounted
## Estado local das preferências/leituras do feed. Grava JSON atômico separado dos saves de campanha.

const SCHEMA_VERSION := 1
var state_path: String
var cache_path: String

func _init(base_dir: String = "user://updates") -> void:
	state_path = base_dir.path_join("state.json")
	cache_path = base_dir.path_join("manifest-cache.json")

static func defaults() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "channel": "stable", "read_item_ids": [],
		"last_check_unix": 0, "retry_after_unix": 0, "failure_count": 0, "etag": ""}

func load_state() -> Dictionary:
	if not FileAccess.file_exists(state_path):
		return defaults()
	var raw: Variant = _read_json(state_path)
	if typeof(raw) != TYPE_DICTIONARY:
		return defaults()
	var doc: Dictionary = raw
	if int(doc.get("schema_version", 0)) != SCHEMA_VERSION:
		return defaults()
	var channel := String(doc.get("channel", "stable"))
	if not (channel in ["stable", "beta"]):
		channel = "stable"
	var ids: Array[String] = []
	var seen: Dictionary = {}
	var ids_raw: Variant = doc.get("read_item_ids", [])
	if typeof(ids_raw) == TYPE_ARRAY:
		for value in ids_raw:
			var id := String(value)
			if id.length() >= 3 and id.length() <= 80 and not seen.has(id):
				ids.append(id)
				seen[id] = true
			if ids.size() >= 300:
				break
	return {"schema_version": SCHEMA_VERSION, "channel": channel, "read_item_ids": ids,
		"last_check_unix": maxi(0, int(doc.get("last_check_unix", 0))),
		"retry_after_unix": maxi(0, int(doc.get("retry_after_unix", 0))),
		"failure_count": clampi(int(doc.get("failure_count", 0)), 0, 12),
		"etag": String(doc.get("etag", "")).substr(0, 256)}

func save_state(state: Dictionary) -> bool:
	var clean := defaults()
	var channel := String(state.get("channel", "stable"))
	clean["channel"] = channel if channel in ["stable", "beta"] else "stable"
	var ids: Array = state.get("read_item_ids", [])
	var unique: Array[String] = []
	var seen: Dictionary = {}
	for item in ids:
		var id := String(item)
		if id.length() >= 3 and id.length() <= 80 and not seen.has(id):
			unique.append(id)
			seen[id] = true
		if unique.size() >= 300:
			break
	clean["read_item_ids"] = unique
	clean["last_check_unix"] = maxi(0, int(state.get("last_check_unix", 0)))
	clean["retry_after_unix"] = maxi(0, int(state.get("retry_after_unix", 0)))
	clean["failure_count"] = clampi(int(state.get("failure_count", 0)), 0, 12)
	clean["etag"] = String(state.get("etag", "")).substr(0, 256)
	return _write_atomic(state_path, JSON.stringify(clean, "\t", true))

func load_manifest_cache() -> String:
	if not FileAccess.file_exists(cache_path):
		return ""
	return FileAccess.get_file_as_string(cache_path)

func save_manifest_cache(content: String) -> bool:
	if content.length() > 1048576:
		return false
	return _write_atomic(cache_path, content)

func _read_json(path: String) -> Variant:
	var parser := JSON.new()
	var content := FileAccess.get_file_as_string(path)
	if content == "" or parser.parse(content) != OK:
		return null
	return parser.data

func _write_atomic(path: String, content: String) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	var folder := absolute.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(folder) != OK and not DirAccess.dir_exists_absolute(folder):
		return false
	var tmp := absolute + ".tmp"
	var bak := absolute + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(content)
	f.flush()
	f.close()
	if not FileAccess.file_exists(tmp) or FileAccess.get_file_as_string(tmp) != content:
		DirAccess.remove_absolute(tmp)
		return false
	var had_old := FileAccess.file_exists(absolute)
	if had_old:
		DirAccess.remove_absolute(bak)
		if DirAccess.rename_absolute(absolute, bak) != OK:
			DirAccess.remove_absolute(tmp)
			return false
	if DirAccess.rename_absolute(tmp, absolute) != OK:
		if had_old:
			DirAccess.rename_absolute(bak, absolute)
		DirAccess.remove_absolute(tmp)
		return false
	if had_old:
		DirAccess.remove_absolute(bak)
	return true
