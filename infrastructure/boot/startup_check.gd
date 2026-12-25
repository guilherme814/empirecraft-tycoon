class_name StartupCheck
extends RefCounted
## Verificações do arranque. Cada função é pura em relação ao relatório recebido e aceita listas injetadas (testes).
## Nunca grava nem altera arquivos: apenas lê.

## Sem eles o jogo não pode abrir.
const REQUIRED: Array[Dictionary] = [
	{"path": "res://scenes/menu/main_menu.tscn", "what": "cena do menu principal"},
	{"path": "res://scenes/demo/visual_demo.tscn", "what": "cena 3D da sede"},
	{"path": "res://data/scenario/start.json", "what": "dados do cenário inicial"},
	{"path": "res://assets/branding/icon.png", "what": "ícone do jogo"},
]
## Ausência gera aviso e o fallback descrito.
const OPTIONAL: Array[Dictionary] = [
	{"path": "res://assets/ui/sede_miniatura.png", "what": "miniatura da sede", "fallback": "painel da sede sem imagem"},
	{"path": "res://assets/licenses/registry.json", "what": "registro de licenças", "fallback": "créditos sem a lista de assets"},
]
const DATA_JSON: Array[String] = ["res://data/scenario/start.json", "res://assets/licenses/registry.json"]

static func _exists(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)

static func check_resources(report: AssetHealthReport, required: Array = REQUIRED, optional: Array = OPTIONAL) -> void:
	for r in required:
		if not _exists(String(r.path)):
			report.add(String(r.path), AssetHealthReport.Severity.CRITICAL, "Falta a %s." % r.what, "reinstalar o jogo")
	for o in optional:
		if not _exists(String(o.path)):
			report.add(String(o.path), AssetHealthReport.Severity.WARNING, "Falta a %s." % o.what, "usando fallback: %s" % o.fallback)

## Arquivos de dados precisam ser JSON válido (se existirem; a ausência já foi tratada em check_resources).
static func check_data(report: AssetHealthReport, paths: Array = DATA_JSON) -> void:
	for p in paths:
		if not FileAccess.file_exists(String(p)):
			continue
		var j := JSON.new()
		var err := j.parse(FileAccess.get_file_as_string(String(p)))
		if err != OK:
			var critical := String(p).ends_with("start.json")
			report.add(String(p), AssetHealthReport.Severity.CRITICAL if critical else AssetHealthReport.Severity.WARNING,
				"JSON inválido (linha %d): %s" % [j.get_error_line(), j.get_error_message()], "reinstalar o jogo")

## Saves corrompidos viram aviso: nunca bloqueiam o arranque e nunca são alterados.
static func check_saves(report: AssetHealthReport, mgr: SaveManager) -> void:
	for e in mgr.list():
		if not bool(e.valid):
			report.add(String(e.slot), AssetHealthReport.Severity.WARNING, "Save não pôde ser lido: %s" % e.error, "mantido intacto no disco")
