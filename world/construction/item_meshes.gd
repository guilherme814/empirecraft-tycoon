class_name ItemMeshes
extends RefCounted
## Malha de um item do catálogo de construção: junta as peças (`parts`) numa só malha, com a origem no centro
## da pegada. A cor do item substitui `{c}` nas peças. Cacheada por item e cor.

static var _cache: Dictionary = {}

static func clear() -> void:
	_cache.clear()

static func mesh_for(item: Dictionary, color: String) -> ArrayMesh:
	var key := "%s|%s" % [String(item.get("id", "")), color]
	if _cache.has(key):
		return _cache[key]
	var mb := MeshBuilder.new()
	for part in item.get("parts", []):
		var spec := String(part.spec).replace("{c}", color)
		var xf := Transform3D(Basis(Vector3.UP, float(part.get("yaw", 0.0))), Vector3(float(part.get("x", 0.0)), 0.0, float(part.get("z", 0.0))))
		mb.append_mesh(Props.get_mesh(spec), xf)
	var mesh := mb.build()
	_cache[key] = mesh
	return mesh

## Giro em torno de Y, em radianos: rot·90° + ajuste fino (tilt, graus).
static func yaw_of(rot: int, tilt: int = 0) -> float:
	return deg_to_rad(float(posmod(rot, 4)) * 90.0 + float(tilt))
