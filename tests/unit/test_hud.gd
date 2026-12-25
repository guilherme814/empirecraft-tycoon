extends RefCounted
## HUD: estrutura (8 departamentos, 9 itens de navegação), formatação, métricas, regras de conteúdo e pureza do domínio.

static func _all_text(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(FileAccess.get_file_as_string(dir + "/" + f))
	for sub in d.get_directories():
		_all_text(dir + "/" + sub, out)

static func run(t) -> void:
	# --- exatamente 8 departamentos, ids únicos, cada um com ícone válido e seções
	var depts: Array = DepartmentModel.DEPTS
	t.eq(depts.size(), 8, "a barra inferior tem exatamente 8 departamentos")
	var seen := {}
	for d in depts:
		t.ok(not seen.has(d.id), "id único: " + d.id)
		seen[d.id] = true
		t.ok(HudIcon.KINDS.has(d.icon), "ícone existe: " + d.icon)
		t.ok((d.sections as Array).size() >= 3, "seções em " + d.id)
	var labels: Array = []
	for d in depts:
		labels.append(d.label)
	t.eq(labels, ["Sede", "Equipe", "Produtos", "Tecnologia", "Produção", "Lojas", "Mercado", "Finanças"], "ordem dos 8 departamentos")
	# --- navegação lateral: 9 itens, ícones únicos
	var items: Array = LeftNavigation.ITEMS
	t.eq(items.size(), 9, "navegação lateral com 9 itens")
	var icons := {}
	for it in items:
		t.ok(HudIcon.KINDS.has(it.icon), "ícone da navegação existe: " + it.icon)
		t.ok(not icons.has(it.icon), "ícone único na navegação: " + it.icon)
		icons[it.icon] = true
	# --- formatação única
	t.eq(HudFormat.usd(2500000), "US$ 2,500,000", "dinheiro")
	t.eq(HudFormat.usd(-1250), "-US$ 1,250", "dinheiro negativo")
	t.eq(HudFormat.usd(0), "US$ 0", "dinheiro zero")
	t.eq(HudFormat.usd_delta_per_day(0), "US$ 0 / dia", "variação zero é neutra")
	t.eq(HudFormat.usd_delta_per_day(1500), "+US$ 1,500 / dia", "variação positiva")
	t.eq(HudFormat.pct(12.5), "12.50%", "percentual")
	t.eq(HudFormat.pct(3.0, true), "+3.00%", "percentual com sinal")
	t.eq(HudFormat.count(1234567), "1,234,567", "contagem")
	# --- escala e modo compacto
	t.near(HudMetrics.scale_for(96.0, 1080.0), 1.0, "desktop sem escala")
	var phone := HudMetrics.scale_for(440.0, 1080.0)
	t.ok(phone > 1.0 and phone <= 1.75, "celular recebe escala (%s)" % str(phone))
	t.ok(1080.0 / HudMetrics.scale_for(900.0, 1080.0) >= 560.0 - 0.5, "altura lógica nunca abaixo de 560")
	t.ok(HudMetrics.is_compact(Vector2(1411, 635)), "Xiaomi 12 escalado é compacto")
	t.ok(not HudMetrics.is_compact(Vector2(1920, 1080)), "desktop não é compacto")
	t.ok(HudMetrics.is_compact(Vector2(1000, 900)), "largura estreita é compacta")
	t.eq(HudMetrics.safe_insets(Rect2i(0, 0, 0, 0), Vector2i(2400, 1080), 1.0), Vector4.ZERO, "sem área segura, sem margem")
	var ins := HudMetrics.safe_insets(Rect2i(80, 0, 2240, 1080), Vector2i(2400, 1080), 0.5)
	t.near(ins.x, 40.0, "margem esquerda do entalhe")
	t.near(ins.z, 40.0, "margem direita")
	# --- conteúdo honesto: sem dados inventados
	var st := CompanyState.new()
	var world := {"seats_total": 48, "seats_occupied": 5}
	t.eq(st.stock_price, -1.0, "sem cotação de ações no início")
	for d in depts:
		var rows := DepartmentModel.summary_rows(d.id, st, world)
		t.ok(rows is Array, "resumo de " + d.id)
		for i in (d.sections as Array).size():
			var c := DepartmentModel.section_content(d.id, i, st, world)
			t.ok(c.has("rows") and c.has("note"), "conteúdo %s/%d tem linhas e nota" % [d.id, i])
			var blob := str(c)
			for banned in ["FPS", "Objetivo", "Conquista", "triângulo"]:
				t.ok(not blob.contains(banned), "%s/%d sem '%s'" % [d.id, i, banned])
	# --- HUD normal não mostra métricas técnicas nem objetivos
	var texts: Array[String] = []
	_all_text("res://presentation/hud", texts)
	t.ok(texts.size() >= 10, "arquivos da HUD lidos")
	var tech_labels := ["\"FPS\"", "\"Objetivo Atual\"", "\"Conquistas\""]
	for body in texts:
		for lab in tech_labels:
			t.ok(not body.contains(lab), "HUD não contém rótulo " + lab)
	# --- a HUD não vaza para o domínio
	var dom: Array[String] = []
	_all_text("res://domain", dom)
	for body in dom:
		t.ok(not body.contains("HudRoot") and not body.contains("presentation/"), "domínio não conhece a HUD")
