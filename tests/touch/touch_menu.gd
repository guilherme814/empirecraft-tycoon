extends SceneTree
## Toque de ponta a ponta no menu inicial e no assistente de criação de empresa (as 4 etapas).
## Rodar sob xvfb, como o touch_flow.gd:
##   xvfb-run -a -s "-screen 0 2400x1080x24" godot --rendering-driver opengl3 --path . --resolution 2400x1080 --script res://tests/touch/touch_menu.gd

var r: TouchRig
var m: Node

func ok(c: bool, msg: String) -> void:
	r.ok(c, msg)

func _init() -> void:
	r = TouchRig.new(self)
	root.disable_3d = true
	m = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate()
	m.force_scale = 1.7     # a escala do Xiaomi 12
	root.add_child(m)
	await r.settle(10)
	ok(absf(root.get_visible_rect().size.y - 635.3) < 1.0, "o teste roda no layout do celular (1411x635 lógicos)")
	await _seq_menu()
	await _seq_wizard()
	print("%d verificações de toque, %d falhas" % [r.checks, r.fails])
	print("TOUCH MENU PASSED" if r.fails == 0 else "TOUCH MENU FAILED")
	quit(0 if r.fails == 0 else 1)

func _seq_menu() -> void:
	print("-- sequência: menu inicial")
	var small: Array = r.small_targets(m, 48.0)
	ok(small.is_empty(), "menu: alvos de toque >= 48 " + str(small))
	var b: HudButton = m._btns["options"]
	await r.tap(b)
	await r.settle(6)
	ok(m._panel != null and m._panel.visible, "tocar em Opções abre o painel")
	ok(r.scroll_blockers(m).is_empty(), "painel do menu: nada engole o arraste " + str(r.scroll_blockers(m)))
	m.close_panel()
	await r.settle(4)

func _seq_wizard() -> void:
	print("-- sequência: assistente de criação de empresa")
	await r.tap(m._btns["new"])
	await r.settle(8)
	var w: NewCompanyWizard = m._wizard
	ok(w != null and w.visible, "tocar em Nova Empresa abre o assistente")
	if w == null:
		return
	# etapa 1: lista de países
	var list: ScrollContainer = w._location._list_scroll
	var maxv := int(list.get_v_scroll_bar().max_value - list.get_v_scroll_bar().page)
	ok(maxv > 100, "a lista de países passa da janela (%d px a rolar)" % maxv)
	var country_before := w.state.country_id
	var btn := r.visible_button(list)
	ok(btn != null, "há um país à vista para o dedo tocar")
	var a := r.win(btn)
	await r.drag(a, a + Vector2(0, -300) * 1.7, 10)
	await r.settle(25)
	ok(list.scroll_vertical > 60, "arrastar sobre um país rola a lista (rolou %d)" % list.scroll_vertical)
	ok(w.state.country_id == country_before, "o arraste não escolhe o país")
	var pick := r.visible_button(list)
	await r.tap(pick)
	await r.settle(6)
	ok(w.state.country_id != "" and w.state.country_id != country_before, "tocar num país escolhe o país")
	ok(r.scroll_blockers(w).is_empty(), "etapa 1: nada engole o arraste " + str(r.scroll_blockers(w)))
	var s1: Array = r.small_targets(w, 44.0)
	ok(s1.is_empty(), "etapa 1: alvos de toque >= 44 " + str(s1))
	# região
	var reg := r.find(w._location, "Regioes")
	if reg != null:
		for c in reg.get_children():
			if c is HudButton and not (c as HudButton).disabled:
				await r.tap(c)
				break
	await r.settle(4)
	ok(w.next_btn != null and not w.next_btn.disabled, "escolhidos país e região, o Próximo libera")
	await r.tap(w.next_btn)
	await r.settle(8)
	ok(w.state.step == WizardState.STEP_IDENTITY, "tocar em Próximo vai para a Identidade")
	ok(r.scroll_blockers(w).is_empty(), "etapa 2: nada engole o arraste " + str(r.scroll_blockers(w)))
	# completar a identidade pelo estado (o teclado virtual não é o objeto deste teste) e seguir
	w.state.set_company_name("Aurora Devices")
	w.state.set_owner_name("Luis")
	w._refresh()
	await r.settle(3)
	await r.tap(w.next_btn)
	await r.settle(8)
	ok(w.state.step == WizardState.STEP_CAPITAL, "tocar em Próximo vai para Capital e regras")
	ok(r.scroll_blockers(w).is_empty(), "etapa 3: nada engole o arraste " + str(r.scroll_blockers(w)))
	var s3: Array = r.small_targets(w, 44.0)
	ok(s3.is_empty(), "etapa 3: alvos de toque >= 44 " + str(s3))
	# voltar com o dedo
	await r.tap(w.back_btn)
	await r.settle(6)
	ok(w.state.step == WizardState.STEP_IDENTITY, "tocar em Voltar retorna à etapa anterior sem perder o que foi escolhido")
	ok(w.state.company_name == "Aurora Devices" and w.state.country_id != "", "as escolhas continuam guardadas")
