extends Node
## Coordenador global do centro de atualizações. A consulta remota é assíncrona e nunca bloqueia o boot.

signal changed()

const DEFAULT_MANIFEST_URL := "https://raw.githubusercontent.com/guilherme814/empirecraft-tycoon/main/data/updates/manifest.json"
const REQUEST_TIMEOUT := 12.0
const MAX_MANIFEST_BYTES := 1048576
const CHECK_INTERVAL := 21600

var _store: UpdateStateStore
var _state: Dictionary = {}
var _manifest: Dictionary = {}
var _http: HTTPRequest
var _checking := false
var _network_status := "local"
var _last_error := ""
var _manifest_source := "bundled"

func _ready() -> void:
	_store = UpdateStateStore.new()
	_state = _store.load_state()
	_load_bundled_manifest()
	_http = HTTPRequest.new()
	_http.timeout = REQUEST_TIMEOUT
	_http.body_size_limit = MAX_MANIFEST_BYTES
	_http.max_redirects = 0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	_emit_changed()
	if DisplayServer.get_name() != "headless":
		call_deferred("_check_on_start")

func _check_on_start() -> void:
	check_for_updates(false)

func _load_bundled_manifest() -> void:
	var file := FileAccess.open("res://data/updates/manifest.json", FileAccess.READ)
	if file == null:
		_last_error = "Manifesto local não encontrado."
		return
	var parsed := ReleaseCatalog.parse_manifest(JSON.parse_string(file.get_as_text()))
	if bool(parsed.get("ok", false)):
		_manifest = parsed.manifest
		_manifest_source = "bundled"
	else:
		_last_error = String(parsed.get("error", "Manifesto local inválido."))

func check_for_updates(force: bool = false) -> Dictionary:
	if _checking:
		return {"ok": false, "error": "Já existe uma verificação em andamento."}
	var now := int(Time.get_unix_time_from_system())
	if not force and now < int(_state.get("retry_after_unix", 0)):
		return {"ok": false, "error": "A próxima verificação automática ainda não venceu."}
	var url := String(ProjectSettings.get_setting("updates/manifest_url", DEFAULT_MANIFEST_URL))
	if not _safe_manifest_url(url):
		_last_error = "URL do manifesto não permitida."
		_network_status = "blocked"
		_emit_changed()
		return {"ok": false, "error": _last_error}
	var headers := PackedStringArray(["Accept: application/json", "Cache-Control: no-cache"])
	if String(_state.get("etag", "")) != "" and _store.load_manifest_cache() != "":
		headers.append("If-None-Match: " + String(_state.etag))
	_checking = true
	_network_status = "checking"
	_last_error = ""
	_emit_changed()
	var err := _http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_checking = false
		_record_failure("Não foi possível iniciar a consulta de atualizações (erro %d)." % err)
		return {"ok": false, "error": _last_error}
	return {"ok": true, "error": ""}

func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	_checking = false
	if result != HTTPRequest.RESULT_SUCCESS:
		_record_failure("Falha de conexão ao consultar novidades (resultado %d)." % result)
		return
	if response_code == 304:
		var cached := _store.load_manifest_cache()
		var cached_result := ReleaseCatalog.parse_manifest(JSON.parse_string(cached))
		if bool(cached_result.get("ok", false)):
			_manifest = cached_result.manifest
			_manifest_source = "remote-cache"
			_record_success(headers)
		else:
			_record_failure("O servidor informou que não houve alterações, mas o cache não é válido.")
		return
	if response_code != 200:
		_record_failure("Servidor de novidades respondeu HTTP %d." % response_code)
		return
	if body.is_empty() or body.size() > MAX_MANIFEST_BYTES:
		_record_failure("Manifesto vazio ou acima do limite de tamanho.")
		return
	var raw := body.get_string_from_utf8()
	var parsed := ReleaseCatalog.parse_manifest(JSON.parse_string(raw))
	if not bool(parsed.get("ok", false)):
		_record_failure("Manifesto remoto recusado: " + String(parsed.get("error", "conteúdo inválido")))
		return
	if not _store.save_manifest_cache(raw):
		_record_failure("Manifesto validado, mas não foi possível armazenar o cache.")
		return
	_manifest = parsed.manifest
	_manifest_source = "remote"
	_record_success(headers)

func _record_success(headers: PackedStringArray) -> void:
	var now := int(Time.get_unix_time_from_system())
	_state["last_check_unix"] = now
	_state["retry_after_unix"] = now + CHECK_INTERVAL
	_state["failure_count"] = 0
	for header in headers:
		if String(header).to_lower().begins_with("etag:"):
			_state["etag"] = String(header).substr(5).strip_edges()
			break
	_store.save_state(_state)
	_network_status = "online"
	_last_error = ""
	_emit_changed()

