extends Node
## Ponte entre a simulação (Company) e a interface. Guarda a empresa atual.

signal company_changed
signal ticked(day: int)
signal changed                       # o jogador fez uma ação (contratar, pesquisar...)
signal notice(text: String, kind: String)
signal ui_request(kind: String, pid: int)   # "launch" | "reviews": a tela principal abre o painel

var company: Company = null
var _last_autosave_day: int = 0

## spec (opcional): {origin, difficulty, founder, focus} da tela de fundação. O sandbox usa slot próprio.
func new_game(company_name: String, sandbox: bool = false, spec: Dictionary = {}) -> void:
	company = Company.new()
	company.company_name = company_name if company_name.strip_edges() != "" else "Minha Empresa"
	Founding.apply(company, spec)
	if sandbox:
		company.set_sandbox(true)
	Tutorial.start(company)
	company.add_log("Bem-vindo à %s! Contrate uma equipe e desenvolva seu primeiro produto." % company.company_name, "info")
	_attach()

func load_game(sandbox: bool = false) -> bool:
	var c: Company = Saves.load_company(sandbox)
	if c == null:
		return false
	company = c
	_attach()
	return true

func _attach() -> void:
	_last_autosave_day = company.day
	if not company.log_added.is_connected(_on_log):
		company.log_added.connect(_on_log)
	if not company.review_ready.is_connected(_on_review):
		company.review_ready.connect(_on_review)
	if not changed.is_connected(_on_changed):
		changed.connect(_on_changed)
	company_changed.emit()

## Após qualquer ação do jogador, o sandbox repõe caixa e pesquisa.
func _on_changed() -> void:
	if company != null:
		company.sandbox_refill()

func _on_review(pid: int) -> void:
	ui_request.emit("reviews", pid)

func _on_log(text: String, kind: String, sfx: String) -> void:
	if sfx != "":
		Sfx.play(sfx)
	notice.emit(text, kind)

func advance_day() -> void:
	if company == null or company.game_over:
		return
	company.advance_day()
	var every: int = Saves.autosave_days
	if every > 0 and company.day - _last_autosave_day >= every:
		save()
	ticked.emit(company.day)

## Retorna sucesso real. O marco do autosave só avança depois de persistência confirmada,
## permitindo que a próxima atualização tente novamente se o armazenamento falhar.
func save() -> bool:
	if company == null:
		return false
	if not Saves.save_company(company):
		return false
	_last_autosave_day = company.day
	return true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()
