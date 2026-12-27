extends RefCounted
## Catálogo de tecnologias por época, desbloqueio antecipado e eficiência de pesquisa.

static func run(t) -> void:
	var cat := TechDataLoader.load_catalog()
	t.ok(cat.is_valid(), "techs.json válido: " + str(cat.errors))
	t.ok(cat.data_status == "gameplay_reference" and cat.notice != "", "anos marcados como referência de jogo, com aviso")
	t.eq(cat.categories.size(), 8, "oito categorias")
	for c in cat.categories:
		t.ok(cat.techs_in(String(c.id)).size() >= 4, "categoria %s tem pelo menos 4 tecnologias" % c.id)
	# esquema e validações
	t.ok(not TechDataLoader.load_catalog("res://data/tech/nao_existe.json").is_valid(), "arquivo ausente é inválido")
	t.ok(not TechCatalog.parse({"schema_version": 9}).is_valid(), "esquema desconhecido é rejeitado")
	var base := {"schema_version": 1, "categories": [{"id": "a", "label": "A", "icon": "x"}],
		"techs": [{"id": "t1", "name": "T1", "category": "a", "year": 2015, "requires": []},
			{"id": "t2", "name": "T2", "category": "a", "year": 2013, "requires": ["t1"]}]}
	t.ok(not TechCatalog.parse(base).is_valid(), "pré-requisito mais recente é rejeitado")
	var dup: Dictionary = base.duplicate(true)
	dup.techs[1] = {"id": "t1", "name": "Repetida", "category": "a", "year": 2016, "requires": []}
	t.ok(not TechCatalog.parse(dup).is_valid(), "id repetido é rejeitado")
	var nocat: Dictionary = base.duplicate(true)
	nocat.techs[1] = {"id": "t3", "name": "T3", "category": "zzz", "year": 2016, "requires": []}
	t.ok(not TechCatalog.parse(nocat).is_valid(), "categoria inexistente é rejeitada")
	# disponibilidade por época
	var c13 := cat.counts(2013, 0.0)
	var c20 := cat.counts(2020, 0.0)
	t.ok(int(c20.available) > int(c13.available), "2020 libera mais tecnologias que 2013")
	t.eq(int(c13.available) + int(c13.early) + int(c13.locked), cat.all_techs().size(), "toda tecnologia tem um estado")
	t.eq(int(c13.early), 0, "sem eficiência nada é antecipável")
	t.ok(int(cat.counts(2013, 1.0).early) > 0, "com eficiência máxima dá para antecipar")
	# processadores: 5 nm só existe em 2020
	t.eq(TechAvailability.status(int(cat.tech("cpu_5nm").year), 2013, 0.0), "locked", "5 nm travado em 2013")
	t.eq(TechAvailability.status(int(cat.tech("cpu_5nm").year), 2020, 0.0), "available", "5 nm disponível em 2020")
	t.eq(TechAvailability.status(int(cat.tech("cpu_28nm").year), 2013, 0.0), "available", "28 nm disponível em 2013")
	# regra de antecipação
	t.eq(TechAvailability.early_reach(0.0), 0, "eficiência 0: nenhum ano")
	t.eq(TechAvailability.early_reach(0.2), 1, "20%: 1 ano")
	t.eq(TechAvailability.early_reach(0.59), 2, "59%: 2 anos")
	t.eq(TechAvailability.early_reach(0.6), 3, "60%: 3 anos")
	t.eq(TechAvailability.early_reach(1.0), 5, "100%: 5 anos")
	t.eq(TechAvailability.early_reach(7.0), 5, "limite de 5 anos")
	t.eq(TechAvailability.status(2016, 2013, 0.6), "early", "3 anos à frente com 60%: antecipável")
	t.eq(TechAvailability.status(2017, 2013, 0.6), "locked", "4 anos à frente com 60%: travado")
	t.near(TechAvailability.required_efficiency(3), 0.6, "eficiência mínima de 3 anos")
	t.near(TechAvailability.early_cost_factor(2016, 2013), 2.05, "3 anos antecipados: +105% de custo e tempo")
	t.near(TechAvailability.early_cost_factor(2010, 2013), 1.0, "tecnologia disponível não tem acréscimo")
	# eficiência de pesquisa
	t.near(ResearchEfficiency.compute(1.0, 1.0), 1.0, "equipe e condições perfeitas")
	t.near(ResearchEfficiency.compute(1.0, 0.0), 0.6, "só equipe vale 60%")
	t.near(ResearchEfficiency.compute(0.0, 1.0), 0.4, "só condições vale 40%")
	t.near(ResearchEfficiency.compute(9.0, -3.0), 0.6, "valores fora do intervalo são limitados")
	t.near(ResearchEfficiency.team_quality([{"skill": 0.5}, {"skill": 1.0}, {}]), 0.5, "média de skill; sem skill vale 0")
	var st := CompanyState.new()
	t.near(float(ResearchEfficiency.from_state(st).total), 0.0, "empresa sem funcionários tem eficiência 0")
	for i in 6:
		st.employees.append({"id": "a%d" % i, "name": "A", "role": "x", "role_id": "researcher", "skill": 1.0})
	t.near(float(ResearchEfficiency.from_state(st, 1.0).total), 1.0, "equipe ótima e boas condições: 100%")
	# departamento Tecnologia mostra dados reais da época
	st = CompanyState.new()
	st.start_year = 2013
	var sec := DepartmentModel.section_content("tecnologia", 1, st, {})
	t.ok((sec.rows as Array).size() >= 10, "Árvore tecnológica lista as categorias")
	t.eq(String(sec.rows[0][1]), "2013", "mostra o ano atual da campanha")
