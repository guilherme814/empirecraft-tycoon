class_name StudioReport
extends RefCounted
## Texto da simulação: por que cada nota saiu como saiu, a partir das peças e das estatísticas do projeto.
## Não faz conta nova: só descreve o que SmartphoneEval já calculou.

const PROFILE_NAMES := {"general": "Geral", "gamer": "Gamer", "photo": "Fotografia", "budget": "Econômico"}

static func _n(s: StudioSession, cid: String) -> String:
	return String(s.cat.component(String(s.draft.selections.get(cid, ""))).get("name", "—"))

static func _f(s: StudioSession, cid: String, k: String) -> float:
	return float(s.cat.component(String(s.draft.selections.get(cid, ""))).get(k, 0.0))

## [{dim, name, score, text}] na ordem de SmartphoneEval.DIMENSIONS. Vazio se o projeto está incompleto.
static func explain(s: StudioSession) -> Array:
	var ev := s.ev
	if not bool(ev.get("complete", false)):
		return []
	var st: Dictionary = ev.stats
	var extras := (s.draft.selections.get("camera_extra", []) as Array).size()
	var heat := int(round((1.0 - float(st.thermal_factor)) * 100.0))
	var out: Array = []
	var texts := {
		"performance": "%s e %s%s." % [_n(s, "soc"), _n(s, "ram"), (", com perda de %d%% por calor" % heat) if heat > 0 else ", sem perda por calor"],
		"camera": "Principal: %s. Frontal: %s. %s." % [_n(s, "camera_main"), _n(s, "camera_front"), ("%d câmera%s extra%s" % [extras, "" if extras == 1 else "s", "" if extras == 1 else "s"]) if extras > 0 else "Sem câmeras extras"],
		"battery": "%s: cerca de %s h de uso e carga de %d W." % [_n(s, "battery"), StudioText.f1(float(st.autonomy_h)), int(st.charge_w)],
		"design": "%s, acabamento %s, %s mm de espessura e %d g." % [_n(s, "material"), _n(s, "finish").to_lower(), StudioText.f1(float(st.thickness_mm)), int(round(float(st.weight_g)))],
		"innovation": "Média da novidade das peças principais, descontando as que já ficaram antigas%s." % ((", e %d peça%s antecipada%s" % [(ev.dev.early_components as Array).size(), "" if (ev.dev.early_components as Array).size() == 1 else "s", "" if (ev.dev.early_components as Array).size() == 1 else "s"]) if not (ev.dev.early_components as Array).is_empty() else ""),
		"reliability": "%s e %s%s%s." % [_n(s, "material"), _n(s, "resistance"), ", mas o formato dobrável tem mais pontos de falha" if bool(s.cat.component(String(s.draft.selections.get("format", ""))).get("foldable", false)) else "", (" e esquenta (%d%% de perda)" % heat) if heat > 0 else ""],
		"value": "Preço de %s contra um valor justo de %s para o nível do aparelho." % [MoneyText.usd(int(ev.price)), MoneyText.usd(int(ev.fair_price))],
	}
	for dim in SmartphoneEval.DIMENSIONS:
		out.append({"dim": dim, "name": String(SmartphoneEval.DIMENSION_NAMES[dim]), "score": float(ev.scores[dim]), "text": String(texts[dim])})
	return out

## Linha de resultado da simulação: "ok" (verde) ou quantos erros impedem produzir.
static func verdict(s: StudioSession) -> Dictionary:
	if not bool(s.ev.get("complete", false)):
		return {"ok": false, "text": "Projeto incompleto: falta escolher componentes."}
	var errs := 0
	var warns := 0
	for i in s.ev.issues:
		if String(i.level) == "error":
			errs += 1
		else:
			warns += 1
	if errs > 0:
		return {"ok": false, "text": "%d problema%s impede%s produzir este aparelho." % [errs, "" if errs == 1 else "s", "" if errs == 1 else "m"]}
	if warns > 0:
		return {"ok": true, "text": "Pode ser produzido, com %d aviso%s." % [warns, "" if warns == 1 else "s"]}
	return {"ok": true, "text": "Sem incompatibilidades. Pode ser produzido."}
