extends RefCounted
## Guarda da fundação: versão do motor, configuração e estrutura de pastas.
## Falha se código do jogo antigo reaparecer ou se uma camada obrigatória sumir.

const REQUIRED_DIRS := [
	"project", "scenes", "domain", "application", "simulation", "presentation", "world",
	"infrastructure", "data", "assets", "assets/models", "assets/licenses", "tests/unit", "tools", "docs",
]
## Pastas do jogo original que não podem voltar nesta branch.
const FORBIDDEN_PATHS := ["src", "scripts", "tools/empire_asset_forge", "assets/icons", "assets/building", "data/categories.json", "export_presets.cfg"]

static func run(t) -> void:
	var v := Engine.get_version_info()
	t.eq(int(v.major), 4, "Godot major = 4")
	t.ok(int(v.minor) >= 8, "Godot >= 4.8 (atual %s)" % str(v.string))
	t.eq(str(ProjectSettings.get_setting("application/config/name")), "EmpireCraft Tycoon", "nome do projeto")
	t.eq(str(ProjectSettings.get_setting("rendering/renderer/rendering_method")), "gl_compatibility", "renderizador compatível com Android")
	t.eq(FileAccess.get_file_as_string("res://project/GODOT_VERSION").strip_edges(), "4.8-stable", "versão do motor fixada")
	for d in REQUIRED_DIRS:
		t.ok(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://" + d)), "pasta obrigatória: " + d)
	for p in FORBIDDEN_PATHS:
		var abs := ProjectSettings.globalize_path("res://" + p)
		t.ok(not DirAccess.dir_exists_absolute(abs) and not FileAccess.file_exists(abs), "não deve existir (jogo antigo): " + p)
