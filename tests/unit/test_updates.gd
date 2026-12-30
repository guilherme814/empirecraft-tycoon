extends RefCounted
## Testes de versionamento, manifesto, filtros editoriais e persistência do centro de atualizações.

static func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

static func run(t) -> void:
	t.ok(SemanticVersion.is_valid("1.2.3"), "SemVer simples aceito")
	t.ok(SemanticVersion.is_valid("v1.2.3-rc.1+build.42"), "SemVer com prefixo, prerelease e build aceito")
	t.ok(not SemanticVersion.is_valid("1.02.3"), "zero à esquerda no core recusado")
	t.ok(not SemanticVersion.is_valid("1.2"), "versão sem patch recusada")
	t.eq(SemanticVersion.compare("1.0.0-alpha", "1.0.0"), -1, "release supera prerelease")
	t.eq(SemanticVersion.compare("1.0.0-alpha.2", "1.0.0-alpha.10"), -1, "identificadores numéricos ordenados numericamente")
	t.eq(SemanticVersion.compare("1.0.0+one", "1.0.0+two"), 0, "build metadata não altera precedência")
	t.eq(SemanticVersion.compare("1.3.0", "1.2.9"), 1, "minor maior")

	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/updates/manifest.json"))
	var parsed := ReleaseCatalog.parse_manifest(raw)
	t.ok(bool(parsed.ok), "manifesto bundled válido: " + String(parsed.get("error", "")))
	var manifest: Dictionary = parsed.manifest
	t.eq(String(manifest.product_id), ReleaseCatalog.PRODUCT_ID, "produto validado")
	t.eq(manifest.items.size(), 2, "duas entradas editoriais carregadas")
	t.ok(ReleaseCatalog.is_safe_release_url("https://github.com/guilherme814/empirecraft-tycoon/releases/download/v1/game.apk"), "link oficial aceito")
	t.ok(not ReleaseCatalog.is_safe_release_url("https://example.com/fake.apk"), "domínio externo recusado")
	t.ok(not ReleaseCatalog.is_safe_release_url("https://github.com/guilherme814/empirecraft-tycoon/releases/../../evil"), "path traversal recusado")
	var all := ReleaseCatalog.items_for(manifest, "stable", "all", [], 20)
	t.eq(all.size(), 2, "feed stable lista as entradas")
	var unread := ReleaseCatalog.items_for(manifest, "stable", "unread", [String(all[0].id)], 20)
	t.eq(unread.size(), 1, "filtro não lidas respeita IDs lidos")
	t.eq(ReleaseCatalog.unread_count(manifest, "stable", [String(all[0].id)]), 1, "contador de não lidas")
	t.eq(ReleaseCatalog.items_for(manifest, "stable", "devlog", [], 20).size(), 1, "filtro de diário de desenvolvimento")
	t.eq(ReleaseCatalog.items_for(manifest, "stable", "updates", [], 20).size(), 0, "guia não é classificado como atualização")

	var payload := "abc".to_utf8_buffer()
	var digest := "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
	var package := {"platform": "android", "architecture": "arm64-v8a", "url": "https://github.com/guilherme814/empirecraft-tycoon/releases/download/v1/game.apk", "sha256": digest, "size_bytes": payload.size()}
	var package_manifest: Dictionary = manifest.duplicate(true)
	package_manifest.channels.stable.assets = [package]
	t.eq(String(ReleaseCatalog.select_asset(package_manifest, "stable", "android", "arm64-v8a").get("sha256", "")), digest, "pacote correto selecionado por plataforma e arquitetura")
	t.ok(ReleaseCatalog.verify_asset_bytes(package, payload), "SHA-256 e tamanho do pacote são verificados")
	t.ok(not ReleaseCatalog.verify_asset_bytes(package, "abd".to_utf8_buffer()), "bytes adulterados são recusados")
	var wrong_size: Dictionary = package.duplicate(true)
	wrong_size.size_bytes = 999
	t.ok(not ReleaseCatalog.verify_asset_bytes(wrong_size, payload), "tamanho divergente é recusado")
	t.ok(ReleaseCatalog.select_asset(package_manifest, "stable", "android", "x86_64").is_empty(), "arquitetura sem pacote não recebe fallback indevido")

	var wrong_product: Dictionary = raw.duplicate(true)
	wrong_product["product_id"] = "outro-app"
	t.ok(not bool(ReleaseCatalog.parse_manifest(wrong_product).ok), "manifesto de outro produto recusado")
	var bad_url: Dictionary = raw.duplicate(true)
	bad_url["channels"]["stable"]["release_url"] = "https://example.org/releases"
	t.ok(not bool(ReleaseCatalog.parse_manifest(bad_url).ok), "manifesto com URL não oficial recusado")
	var duplicate_items: Dictionary = raw.duplicate(true)
	var first_item: Dictionary = duplicate_items["items"][0]
	duplicate_items["items"].append(first_item.duplicate(true))
	t.ok(not bool(ReleaseCatalog.parse_manifest(duplicate_items).ok), "IDs de notícia duplicados recusados")
	var unsupported: Dictionary = raw.duplicate(true)
	unsupported["schema_version"] = 99
	t.ok(not bool(ReleaseCatalog.parse_manifest(unsupported).ok), "schema futuro recusado com segurança")

	var base := "user://updates_test_%d" % (randi() % 1000000)
	var store := UpdateStateStore.new(base)
	var state := UpdateStateStore.defaults()
	state["channel"] = "beta"
	state["read_item_ids"] = ["release-center-intro-0120", "release-center-intro-0120"]
	state["last_check_unix"] = 123456
	state["retry_after_unix"] = 123999
	state["failure_count"] = 3
	state["etag"] = "\"etag-value\""
	t.ok(store.save_state(state), "estado local gravado")
	var loaded := store.load_state()
	t.eq(String(loaded.channel), "beta", "canal beta persiste")
	t.eq(loaded.read_item_ids.size(), 1, "IDs de leitura deduplicados")
	t.eq(int(loaded.last_check_unix), 123456, "data da última consulta persiste")
	t.eq(int(loaded.failure_count), 3, "backoff persiste")
	t.eq(String(loaded.etag), "\"etag-value\"", "ETag persiste")
	t.ok(store.save_manifest_cache("{\"schema_version\":1}"), "cache do manifesto gravado")
	t.ok(store.load_manifest_cache().contains("schema_version"), "cache pode ser recuperado")
	var long_bytes := PackedByteArray()
	long_bytes.resize(1048577)
	long_bytes.fill(120)
	var long_cache := long_bytes.get_string_from_utf8()
	t.ok(not store.save_manifest_cache(long_cache), "cache acima de 1 MiB recusado")
	_remove_dir(base)

	t.eq(String(manifest.channels.stable.latest_version), String(ProjectSettings.get_setting("application/config/version")), "manifesto não anuncia versão inexistente")
