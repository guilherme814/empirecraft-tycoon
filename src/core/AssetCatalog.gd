class_name AssetCatalog
extends RefCounted
## Catálogo dos modelos/texturas/áudios EXTERNOS aprovados pelo Empire Asset Forge
## (tools/empire_asset_forge). O jogo nunca lista pastas nem usa caminhos soltos: pede por id.
## Se o id não existe (ou o arquivo ainda não foi importado), devolve null e quem chamou
## cai no modelo procedural de sempre (DeviceModel/OfficeScene), então nada quebra.
## Regras de preço, mercado e economia NÃO moram aqui: este catálogo só diz onde está o arquivo.

const PATH := "res://assets/manifests/game_catalog.json"

static var _entries: Dictionary = {}
static var _credits: Array = []
static var _loaded: bool = false
static var _baked: Dictionary = {}

## Interpreta o texto do manifesto. Devolve {} se estiver malformado (o jogo segue sem assets externos).
static func parse(text: String) -> Dictionary:
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("assets")) != TYPE_DICTIONARY:
		return {}
	var out: Dictionary = {}
	for id in data["assets"]:
		var e: Variant = data["assets"][id]
		if typeof(e) == TYPE_DICTIONARY and str(e.get("path", "")).begins_with("res://assets/"):
			out[str(id)] = e
	return {"assets": out, "credits": data.get("credits", []) if typeof(data.get("credits")) == TYPE_ARRAY else []}

static func load_manifest(force: bool = false) -> void:
	if _loaded and not force:
		return
	_loaded = true
	_entries = {}
	_credits = []
	if not FileAccess.file_exists(PATH):
		return
	var parsed := parse(FileAccess.get_file_as_string(PATH))
	_entries = parsed.get("assets", {})
	_credits = parsed.get("credits", [])

## Usado pelos testes para simular um manifesto sem mexer em arquivos.
static func set_manifest_for_test(text: String) -> void:
	_loaded = true
	var parsed := parse(text)
	_entries = parsed.get("assets", {})
	_credits = parsed.get("credits", [])

static func has_asset(id: String) -> bool:
	load_manifest()
	return _entries.has(id)

static func path_of(id: String) -> String:
	load_manifest()
	return str(_entries.get(id, {}).get("path", ""))

static func ids(category: String = "") -> Array[String]:
	load_manifest()
	var out: Array[String] = []
	for id in _entries:
		if category == "" or str(_entries[id].get("category", "")) == category:
			out.append(str(id))
	out.sort()
	return out

static func credits() -> Array:
	load_manifest()
	return _credits

## Instancia um modelo aprovado como Node3D. null se o id não existe ou o arquivo não foi importado.
static func instantiate(id: String) -> Node3D:
	var path := path_of(id)
	if path == "":
		return null
	if not ResourceLoader.exists(path):
		push_warning("AssetCatalog: '%s' está no catálogo mas não foi importado (%s)" % [id, path])
		return null
	var res: Resource = load(path)
	if not (res is PackedScene):
		return null
	var node: Node = (res as PackedScene).instantiate()
	if node is Node3D:
		return node as Node3D
	var wrap := Node3D.new()   # raiz que não é Node3D: embrulha para poder posicionar
	wrap.add_child(node)
	return wrap

## Geometria do modelo "assada" (vértices já no espaço da raiz, uma entrada por material) para juntar
## na malha única do cenário com MeshBuilder.add_baked(). Materiais chamados "Tela" ficam de fora porque
## o jogo desenha as telas por conta própria. Lista vazia se o asset não existe/não foi importado.
static func baked(id: String) -> Array:
	if _baked.has(id):
		return _baked[id]
	var out: Array = []
	var root := instantiate(id)
	if root != null:
		_collect(root, Transform3D.IDENTITY, out)
		root.free()
	_baked[id] = out
	return out

static func _collect(n: Node, xf: Transform3D, out: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mesh: Mesh = (n as MeshInstance3D).mesh
		var nb := t.basis.inverse().transposed()
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s)
			var mname := mat.resource_name if mat != null else ""
			if mname == "Tela":
				continue
			var arrays := mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				for i in verts.size():
					idx.append(i)
			var tv := PackedVector3Array()
			var tn := PackedVector3Array()
			for i in verts.size():
				tv.append(t * verts[i])
				tn.append((nb * norms[i]).normalized())
			var col := Color.WHITE
			if mat is BaseMaterial3D:
				col = (mat as BaseMaterial3D).albedo_color
			out.append({"name": mname, "color": col, "verts": tv, "normals": tn, "indices": idx})
	for ch in n.get_children():
		_collect(ch, t, out)
