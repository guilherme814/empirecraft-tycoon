class_name ScenarioLoader
extends RefCounted
## Lê o cenário inicial (data/scenario/start.json) e cria a sessão. Infraestrutura: único ponto que toca em arquivo.

const PATH := "res://data/scenario/start.json"

static func load_session(path: String = PATH) -> GameSession:
	var s := GameSession.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_warning("Cenário inicial não encontrado: " + path)
		return s
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Cenário inicial inválido: " + path)
		return s
	apply(s.state, data)
	return s

static func apply(st: CompanyState, d: Dictionary) -> void:
	st.company_name = String(d.get("company_name", st.company_name))
	var sd: Dictionary = d.get("start_date", {})
	st.start_year = int(sd.get("y", st.start_year))
	st.start_month = clampi(int(sd.get("m", st.start_month)), 1, 12)
	st.start_day = clampi(int(sd.get("d", st.start_day)), 1, CompanyState.days_in_month(st.start_year, st.start_month))
	st.money = int(d.get("money", 0))
	st.hq_level = maxi(1, int(d.get("hq_level", 1)))
	for n in d.get("welcome_notifications", []):
		st.notify(String(n.get("title", "")), String(n.get("text", "")))
