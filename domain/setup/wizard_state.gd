class_name WizardState
extends RefCounted
## Estado temporário do assistente "Criar Nova Empresa" (4 etapas). Domínio puro: nada de nós nem arquivos.
## Guarda todas as escolhas; voltar nunca apaga nada. A validade de cada etapa é calculada aqui, não na interface.

signal changed()

const STEP_LOCATION := 0
const STEP_IDENTITY := 1
const STEP_CAPITAL := 2
const STEP_REVIEW := 3
const STEP_NAMES := ["Localização", "Identidade", "Capital e Regras", "Revisão"]
const NAME_MIN := 2
const NAME_MAX := 32
const OWNER_MAX := 24
const SLOGAN_MAX := 60

var step: int = 0
var furthest: int = 0              # etapa mais avançada já liberada (para tocar no indicador e voltar/avançar)
var country_id: String = ""
var region_id: String = ""
var owner_name: String = ""
var company_name: String = ""
var slogan: String = ""
var logo_id: String = ""
var color_id: String = ""
var capital_id: String = ""
var difficulty_id: String = ""
var era_id: String = ""

func select_country(id: String, cat: CountryCatalog) -> void:
	if id == country_id:
		return
	country_id = id
	# a região só sobrevive se pertencer ao novo país
	if not cat.has_region(country_id, region_id):
		region_id = ""
	changed.emit()

func select_region(id: String, cat: CountryCatalog) -> void:
	if country_id == "" or not cat.has_region(country_id, id):
		return
	region_id = id
	changed.emit()

func set_company_name(n: String) -> void:
	company_name = n
	changed.emit()

func set_owner_name(n: String) -> void:
	owner_name = n.strip_edges().left(OWNER_MAX)
	changed.emit()

func set_slogan(n: String) -> void:
	slogan = n.strip_edges().left(SLOGAN_MAX)
	changed.emit()

func set_logo(id: String) -> void:
	if BrandCatalog.has_logo(id) and id != logo_id:
		logo_id = id
		changed.emit()

func set_color(id: String) -> void:
	if BrandCatalog.has_color(id) and id != color_id:
		color_id = id
		changed.emit()

func set_capital(id: String) -> void:
	if not StartOptions.capital(id).is_empty() and id != capital_id:
		capital_id = id
		changed.emit()

func set_era(id: String) -> void:
	if not StartOptions.era(id).is_empty() and id != era_id:
		era_id = id
		changed.emit()

func set_difficulty(id: String) -> void:
	if not StartOptions.difficulty(id).is_empty() and id != difficulty_id:
		difficulty_id = id
		changed.emit()

## Texto do que falta na etapa (vazio quando está completa). Usado pela dica do rodapé.
func missing_text(i: int, cat: CountryCatalog) -> String:
	match i:
		STEP_LOCATION:
			return "" if step_valid(i, cat) else "Escolha um país e uma região para continuar."
		STEP_IDENTITY:
			var n := company_name.strip_edges().length()
			if n < NAME_MIN:
				return "Digite o nome da empresa (de %d a %d letras)." % [NAME_MIN, NAME_MAX]
			if n > NAME_MAX:
				return "O nome da empresa pode ter no máximo %d letras." % NAME_MAX
			if logo_id == "" or color_id == "":
				return "Escolha o logotipo e a cor da marca."
			return ""
		STEP_CAPITAL:
			return "" if step_valid(i, cat) else "Escolha a época, o capital inicial e a dificuldade."
		STEP_REVIEW:
			return "" if step_valid(i, cat) else "Volte e complete as etapas anteriores."
	return ""

## Preenche escolhas padrão ao entrar numa etapa (o jogador pode trocar). Nunca sobrescreve o que já foi escolhido.
func _defaults_for(i: int) -> void:
	if i == STEP_IDENTITY:
		if logo_id == "":
			logo_id = BrandCatalog.default_logo()
		if color_id == "":
			color_id = BrandCatalog.default_color()
	elif i == STEP_CAPITAL:
		if era_id == "":
			era_id = StartOptions.DEFAULT_ERA
		if capital_id == "":
			capital_id = StartOptions.DEFAULT_CAPITAL
		if difficulty_id == "":
			difficulty_id = StartOptions.DEFAULT_DIFFICULTY

func step_valid(i: int, cat: CountryCatalog) -> bool:
	match i:
		STEP_LOCATION:
			return country_id != "" and region_id != "" and cat.has_region(country_id, region_id)
		STEP_IDENTITY:
			var n := company_name.strip_edges()
			return n.length() >= NAME_MIN and n.length() <= NAME_MAX and logo_id != "" and color_id != ""
		STEP_CAPITAL:
			return era_id != "" and capital_id != "" and difficulty_id != ""
		STEP_REVIEW:
			return step_valid(STEP_LOCATION, cat) and step_valid(STEP_IDENTITY, cat) and step_valid(STEP_CAPITAL, cat)
	return false

func can_next(cat: CountryCatalog) -> bool:
	return step < STEP_REVIEW and step_valid(step, cat)

## Avança uma etapa se a atual for válida.
func next(cat: CountryCatalog) -> bool:
	if not can_next(cat):
		return false
	step += 1
	furthest = maxi(furthest, step)
	_defaults_for(step)
	changed.emit()
	return true

## Volta uma etapa sem perder escolhas. Na primeira etapa devolve false (a tela decide sair do assistente).
func back() -> bool:
	if step == 0:
		return false
	step -= 1
	changed.emit()
	return true

## Toque no indicador de etapas: só vai a etapas já liberadas e cujas anteriores estão válidas.
func go_to(i: int, cat: CountryCatalog) -> bool:
	if i < 0 or i > STEP_REVIEW or i == step or i > furthest:
		return false
	for k in i:
		if not step_valid(k, cat):
			return false
	step = i
	changed.emit()
	return true

func to_dict() -> Dictionary:
	return {"step": step, "furthest": furthest, "country_id": country_id, "region_id": region_id, "owner_name": owner_name,
		"company_name": company_name, "slogan": slogan, "logo_id": logo_id, "color_id": color_id,
		"capital_id": capital_id, "difficulty_id": difficulty_id, "era_id": era_id}

static func from_dict(d: Dictionary) -> WizardState:
	var w := WizardState.new()
	w.step = clampi(int(d.get("step", 0)), 0, STEP_REVIEW)
	w.furthest = clampi(int(d.get("furthest", w.step)), w.step, STEP_REVIEW)
	for k in ["country_id", "region_id", "owner_name", "company_name", "slogan", "logo_id", "color_id", "capital_id", "difficulty_id", "era_id"]:
		w.set(k, String(d.get(k, "")))
	return w
