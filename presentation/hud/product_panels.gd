class_name ProductPanels
extends RefCounted
## Conteúdo do departamento Produtos: portfólio (com os rascunhos salvos) e a porta de entrada do Studio de Smartphone.

static func _wrap(text: String, col: Color) -> Label:
	var l := HudTheme.label(text, HudTheme.FS_BODY, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func _segment_name(d: Dictionary) -> String:
	return String(SmartphoneDraft.SEGMENT_NAMES.get(String(d.get("segment", "mid")), "Intermediário"))

static func build_portfolio(box: VBoxContainer, st: CompanyState) -> void:
	box.add_child(HudRow.make("Produtos no portfólio", str(st.market_products.size()), false, 46.0))
	for p in st.market_products:
		var status := "Ativo" if bool(p.get("active", true)) else "Retirado"
		var stock := int(p.get("stock_on_hand", 0))
		var sold := int(p.get("units_sold_total", p.get("lifetime_units", 0)))
		box.add_child(HudRow.make(String(p.get("name", "Produto")), "%s • estoque %d • vendidos %d" % [status, stock, sold], false, 48.0))
		if p.has("customer_rating"):
			box.add_child(HudRow.make("Avaliação dos clientes", "%.1f / 5 (%d avaliações)" % [float(p.customer_rating), int(p.get("review_count", 0))], false, 40.0))
	box.add_child(HudRow.make("Rascunhos salvos", str(st.drafts.size()), false, 46.0))
	if st.drafts.is_empty():
		box.add_child(_wrap("Nenhum projeto salvo. Abra o Studio em Criação de produtos.", HudTheme.MUTED))
		return
	box.add_child(HudTheme.label("Rascunhos (mais recentes primeiro)", HudTheme.FS_SMALL, HudTheme.CYAN))
	var i := st.drafts.size() - 1
	var shown := 0
	while i >= 0 and shown < 12:
		var d: Dictionary = st.drafts[i]
		box.add_child(HudRow.make(String(d.get("name", "Sem nome")), _segment_name(d), false, 46.0))
		i -= 1
		shown += 1

## `on_open`: chamado ao tocar em "Abrir Studio".
static func build_creation(box: VBoxContainer, st: CompanyState, on_open: Callable) -> void:
	box.add_child(_wrap("Escolha cada componente do aparelho e veja na hora a pontuação, o custo, a margem e o prazo. Tecnologias novas dependem da época e da eficiência de pesquisa da sua equipe.", HudTheme.TEXT))
	var b := HudButton.make("cube", "Abrir Studio de Smartphone", HudButton.Layout.ICON_LABEL_RIGHT, Vector2(0, 64))
	b.name = "AbrirStudio"
	b.gold = true
	b.radius = 18
	b.font_size = HudTheme.FS_BODY
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(on_open)
	box.add_child(b)
	box.add_child(HudRow.make("Rascunhos salvos", str(st.drafts.size()), false, 46.0))
