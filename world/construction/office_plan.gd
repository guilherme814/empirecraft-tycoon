class_name OfficePlan
extends RefCounted
## Planta construível da sede atual, em metros (x: -20..20, z: -26..0; frente do prédio em z = 0).
## Declara o que já existe na cena `Building`: paredes e colunas (hard), móveis fixos e áreas reservadas (soft) e os
## corredores de circulação dos funcionários (walk, área funcional).
## Se a sede mudar, esta lista muda junto; `tests/unit/test_build_rules.gd` confere que ela cobre o essencial.

const GROUND := "ground"
const UPPER := "upper"
const FLOOR_Y := {"ground": 0.02, "upper": 4.42}
const BOUNDS := Rect2(-19.6, -25.6, 39.2, 25.0)

static func make() -> BuildPlan:
	var p := BuildPlan.new()
	p.set_floor(GROUND, BOUNDS)
	p.set_floor(UPPER, BOUNDS)
	_ground(p)
	_upper(p)
	return p

static func _sq(c: Vector2, w: float, d: float) -> Rect2:
	return Rect2(c.x - w * 0.5, c.y - d * 0.5, w, d)

static func _bench(p: BuildPlan, floor_id: String, cx: float, cz: float, desks: int) -> void:
	var w := 5.0 if desks == 3 else 3.4
	p.add_soft(floor_id, _sq(Vector2(cx, cz), w, 3.2))

static func _ground(p: BuildPlan) -> void:
	# colunas e paredes
	for z in [-13.0, -24.0]:
		p.add_hard(GROUND, _sq(Vector2(0.0, z), 0.45, 0.45))
	p.add_hard(GROUND, Rect2(-7.5, -11.5, 7.3, 9.0))                    # sala de reunião de vidro
	p.add_hard(GROUND, Rect2(-16.5, -25.8, 13.0, 0.3))                  # parede de granito do showroom
	for x in [-16.0, -12.0, -8.0]:
		p.add_hard(GROUND, _sq(Vector2(x, -18.0), 0.96, 0.96))          # pedestais
	# bancadas do escritório
	for z in [-5.0, -12.0, -19.0]:
		_bench(p, GROUND, 3.6, z, 3)
		_bench(p, GROUND, 11.0, z, 3)
		_bench(p, GROUND, 17.0, z, 2)
	p.add_walk(GROUND, Rect2(6.1, -24.0, 2.4, 22.5))                    # corredor do escritório (área funcional: estreitar gera aviso)
	# recepção, saguão e sala de espera
	p.add_soft(GROUND, Rect2(-16.8, -11.4, 5.6, 5.0))                   # balcão e parede de logotipo
	p.add_soft(GROUND, Rect2(-19.8, -5.7, 4.2, 3.8))                    # lounge
	p.add_soft(GROUND, Rect2(-15.6, -6.2, 7.4, 6.0))                    # entrada e circulação dos visitantes (inclui o acesso ao lounge)
	p.add_soft(GROUND, Rect2(-9.3, -9.6, 1.5, 5.2))                     # jardineira
	p.add_soft(GROUND, Rect2(-11.3, -23.2, 2.6, 3.0))                   # showroom: sofá e mesa
	p.add_soft(GROUND, Rect2(12.0, -25.3, 5.0, 3.5))                    # colaboração
	for c in [Vector2(-19.0, -1.2), Vector2(-19.2, -6.4), Vector2(-9.3, -1.2), Vector2(-18.8, -24.5), Vector2(-2.2, -24.8),
			Vector2(18.8, -24.8), Vector2(10.2, -25.0), Vector2(19.0, -1.2)]:
		p.add_soft(GROUND, _sq(c, 1.5, 1.5))                            # plantas

static func _upper(p: BuildPlan) -> void:
	for x in [3.6, 11.0]:
		for z in [-8.0, -16.5]:
			_bench(p, UPPER, x, z, 3)
	p.add_walk(UPPER, Rect2(6.1, -24.0, 2.4, 22.5))                     # corredor (área funcional)
	p.add_soft(UPPER, Rect2(-13.1, -24.0, 2.2, 3.0))                    # sofá e mesa de centro
	p.add_soft(UPPER, Rect2(-12.1, -11.6, 4.2, 3.2))                    # mesa de reunião e cadeiras
	for c in [Vector2(-18.5, -2.0), Vector2(18.5, -2.0)]:
		p.add_soft(UPPER, _sq(c, 1.5, 1.5))
