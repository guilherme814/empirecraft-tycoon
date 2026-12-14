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
