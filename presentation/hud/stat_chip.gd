class_name StatChip
extends PanelContainer
## Indicador da barra superior: ícone + valor principal + linha secundária opcional.

var _icon: HudIconView
var _main: Label
var _sub: Label
var compact: bool = false

static func make(icon_kind: String, icon_color: Color = HudTheme.CYAN) -> StatChip:
	var c := StatChip.new()
	c.add_theme_stylebox_override("panel", HudTheme.chip())
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(h)
	c._icon = HudIconView.make(icon_kind, 34, icon_color)
	c._icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c._icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	c._main = HudTheme.label("", HudTheme.FS_BODY, HudTheme.TEXT)
	c._sub = HudTheme.label("", HudTheme.FS_SMALL, HudTheme.MUTED)
	v.add_child(c._main)
	v.add_child(c._sub)
	return c

func set_values(main_text: String, sub_text: String = "", sub_color: Color = HudTheme.MUTED) -> void:
	_main.text = main_text
	_sub.text = sub_text
	_sub.visible = (not compact) and sub_text != ""
	_sub.add_theme_color_override("font_color", sub_color)

func main_text() -> String:
	return _main.text

func set_compact(c: bool) -> void:
	compact = c
	_sub.visible = (not c) and _sub.text != ""
