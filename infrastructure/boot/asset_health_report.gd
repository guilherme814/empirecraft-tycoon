class_name AssetHealthReport
extends RefCounted
## Relatório de saúde dos recursos no arranque: cada falha registra recurso, gravidade, mensagem e ação recomendada.
## Falha em recurso opcional vira AVISO com fallback; só falha em recurso essencial é CRÍTICA.

enum Severity { INFO, WARNING, CRITICAL }

var entries: Array[Dictionary] = []

func add(resource: String, severity: int, message: String, action: String = "") -> void:
	entries.append({"resource": resource, "severity": severity, "message": message, "action": action})

func count(severity: int) -> int:
	var n := 0
	for e in entries:
		if int(e.severity) == severity:
			n += 1
	return n

func has_critical() -> bool:
	return count(Severity.CRITICAL) > 0

func criticals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in entries:
		if int(e.severity) == Severity.CRITICAL:
			out.append(e)
	return out

func summary() -> String:
	return "%d crítica(s), %d aviso(s), %d informação(ões)" % [count(Severity.CRITICAL), count(Severity.WARNING), count(Severity.INFO)]

## Linhas legíveis para log.
func lines() -> Array[String]:
	var out: Array[String] = []
	var names := ["INFO", "AVISO", "CRÍTICO"]
	for e in entries:
		var s := "[%s] %s — %s" % [names[int(e.severity)], e.resource, e.message]
		if String(e.action) != "":
			s += " (ação: %s)" % e.action
		out.append(s)
	return out