func _record_failure(message: String) -> void:
	var failures := mini(12, int(_state.get("failure_count", 0)) + 1)
	var backoff := mini(21600, int(300.0 * pow(2.0, float(failures - 1))))
	var now := int(Time.get_unix_time_from_system())
	_state["failure_count"] = failures
	_state["last_check_unix"] = now
	_state["retry_after_unix"] = now + backoff
	_store.save_state(_state)
	_network_status = "offline"
	_last_error = message
	_emit_changed()

func set_channel(channel: String) -> bool:
	if not (channel in ["stable", "beta"]):
		return false
	if String(_state.get("channel", "stable")) == channel:
		return true
	_state["channel"] = channel
	_store.save_state(_state)
	_emit_changed()
	return true

func is_item_read(item_id: String) -> bool:
	return (_state.get("read_item_ids", []) as Array).has(item_id)

func mark_read(item_id: String) -> void:
	if item_id.strip_edges() == "":
		return
	var ids: Array = _state.get("read_item_ids", [])
	if not ids.has(item_id):
		ids.append(item_id)
	_state["read_item_ids"] = ids
	_store.save_state(_state)
	_emit_changed()

func mark_all_read() -> void:
	var ids: Array = _state.get("read_item_ids", [])
	for item in _manifest.get("items", []):
		if String(item.get("channel", "stable")) == "beta" and String(_state.get("channel", "stable")) != "beta":
			continue
		var id := String(item.get("id", ""))
		if id != "" and not ids.has(id):
			ids.append(id)
	_state["read_item_ids"] = ids
	_store.save_state(_state)
	_emit_changed()

func get_items(filter: String = "all", limit: int = 50) -> Array:
	return ReleaseCatalog.items_for(_manifest, String(_state.get("channel", "stable")), filter,
		_state.get("read_item_ids", []), limit)

func snapshot() -> Dictionary:
	var channel := String(_state.get("channel", "stable"))
	var channel_info: Dictionary = _manifest.get("channels", {}).get(channel, {})
	var current := String(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	var latest := String(channel_info.get("latest_version", current))
	var minimum := String(_manifest.get("minimum_supported_version", current))
	var required := SemanticVersion.is_valid(current) and SemanticVersion.is_valid(minimum) and SemanticVersion.compare(current, minimum) < 0
	var available := SemanticVersion.is_valid(current) and SemanticVersion.is_valid(latest) and SemanticVersion.compare(current, latest) < 0
	var message := "Não foi possível verificar a rede; exibindo informações locais." if _network_status == "offline" else "O jogo está atualizado."
	if required:
		message = "Esta versão deixou de receber suporte. Atualize antes de continuar."
	elif available:
		message = "Existe uma versão mais recente disponível."
	return {"current_version": current, "latest_version": latest, "minimum_supported_version": minimum,
		"channel": channel, "network_status": _network_status, "manifest_source": _manifest_source,
		"checking": _checking, "update_available": available, "update_required": required,
		"release_url": String(channel_info.get("release_url", ReleaseCatalog.SAFE_RELEASE_URL)),
		"last_check_unix": int(_state.get("last_check_unix", 0)), "unread_count": ReleaseCatalog.unread_count(_manifest, channel, _state.get("read_item_ids", [])),
		"message": message, "last_error": _last_error}

## Disponibiliza somente um descriptor previamente validado pelo ReleaseCatalog.
## O consumidor ainda precisa baixar, verificar e entregar ao instalador do SO.
func get_update_package(platform: String, architecture: String) -> Dictionary:
	var channel := String(_state.get("channel", "stable"))
	return ReleaseCatalog.select_asset(_manifest, channel, platform, architecture)

func verify_update_package(asset: Dictionary, bytes: PackedByteArray) -> bool:
	return ReleaseCatalog.verify_asset_bytes(asset, bytes)

func open_release_page() -> Error:
	var url := String(snapshot().get("release_url", ""))
	if not ReleaseCatalog.is_safe_release_url(url):
		return ERR_INVALID_PARAMETER
	return OS.shell_open(url)

func _safe_manifest_url(url: String) -> bool:
	return url.begins_with("https://raw.githubusercontent.com/guilherme814/empirecraft-tycoon/") and not url.contains("@") and not url.contains("..") and not url.contains("\\")

func _emit_changed() -> void:
	changed.emit()
