class_name BuildLayer
extends Node3D
## Mostra na cena os itens construídos pelo jogador (`CompanyState.build_items`). Um MultiMesh por andar, item e cor.
## O andar de cima fica sob `Building.upper`, então some junto com o corte do prédio.

var _catalog: BuildCatalog
var _ground: Node3D
var _upper: Node3D
var _sig: String = "?"
var count: int = 0

func setup(building: Node3D, catalog: BuildCatalog) -> void:
	_catalog = catalog
	name = "Construcao"
	building.add_child(self)
	_ground = Node3D.new()
	_ground.name = "Terreo"
	add_child(_ground)
	_upper = Node3D.new()
	_upper.name = "PrimeiroAndar"
	var up = building.get("upper")
	if up is Node3D:
		(up as Node3D).add_child(_upper)
	else:
		add_child(_upper)

## Recria só quando algo mudou. `exclude_uid`: item que está sendo editado (o fantasma o representa).
func sync(items: Array, exclude_uid: int = 0) -> void:
	var sig := str(exclude_uid) + "|" + JSON.stringify(items)
	if sig == _sig:
		return
	_sig = sig
	for n in [_ground, _upper]:
		for c in n.get_children():
			c.queue_free()
	var groups: Dictionary = {}
	count = 0
	for p in items:
		if int(p.uid) == exclude_uid:
			continue
		var it := _catalog.item(String(p.id))
		if it.is_empty():
			continue
		var key := "%s|%s|%s" % [String(p.floor), String(p.id), String(p.get("color", ""))]
		if not groups.has(key):
			groups[key] = {"floor": String(p.floor), "item": it, "color": String(p.get("color", "")), "xfs": []}
		var c := BuildRules.center_m(it, int(p.cx), int(p.cz), int(p.rot), _catalog.cell_m)
		var y: float = float(OfficePlan.FLOOR_Y.get(String(p.floor), 0.02))
		(groups[key].xfs as Array).append(Transform3D(Basis(Vector3.UP, ItemMeshes.yaw_of(int(p.rot), int(p.get("tilt", 0)))), Vector3(c.x, y, c.y)))
		count += 1
	for key in groups:
		var g: Dictionary = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ItemMeshes.mesh_for(g.item, g.color)
		var xfs: Array = g.xfs
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = String(key).replace("|", "_")
		mi.multimesh = mm
		(_ground if g.floor == "ground" else _upper).add_child(mi)

func clear_cache() -> void:
	_sig = "?"
