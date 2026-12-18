class_name SoftwareStudio
extends RefCounted
## Ecossistema de aplicativos e serviços para aparelhos com o sistema operacional próprio.
## A simulação usa a base de dispositivos vendida pelo próprio grupo, sem duplicar produtos físicos.

static func catalog() -> Array:
	return [
		{"id": "cloud", "name": "Nuvem", "desc": "Backup, sincronização e armazenamento.", "work": 180.0, "cost": 85000.0, "monthly_user": 0.42, "adoption": 0.16, "maintenance": 0.12, "quality": 1.0},
		{"id": "security", "name": "Proteção", "desc": "Segurança, privacidade e proteção contra ameaças.", "work": 220.0, "cost": 115000.0, "monthly_user": 0.58, "adoption": 0.11, "maintenance": 0.18, "quality": 1.08},
		{"id": "creator", "name": "Creator Studio", "desc": "Edição de fotos, vídeo e conteúdo.", "work": 260.0, "cost": 145000.0, "monthly_user": 0.72, "adoption": 0.09, "maintenance": 0.22, "quality": 1.15},
		{"id": "gaming", "name": "Game Hub", "desc": "Biblioteca, sincronização e recursos para jogos.", "work": 240.0, "cost": 130000.0, "monthly_user": 0.64, "adoption": 0.13, "maintenance": 0.2, "quality": 1.12},
		{"id": "productivity", "name": "Workspace", "desc": "Notas, documentos e produtividade.", "work": 200.0, "cost": 95000.0, "monthly_user": 0.48, "adoption": 0.14, "maintenance": 0.14, "quality": 1.04}
	]

static func definition(kind: String) -> Dictionary:
	for item in catalog():
		if str(item.id) == kind:
			return item
	return {}

static func get_app(c: Company, app_id: int) -> Variant:
	for app in c.software_apps:
		if int(app.get("id", 0)) == app_id:
			return app
	return null

static func create(c: Company, kind: String) -> Dictionary:
	var def := definition(kind)
	if def.is_empty():
		return c._fail("Tipo de aplicativo inválido")
	if int(c.own_os.get("version", 0)) < 1:
		return c._fail("Lance primeiro a versão 1 do seu sistema operacional")
	if c.staff_of("programmer").is_empty():
		return c._fail("Contrate ao menos um programador")
	for app in c.software_apps:
		if str(app.get("kind", "")) == kind and str(app.get("state", "")) != "retired":
			return c._fail("Já existe um projeto ativo desse tipo")
	var cost := float(def.cost)
	if c.money < cost:
		return c._fail("Desenvolvimento exige %s" % Fmt.money(cost))
	c._expense(cost, "software_rd")
	var app := {
		"id": c._new_id(), "kind": kind, "name": str(def.name), "desc": str(def.desc),
		"state": "dev", "work": 0.0, "req": float(def.work), "quality": 1.0,
		"users": 0.0, "target_users": 0.0, "revenue_last": 0.0,
		"release_day": 0, "monthly_user": float(def.monthly_user),
		"adoption": float(def.adoption), "maintenance": float(def.maintenance),
		"base_quality": float(def.quality), "min_os": 1
	}
	c.software_apps.append(app)
	c.add_log("Projeto de software iniciado: %s" % app.name, "info", "success")
	return c._ok("Projeto iniciado", {"app": app})

static func tick(c: Company) -> void:
	var programmers: Array = c.staff_of("programmer")
	if programmers.is_empty():
		return
	var total_work := 0.0
	for employee in programmers:
		total_work += (0.5 + float(employee.pace) / 100.0) * (0.7 + 0.3 * employee.morale / 100.0) * c.employee_productivity(employee)
	for app in c.software_apps:
		if str(app.get("state", "")) != "dev":
			continue
		app["work"] = float(app.get("work", 0.0)) + total_work * 0.55
		if float(app.work) >= float(app.req):
			app["work"] = float(app.req)
			var avg := 0.0
			for employee in programmers:
				avg += float(employee.craft)
			avg /= float(programmers.size())
			app["quality"] = clampf(float(app.base_quality) * (0.85 + avg / 300.0), 0.75, 1.3)
			app["state"] = "ready"
			c.add_log("%s está pronto para publicação" % app.name, "good", "ready")

static func publish(c: Company, app_id: int) -> Dictionary:
	var app: Variant = get_app(c, app_id)
	if app == null:
		return c._fail("Aplicativo não encontrado")
	if str(app.get("state", "")) != "ready":
		return c._fail("O projeto ainda não está pronto")
	if int(c.own_os.get("version", 0)) < int(app.get("min_os", 1)):
		return c._fail("Atualize o sistema operacional para cumprir a compatibilidade")
	app["state"] = "live"
	app["release_day"] = c.day
	app["target_users"] = float(c.os_ecosystem()) * float(app.adoption) * float(app.quality)
	c.add_log("%s foi publicado no ecossistema" % app.name, "good", "release")
	return c._ok("Aplicativo publicado")

static func monthly(c: Company) -> void:
	var installed_base := float(c.os_ecosystem())
	for app in c.software_apps:
		if str(app.get("state", "")) != "live":
			continue
		if int(c.own_os.get("version", 0)) < int(app.get("min_os", 1)):
			continue
		var target := installed_base * float(app.adoption) * float(app.quality)
		app["target_users"] = target
		var users := float(app.get("users", 0.0))
		users = lerpf(users, target, 0.18)
		app["users"] = users
		var revenue := users * float(app.monthly_user)
		var maintenance := revenue * float(app.maintenance)
		app["revenue_last"] = revenue
		c._income(revenue, "software")
		c._expense(maintenance, "software_ops")

static func summary(c: Company) -> Dictionary:
	var users := 0.0
	var revenue := 0.0
	var live := 0
	for app in c.software_apps:
		if str(app.get("state", "")) == "live":
			live += 1
			users += float(app.get("users", 0.0))
			revenue += float(app.get("revenue_last", 0.0))
	return {"live": live, "users": users, "monthly_revenue": revenue}
