class_name ReleaseCatalog
extends RefCounted
## Valida o manifesto remoto/local antes de expor versões, links ou conteúdo à interface.

const SCHEMA_VERSION := 1
const PRODUCT_ID := "empirecraft-tycoon"
const MAX_ITEMS := 200
const SAFE_RELEASE_URL := "https://github.com/guilherme814/empirecraft-tycoon/releases"

static func parse_manifest(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {"ok": false, "error": "Manifesto não é um objeto JSON.", "manifest": {}}
	var source: Dictionary = raw
	if int(source.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "Versão do manifesto não suportada.", "manifest": {}}
	if String(source.get("product_id", "")) != PRODUCT_ID:
		return {"ok": false, "error": "Manifesto pertence a outro produto.", "manifest": {}}
	var minimum := String(source.get("minimum_supported_version", ""))
	if not SemanticVersion.is_valid(minimum):
		return {"ok": false, "error": "Versão mínima suportada é inválida.", "manifest": {}}
	var channels_raw: Variant = source.get("channels", null)
	if typeof(channels_raw) != TYPE_DICTIONARY:
		return {"ok": false, "error": "Manifesto não contém canais de distribuição.", "manifest": {}}
	var channels: Dictionary = {}
	for channel_name in ["stable", "beta"]:
		var ch: Variant = channels_raw.get(channel_name, null)
		if typeof(ch) != TYPE_DICTIONARY:
			return {"ok": false, "error": "Canal ausente: " + channel_name, "manifest": {}}
		var latest := String(ch.get("latest_version", ""))
		var release_url := String(ch.get("release_url", ""))
		if not SemanticVersion.is_valid(latest):
			return {"ok": false, "error": "Versão mais recente inválida no canal " + channel_name, "manifest": {}}
		if not is_safe_release_url(release_url):
			return {"ok": false, "error": "URL de atualização não permitida no canal " + channel_name, "manifest": {}}
		var assets: Array = []
		var assets_raw: Variant = ch.get("assets", [])
		if typeof(assets_raw) != TYPE_ARRAY or (assets_raw as Array).size() > 12:
			return {"ok": false, "error": "Lista de pacotes inválida.", "manifest": {}}
		for asset_raw in assets_raw:
			if typeof(asset_raw) != TYPE_DICTIONARY:
				return {"ok": false, "error": "Pacote de atualização inválido.", "manifest": {}}
			var asset: Dictionary = asset_raw
			var url := String(asset.get("url", ""))
			var digest := String(asset.get("sha256", "")).to_lower()
			var size := int(asset.get("size_bytes", 0))
			if not is_safe_release_url(url) or not _valid_sha256(digest) or size < 1 or size > 2000000000:
				return {"ok": false, "error": "Pacote contém URL, hash ou tamanho inválido.", "manifest": {}}
			assets.append({"platform": String(asset.get("platform", "android")), "architecture": String(asset.get("architecture", "universal")),
				"url": url, "sha256": digest, "size_bytes": size})
		channels[channel_name] = {"latest_version": latest, "release_url": release_url, "assets": assets}
	if SemanticVersion.compare(minimum, String(channels.stable.latest_version)) > 0:
		return {"ok": false, "error": "Versão mínima é superior à versão estável publicada.", "manifest": {}}
	var items_raw: Variant = source.get("items", [])
	if typeof(items_raw) != TYPE_ARRAY or (items_raw as Array).size() > MAX_ITEMS:
		return {"ok": false, "error": "Feed de novidades excede o limite permitido.", "manifest": {}}
	var items: Array[Dictionary] = []
	var seen: Dictionary = {}
	for raw_item in items_raw:
		if typeof(raw_item) != TYPE_DICTIONARY:
			return {"ok": false, "error": "Uma entrada do feed não é válida.", "manifest": {}}
		var item: Dictionary = raw_item
		var id := String(item.get("id", ""))
		var kind := String(item.get("kind", ""))
		var channel := String(item.get("channel", "stable"))
		var version := String(item.get("version", ""))
		var date := String(item.get("date", ""))
		var title := String(item.get("title", "")).strip_edges()
		var summary := String(item.get("summary", "")).strip_edges()
		var body := String(item.get("body", "")).strip_edges()
		if not _valid_id(id) or seen.has(id):
			return {"ok": false, "error": "Identificador de novidade inválido ou duplicado.", "manifest": {}}
		if not (kind in ["release", "devlog", "event", "maintenance", "guide"]):
			return {"ok": false, "error": "Tipo de novidade desconhecido: " + kind, "manifest": {}}
		if not (channel in ["stable", "beta"]) or not SemanticVersion.is_valid(version):
			return {"ok": false, "error": "Canal ou versão inválida em " + id, "manifest": {}}
		if not _valid_date(date) or title == "" or title.length() > 120 or summary == "" or summary.length() > 260 or body.length() > 4000:
			return {"ok": false, "error": "Conteúdo ou data inválida em " + id, "manifest": {}}
		var priority := String(item.get("priority", "normal"))
		if not (priority in ["normal", "important", "critical"]):
			return {"ok": false, "error": "Prioridade inválida em " + id, "manifest": {}}
		var tags: Array[String] = []
		var tags_raw: Variant = item.get("tags", [])
		if typeof(tags_raw) != TYPE_ARRAY or (tags_raw as Array).size() > 8:
			return {"ok": false, "error": "Tags inválidas em " + id, "manifest": {}}
		for tag in tags_raw:
			var tag_text := String(tag).strip_edges()
			if tag_text == "" or tag_text.length() > 32:
				return {"ok": false, "error": "Tag inválida em " + id, "manifest": {}}
			tags.append(tag_text)
		seen[id] = true
		items.append({"id": id, "kind": kind, "channel": channel, "version": version, "date": date,
			"title": title, "summary": summary, "body": body, "priority": priority, "tags": tags})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if String(a.date) == String(b.date):
			return String(a.id) > String(b.id)
		return String(a.date) > String(b.date))
	var out := {"schema_version": SCHEMA_VERSION, "product_id": PRODUCT_ID, "minimum_supported_version": minimum,
		"channels": channels, "items": items, "generated_at": String(source.get("generated_at", ""))}
	return {"ok": true, "error": "", "manifest": out}

