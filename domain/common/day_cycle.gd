class_name DayCycle
extends RefCounted
## Relógio visual do dia (horas 0–24) para o ciclo dia/noite da sede. Dados puros, sem nós.
## Anda com o tempo de jogo: pausa quando o jogo pausa e acelera com a velocidade. O jogo em si conta dias
## (3 s cada a 1x); este relógio só define a luz e corre mais devagar (um dia inteiro em CYCLE_SECONDS a 1x).

const CYCLE_SECONDS := 240.0
const START_HOUR := 9.0
const HOUR_DAY := 16.0      # modo "Dia" fixo
const HOUR_NIGHT := 23.0    # modo "Noite" fixo
const DAWN_FROM := 5.5
const DAWN_TO := 7.5
const DUSK_FROM := 17.5
const DUSK_TO := 19.5

enum Mode { AUTO, DAY, NIGHT }

static func wrap_hour(h: float) -> float:
	return fposmod(h, 24.0)

## 0 = dia pleno, 1 = noite plena, com amanhecer e anoitecer suaves.
static func night_factor(hour: float) -> float:
	var h := wrap_hour(hour)
	if h < DAWN_FROM or h >= DUSK_TO:
		return 1.0
	if h < DAWN_TO:
		return 1.0 - smoothstep(DAWN_FROM, DAWN_TO, h)
	if h < DUSK_FROM:
		return 0.0
	return smoothstep(DUSK_FROM, DUSK_TO, h)

## Luz dourada perto do nascer e do pôr do sol (0 a 0,8; o menu usa 1,0 de propósito, aqui é um pouco mais sutil).
static func golden_factor(hour: float) -> float:
	var h := wrap_hour(hour)
	var a := maxf(0.0, 1.0 - absf(h - 6.8) / 1.3)
	var b := maxf(0.0, 1.0 - absf(h - 18.2) / 1.3)
	return 0.8 * maxf(a, b)

## Elevação do sol em graus: mais alto ao meio-dia, rasante ao amanhecer e entardecer; a noite fica fixa (lua).
static func sun_elevation(hour: float) -> float:
	var h := wrap_hour(hour)
	var day := 8.0 + 52.0 * maxf(0.0, sin(PI * (h - 6.5) / 12.0))
	return lerpf(day, 25.0, night_factor(h))

## Avança o relógio. `speed` é a velocidade do jogo (1, 2, 4...). Pausado não anda.
static func advance(hour: float, delta: float, speed: int, paused: bool) -> float:
	if paused:
		return wrap_hour(hour)
	return wrap_hour(hour + delta * float(speed) * 24.0 / CYCLE_SECONDS)

## Meta de hora de um modo fixo.
static func target_hour(mode: int) -> float:
	return HOUR_NIGHT if mode == Mode.NIGHT else HOUR_DAY

## Passo em direção à hora fixa, sempre para a frente (time-lapse), em `rate` horas por segundo.
static func step_toward(hour: float, target: float, delta: float, rate: float = 7.0) -> float:
	var h := wrap_hour(hour)
	var gap := fposmod(target - h, 24.0)
	if gap < 0.02:
		return target
	return wrap_hour(h + minf(gap, rate * delta))

static func label(hour: float) -> String:
	var h := wrap_hour(hour)
	var hh := int(h)
	var mm := int((h - float(hh)) * 60.0)
	return "%02d:%02d" % [hh, mm]

static func mode_name(mode: int) -> String:
	match mode:
		Mode.DAY:
			return "Dia"
		Mode.NIGHT:
			return "Noite"
	return "Auto"
