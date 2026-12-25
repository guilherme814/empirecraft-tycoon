class_name LeftNavigation
extends PanelContainer
## Navegação lateral esquerda. Recolhida: só ícones; expandida: ícone + nome. Cada ícone é único.

signal selected(id: String)

const ITEMS := [
	{"id": "geral", "label": "Visão geral", "icon": "home"},
	{"id": "sede", "label": "Sedes", "icon": "building"},
	{"id": "equipe", "label": "Equipe", "icon": "people"},
	{"id": "produtos", "label": "Produtos", "icon": "cube"},
	{"id": "tecnologia", "label": "Tecnologia", "icon": "flask"},
	{"id": "producao", "label": "Produção", "icon": "factory"},
	{"id": "lojas", "label": "Lojas", "icon": "store"},
	{"id": "mercado", "label": "Mercado", "icon": "globe"},
	{"id": "financas", "label": "Finanças", "icon": "coins"},
]
var buttons: Dictionary = {}
var expanded: bool = false
var btn_size: float = 64.0

func build() -> void:
	add_theme_stylebox_override("panel", HudTheme.panel(26))
	var v := VBoxContainer.new()
	v.name = "Itens"
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	for it in ITEMS:
		var b := HudButton.make(it.icon, it.label, HudButton.Layout.ICON, Vector2(btn_size, btn_size))
		var id: String = it.id
		b.pressed.connect(func() -> void: selected.emit(id))
		v.add_child(b)
		buttons[id] = b

func set_selected(id: String) -> void:
	for k in buttons:
		(buttons[k] as HudButton).active = (k == id)

func set_expanded(e: bool, size_px: float = btn_size) -> void:
	expanded = e
	btn_size = size_px
	for it in ITEMS:
		var b: HudButton = buttons[it.id]
		b.layout = HudButton.Layout.ICON_LABEL_RIGHT if e else HudButton.Layout.ICON
		b.font_size = HudTheme.FS_BODY
		b.custom_minimum_size = Vector2(210 if e else size_px, size_px)
		b.queue_redraw()
	(get_node("Itens") as VBoxContainer).add_theme_constant_override("separation", 3 if size_px < 56.0 else 6)
	reset_size()