## Seleciona somente pacotes explicitamente destinados à plataforma/arquitetura.
## Nunca escolhe um pacote por URL ou nome fornecido pela interface.
static func select_asset(manifest: Dictionary, channel: String, platform: String, architecture: String) -> Dictionary:
	if not (channel in ["stable", "beta"]):
		return {}
	var channels: Dictionary = manifest.get("channels", {})
	var info: Variant = channels.get(channel, null)
	if typeof(info) != TYPE_DICTIONARY:
		return {}
	var assets: Variant = info.get("assets", [])
	if typeof(assets) != TYPE_ARRAY:
		return {}
	var universal: Dictionary = {}
	for candidate in assets:
		if typeof(candidate) != TYPE_DICTIONARY:
			continue
		var asset: Dictionary = candidate
		if String(asset.get("platform", "")) != platform:
			continue
		if String(asset.get("architecture", "")) == architecture:
			return asset.duplicate(true) if _valid_asset_descriptor(asset) else {}
		if String(asset.get("architecture", "")) == "universal":
			universal = asset
	return universal.duplicate(true) if not universal.is_empty() and _valid_asset_descriptor(universal) else {}

## Verifica tamanho e SHA-256 dos bytes já baixados. Não executa nem instala o conteúdo.
static func verify_asset_bytes(asset: Dictionary, bytes: PackedByteArray) -> bool:
	if not _valid_asset_descriptor(asset) or bytes.size() != int(asset.get("size_bytes", -1)):
		return false
	var hashing := HashingContext.new()
	if hashing.start(HashingContext.HASH_SHA256) != OK:
		return false
	if hashing.update(bytes) != OK:
		return false
	return hashing.finish().hex_encode() == String(asset.get("sha256", "")).to_lower()

static func _valid_asset_descriptor(asset: Dictionary) -> bool:
	return is_safe_release_url(String(asset.get("url", ""))) and _valid_sha256(String(asset.get("sha256", "")).to_lower()) and int(asset.get("size_bytes", 0)) > 0 and int(asset.get("size_bytes", 0)) <= 2000000000

static func items_for(manifest: Dictionary, channel: String, filter: String = "all", read_ids: Array = [], limit: int = 50) -> Array:
	var out: Array = []
	var items: Array = manifest.get("items", [])
	for item in items:
		if String(item.get("channel", "stable")) == "beta" and channel != "beta":
			continue
		var id := String(item.get("id", ""))
		if filter == "unread" and read_ids.has(id):
			continue
		if filter == "updates" and not (String(item.get("kind", "")) in ["release", "maintenance"]):
			continue
		if filter == "devlog" and String(item.get("kind", "")) != "devlog":
			continue
		out.append(item.duplicate(true))
		if out.size() >= maxi(1, limit):
			break
	return out

static func unread_count(manifest: Dictionary, channel: String, read_ids: Array) -> int:
	var count := 0
	for item in manifest.get("items", []):
		if String(item.get("channel", "stable")) == "beta" and channel != "beta":
			continue
		if not read_ids.has(String(item.get("id", ""))):
			count += 1
	return count

static func is_safe_release_url(value: String) -> bool:
	return value.begins_with(SAFE_RELEASE_URL) and not value.contains("@") and not value.contains("..") and not value.contains("\\")

static func _valid_id(value: String) -> bool:
	if value.length() < 3 or value.length() > 80:
		return false
	var re := RegEx.new()
	re.compile("^[a-z0-9][a-z0-9._-]+$")
	return re.search(value) != null

static func _valid_date(value: String) -> bool:
	var re := RegEx.new()
	re.compile("^20[0-9]{2}-[0-9]{2}-[0-9]{2}$")
	if re.search(value) == null:
		return false
	var parts := value.split("-")
	var month := int(parts[1])
	var day := int(parts[2])
	return month >= 1 and month <= 12 and day >= 1 and day <= 31

static func _valid_sha256(value: String) -> bool:
	if value.length() != 64:
		return false
	for i in value.length():
		var code := value.unicode_at(i)
		if not ((code >= 48 and code <= 57) or (code >= 97 and code <= 102)):
			return false
	return true
