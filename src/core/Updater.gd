class_name Updater
extends RefCounted
## Verificação de atualização do Device Empire. A instalação é sempre confirmada pelo Android.

const MANIFEST_URL := "https://github.com/guilherme814/empirecraft-tycoon/releases/download/latest-build/version.json"
const RELEASE_URL := "https://github.com/guilherme814/empirecraft-tycoon/releases/tag/latest-build"
const PACKAGE_NAME := "com.empirecraft.tycoon"
const APK_PREFIX := "https://github.com/guilherme814/empirecraft-tycoon/releases/download/latest-build/"
const MAX_NOTES_LENGTH := 1200

static func parse_version(v: String) -> Array:
	var clean := v.strip_edges().trim_prefix("v")
	if clean.is_empty():
		return []
	var parts := clean.split(".")
	if parts.size() < 2 or parts.size() > 4:
		return []
	var out: Array = []
	for part in parts:
		if part.is_empty() or not part.is_valid_int() or int(part) < 0:
			return []
		out.append(int(part))
	while out.size() < 4:
		out.append(0)
	return out

static func compare_versions(a_text: String, b_text: String) -> int:
	var a := parse_version(a_text)
	var b := parse_version(b_text)
	if a.is_empty() or b.is_empty():
		return 0
	for i in 4:
		if int(a[i]) > int(b[i]):
			return 1
		if int(a[i]) < int(b[i]):
			return -1
	return 0

static func is_newer(remote: String, local: String) -> bool:
	return compare_versions(remote, local) > 0

static func is_newer_build(remote_code: int, local_code: int) -> bool:
	return remote_code > 0 and remote_code > local_code

static func is_hex_digest(value: String, expected_length: int = 64) -> bool:
	if value.length() != expected_length:
		return false
	for ch in value.to_lower():
		if not "0123456789abcdef".contains(ch):
			return false
	return true

static func parse_manifest(text: String) -> Dictionary:
	if text.length() > 16384:
		return {}
	var d: Variant = JSON.parse_string(text)
	if not (d is Dictionary):
		return {}
	var ver := str(d.get("version", ""))
	var code := int(d.get("code", 0))
	var url := str(d.get("apk_url", ""))
	var sha := str(d.get("sha256", "")).to_lower()
	var package_name := str(d.get("package_name", ""))
	var notes := str(d.get("notes", ""))
	var channel := str(d.get("channel", "stable"))
	var signer := str(d.get("signer_sha256", "")).to_lower()
	if parse_version(ver).is_empty() or code <= 0 or code > 2100000000:
		return {}
	if package_name != PACKAGE_NAME or not url.begins_with(APK_PREFIX) or not url.ends_with(".apk"):
		return {}
	if url.contains("..") or url.contains("?") or url.contains("#"):
		return {}
	if not is_hex_digest(sha) or not is_hex_digest(signer):
		return {}
	if notes.length() > MAX_NOTES_LENGTH or not ["stable", "beta"].has(channel):
		return {}
	var min_save := int(d.get("min_save", 1))
	if min_save < 1:
		return {}
	return {"version": ver, "code": code, "package_name": package_name, "apk_url": url,
		"sha256": sha, "signer_sha256": signer, "min_save": min_save,
		"channel": channel, "notes": notes, "published_at": str(d.get("published_at", "")),
		"apk_size": int(d.get("apk_size", 0))}

static func sha256_hex(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

static func verify(bytes: PackedByteArray, expected_hex: String) -> bool:
	return sha256_hex(bytes) == expected_hex.to_lower()
