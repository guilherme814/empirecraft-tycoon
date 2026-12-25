class_name NavigationRail
extends PanelContainer
## Nível 1 da navegação: trilho vertical à esquerda com os oito departamentos (ícone + rótulo).
## É a única navegação principal da HUD: não há barra inferior nem faixa que role na horizontal.
## O departamento ativo recebe destaque verde; tocar de novo no ativo fecha o painel (decisão do NavState).

signal selected(id: String)

var buttons: Dictionary = {}
var _box: VBoxContainer
var gap: float = 4.0

func build() -> void:
	add_theme_stylebox_override("panel", _style())
	_box = VBoxContainer.new()
	_box.name = "Departamentos"
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	for d in DepartmentModel.DEPTS:
		var b := HudButton.make(d.icon, d.label, HudButton.Layout.ICON_LABEL_BELOW, Vector2(84, 64))
		b.font_size = HudTheme.FS_SMALL
		b.name = "Rail_" + String(d.id)
		var id: String = d.id
		b.pressed.connect(func() -> void: selected.emit(id))
		_box.add_child(b)
		buttons[id] = b

func _style() -> StyleBoxFlat:
	var s := HudTheme.panel(26)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func set_selected(id: String) -> void:
	for k in buttons:
		(buttons[k] as HudButton).active = (k == id)

## Tamanho dos botões e espaço entre eles. A altura é calculada pela HUD para caber na tela sem rolagem.
func set_metrics(btn_w: float, btn_h: float, gap_px: float, fs: int) -> void:
	gap = gap_px
	_box.add_theme_constant_override("separation", int(gap_px))
	for k in buttons:
		var b: HudButton = buttons[k]
		b.custom_minimum_size = Vector2(btn_w, btn_h)
		b.font_size = fs
		b.queue_redraw()
	reset_size()

## Altura total do trilho para um dado tamanho de botão (margens de 8 + 8 botões + 7 espaços).
static func total_height(btn_h: float, gap: float) -> float:
	return 8.0 * btn_h + 7.0 * gap + 16.0
