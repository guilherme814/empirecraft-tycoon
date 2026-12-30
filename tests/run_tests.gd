extends SceneTree
## Executa os testes unitários: todo arquivo res://tests/unit/test_*.gd com `static func run(t)`.
##   godot --headless --script res://tests/run_tests.gd
## Sem autoloads e sem cenas: o domínio e a simulação precisam rodar assim.

class T extends RefCounted:
	var failed := 0
	var checks := 0
	var suite := ""
	func ok(cond: bool, msg: String) -> void:
		checks += 1
		if not cond:
			failed += 1
			print("FALHOU [%s]: %s" % [suite, msg])
	func eq(a: Variant, b: Variant, msg: String) -> void:
		ok(a == b, "%s (obtido %s, esperado %s)" % [msg, str(a), str(b)])
	func near(a: float, b: float, msg: String, tol: float = 1e-6) -> void:
		ok(absf(a - b) <= tol * maxf(1.0, maxf(absf(a), absf(b))), "%s (obtido %s, esperado %s)" % [msg, str(a), str(b)])

func _init() -> void:
	var t := T.new()
	var files: Array[String] = []
	var dir := DirAccess.open("res://tests/unit")
	if dir != null:
		for f in dir.get_files():
			if f.begins_with("test_") and f.ends_with(".gd"):
				files.append(f)
	files.sort()
	for f in files:
		print("INICIANDO SUÍTE: " + f)
		t.suite = f.get_basename()
		var s: GDScript = load("res://tests/unit/" + f)
		if s == null or not s.can_instantiate():
			t.ok(false, "não carregou ou contém erro de parse: " + f)
			print("SUÍTE IGNORADA: " + f)
			continue
		if not s.has_method("run"):
			t.ok(false, "não possui static func run(t): " + f)
			print("SUÍTE INVÁLIDA: " + f)
			continue
		s.run(t)
		print("CONCLUÍDA SUÍTE: " + f)
	print("%d suítes, %d verificações, %d falhas" % [files.size(), t.checks, t.failed])
	if files.is_empty():
		print("FALHOU: nenhuma suíte encontrada")
		quit(1)
		return
	if t.failed == 0:
		print("ALL TESTS PASSED")
	quit(0 if t.failed == 0 else 1)
