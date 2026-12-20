class_name Updater
extends RefCounted
## Verificação segura de atualizações Android.

const MANIFEST_URL := "https://github.com/guilherme814/empirecraft-tycoon/releases/download/latest-build/version.json"
const RELEASE_URL := "https://github.com/guilherme814/empirecraft-tycoon/releases/tag/latest-build"
const PACKAGE_NAME := "com.empirecraft.tycoon"
const APK_PREFIX := "https://github.com/guilherme814/empirecraft-tycoon/releases/download/latest-build/"

static func parse_version(v: String) -> Array:
	var out: Array = []
	for part in v.strip_edges().trim_prefix("v").split("."):
		if not part.is_valid_int():
			return []
		out.append(int(part))
	while out.size() < 3:
		out.append(0)
	return out

static func is_newer(remote: String, local: String) -> bool:
	var a := parse_version(remote)
	var b := parse_version(local)
	if a.is_empty() or b.is_empty():
		return false
	for i in 3:
		if int(a[i]) != int(b[i]):
			return int(a[i]) > int(b[i])
	return false

static func is_newer_build(remote_code: int, local_code: int) -> bool:
	return remote_code > 0 and remote_code > local_code

static func parse_manifest(text: String) -> Dictionary:
	var d: Variant = JSON.parse_string(text)
	if not (d is Dictionary):
		return {}
	var ver := str(d.get("version", ""))
	var code := int(d.get("code", 0))
	var url := str(d.get("apk_url", ""))
	var sha := str(d.get("sha256", "")).to_lower()
	var package_name := str(d.get("package_name", ""))
	if parse_version(ver).is_empty() or code <= 0:
		return {}
	if package_name != PACKAGE_NAME or not url.begins_with(APK_PREFIX) or not url.ends_with(".apk"):
		return {}
	if sha.length() != 64 or not sha.is_valid_hex_number(false):
		return {}
	return {"version": ver, "code": code, "package_name": package_name, "apk_url": url, "sha256": sha,
		"min_save": int(d.get("min_save", 1)), "notes": str(d.get("notes", ""))}

static func sha256_hex(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

static func verify(bytes: PackedByteArray, expected_hex: String) -> bool:
	return sha256_hex(bytes) == expected_hex.to_lower()
