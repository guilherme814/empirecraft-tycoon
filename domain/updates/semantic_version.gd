class_name SemanticVersion
extends RefCounted
## Parser e comparador SemVer 2.0.0. Build metadata não participa da precedência.

static func parse(input: String) -> Dictionary:
	var value := input.strip_edges()
	if value.begins_with("v"):
		value = value.substr(1)
	var plus := value.find("+")
	if plus >= 0:
		var build := value.substr(plus + 1)
		if build == "" or not _valid_identifiers(build, false):
			return {"ok": false}
		value = value.substr(0, plus)
	var prerelease: Array[String] = []
	var dash := value.find("-")
	if dash >= 0:
		var pre := value.substr(dash + 1)
		if pre == "" or not _valid_identifiers(pre, true):
			return {"ok": false}
		for part in pre.split("."):
			prerelease.append(String(part))
		value = value.substr(0, dash)
	var core := value.split(".")
	if core.size() != 3:
		return {"ok": false}
	for part in core:
		if not _valid_number(String(part)):
			return {"ok": false}
	return {"ok": true, "major": int(core[0]), "minor": int(core[1]), "patch": int(core[2]),
		"prerelease": prerelease, "normalized": input.strip_edges()}

static func is_valid(input: String) -> bool:
	return bool(parse(input).get("ok", false))

static func compare(a: String, b: String) -> int:
	var pa := parse(a)
	var pb := parse(b)
	if not bool(pa.get("ok", false)) or not bool(pb.get("ok", false)):
		return 0
	for key in ["major", "minor", "patch"]:
		var av := int(pa[key])
		var bv := int(pb[key])
		if av < bv:
			return -1
		if av > bv:
			return 1
	var ap: Array = pa.prerelease
	var bp: Array = pb.prerelease
	if ap.is_empty() and bp.is_empty():
		return 0
	if ap.is_empty():
		return 1
	if bp.is_empty():
		return -1
	var count := mini(ap.size(), bp.size())
	for i in count:
		var x := String(ap[i])
		var y := String(bp[i])
		if x == y:
			continue
		var xn := _valid_number(x)
		var yn := _valid_number(y)
		if xn and yn:
			return -1 if int(x) < int(y) else 1
		if xn != yn:
			return -1 if xn else 1
		return -1 if x < y else 1
	if ap.size() == bp.size():
		return 0
	return -1 if ap.size() < bp.size() else 1

static func _valid_number(value: String) -> bool:
	if value == "" or not value.is_valid_int():
		return false
	if value.length() > 1 and value.begins_with("0"):
		return false
	return true

static func _valid_identifiers(value: String, prerelease: bool) -> bool:
	for part in value.split("."):
		if String(part) == "":
			return false
		for i in String(part).length():
			var code := String(part).unicode_at(i)
			var ok := (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code == 45
			if not ok:
				return false
		if prerelease and _digits_only(String(part)) and String(part).length() > 1 and String(part).begins_with("0"):
			return false
	return true

static func _digits_only(value: String) -> bool:
	if value == "":
		return false
	for i in value.length():
		var code := value.unicode_at(i)
		if code < 48 or code > 57:
			return false
	return true
