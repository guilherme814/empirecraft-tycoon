class_name CompanyState
extends RefCounted
## Estado persistente da campanha (domínio puro: sem Node, cena, arquivo ou autoload).
## A HUD lê daqui; simulação e comandos atualizam os dados e mantêm o livro-caixa.

signal changed()
signal notification_added(n: Dictionary)
signal employee_added(e: Dictionary)
signal employee_removed(id: String)

const MONTHS_PT := ["Jan", "Fev", "Mar", "Abr", "Mai", "Jun", "Jul", "Ago", "Set", "Out", "Nov", "Dez"]
const SPEEDS := [1, 2, 3]

var company_name: String = "Minha Empresa"
var start_year: int = 2027
var start_month: int = 1
var start_day: int = 1
var day_index: int = 0            # dias desde a fundação (0 = primeiro dia)
var paused: bool = false
var speed: int = 1
var money: int = 0                # dólares inteiros
var economy: Dictionary = {}      # livro-caixa, reservas, fechamento mensal e dados da bolsa
var market_products: Array[Dictionary] = []
var rival_companies: Array[Dictionary] = []
var market_report: Dictionary = {}
var researched_technologies: Array[String] = []
var daily_delta: int = 0          # variação média por dia (0 até existir economia)
var hq_level: int = 1
var employees: Array[Dictionary] = []   # {id, name, role, role_id, skill 0..1, salary, seat, look, hired_day}; só {id,name,role} no cenário de demonstração
var drafts: Array = []            # rascunhos de smartphone (SmartphoneDraft.to_dict), ver DraftBook
var hr_seed: int = 0              # semente dos candidatos da campanha
var stock_price: float = -1.0     # < 0 = empresa ainda não listada na bolsa
var stock_change_pct: float = 0.0
var research_active: Dictionary = {}    # {} = nenhuma; senão {name, progress 0..1}
var research_count: int = 0
var research_queue: Array[Dictionary] = []
# --- campanha fundada pelo assistente (vazios no cenário de demonstração)
var founded: bool = false         # true = empresa criada pelo assistente (começa só com o jogador)
var slot: String = ""             # slot do save desta campanha ("" = ainda não gravada)
var owner_name: String = ""
var slogan: String = ""
var logo_id: String = ""
var color_id: String = ""
var country_id: String = ""
var region_id: String = ""
var difficulty_id: String = ""
var era_id: String = ""          # época escolhida na fundação (define start_year)
var founding: Dictionary = {}     # escolhas do assistente, guardadas no save (a economia lê daqui no futuro)
var notifications: Array[Dictionary] = []   # {id, title, text, day, read}
var _next_note: int = 1

static func is_leap(y: int) -> bool:
	return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0

static func days_in_month(y: int, m: int) -> int:
	if m == 2:
		return 29 if is_leap(y) else 28
	return 30 if m in [4, 6, 9, 11] else 31

## Data civil (ano, mês 1..12, dia) para um deslocamento em dias desde a data inicial.
func civil_date(offset: int) -> Vector3i:
	var y := start_year
	var m := start_month
	var d := start_day + offset
	while d > days_in_month(y, m):
		d -= days_in_month(y, m)
		m += 1
		if m > 12:
			m = 1
			y += 1
	return Vector3i(y, m, d)

func date_today() -> Vector3i:
	return civil_date(day_index)

func day_label() -> String:
	return "Dia %d" % (day_index + 1)

func month_label() -> String:
	var dt := date_today()
	return "%s, %d" % [MONTHS_PT[dt.y - 1], dt.x]

func advance_day() -> void:
	day_index += 1
	if daily_delta != 0:
		EconomyLedger.post(self, "other_income" if daily_delta > 0 else "overhead", absi(daily_delta), "Ajuste diário legado", false)
		money += daily_delta
	if founded and date_today().z == 1:
		var pay := HrRules.monthly_payroll(self)
		if pay > 0:
			EconomyLedger.post(self, "payroll", pay, "Folha de pagamento")
			notify("Folha de pagamento", "Salários do mês pagos: %s." % MoneyText.usd(pay))
	changed.emit()

func set_paused(p: bool) -> void:
	if paused != p:
		paused = p
		changed.emit()

func toggle_pause() -> void:
	set_paused(not paused)

func set_speed(s: int) -> void:
	if not (s in SPEEDS):
		return
	paused = false
	speed = s
	changed.emit()

func hire_existing(id: String, emp_name: String, role: String) -> void:
	for e in employees:
		if e.id == id:
			return
	employees.append({"id": id, "name": emp_name, "role": role})
	changed.emit()

func has_employee(id: String) -> bool:
	return not employee(id).is_empty()

func employee(id: String) -> Dictionary:
	for e in employees:
		if String(e.id) == id:
			return e
	return {}

func add_employee(e: Dictionary) -> void:
	employees.append(e)
	employee_added.emit(e)
	changed.emit()

func remove_employee(id: String) -> void:
	for i in employees.size():
		if String(employees[i].id) == id:
			employees.remove_at(i)
			employee_removed.emit(id)
			changed.emit()
			return

func notify(title: String, text: String) -> void:
	var n := {"id": _next_note, "title": title, "text": text, "day": day_index + 1, "read": false}
	_next_note += 1
	notifications.push_front(n)
	notification_added.emit(n)
	changed.emit()

func unread_count() -> int:
	var c := 0
	for n in notifications:
		if not n.read:
			c += 1
	return c

func mark_all_read() -> void:
	for n in notifications:
		n.read = true
	changed.emit()

func employee_count() -> int:
	return employees.size()
