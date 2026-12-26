extends RefCounted
## Bandeiras: cobertura do catálogo e fidelidade dos detalhes (estrelas, listras, trigramas, raios).

static func run(t) -> void:
	var cat := WorldDataLoader.load_catalog()
	for c in cat.search("", "all"):
		t.ok(FlagPainter.has_flag(String(c.code)), "bandeira existe: %s" % c.code)
	t.ok(FlagPainter.has_flag("CN"), "bandeira da China existe")
	t.ok(not FlagPainter.has_flag("XX"), "código desconhecido não tem bandeira")
	# EUA: 50 estrelas dentro do cantão, 13 listras
	var st := FlagPainter.us_stars()
	t.ok(st.size() == 50, "EUA: 50 estrelas")
	var cn := FlagPainter.us_canton()
	var inside := true
	for p in st:
		if not cn.grow(-0.3).has_point(p):
			inside = false
	t.ok(inside, "EUA: todas as estrelas dentro do cantão")
	t.ok(absf(cn.size.y - FlagPainter.H * 7.0 / 13.0) < 0.001, "EUA: cantão cobre 7 das 13 listras")
	# Brasil: 27 estrelas dentro do globo (raio 1)
	var bs := FlagPainter.brazil_stars()
	t.ok(bs.size() == 27, "Brasil: 27 estrelas")
	var ok := true
	for p in bs:
		if p.length() > 0.95:
			ok = false
	t.ok(ok, "Brasil: estrelas dentro do globo")
	# Coreia: trigramas
	var tr := FlagPainter.korea_trigrams()
	t.ok(tr.geon == [true, true, true] and tr.gon == [false, false, false], "Coreia: Geon e Gon")
	t.ok(tr.gam == [false, true, false] and tr.ri == [true, false, true], "Coreia: Gam e Ri")
	# estrela de 5 pontas tem 10 vértices; de 7 pontas, 14
	t.ok(FlagPainter.star_points(Vector2.ZERO, 1.0, 0.0, 5).size() == 10, "estrela de 5 pontas")
	t.ok(FlagPainter.star_points(Vector2.ZERO, 1.0, 0.0, 7).size() == 14, "estrela de 7 pontas")
