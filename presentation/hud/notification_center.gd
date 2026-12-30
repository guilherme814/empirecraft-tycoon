class_name NotificationCenter
extends PanelContainer
## Notificações operacionais da empresa. Novidades oficiais ficam no ReleaseCenter separado.

signal read_all()
signal release_center_requested()
var _list: VBoxContainer

func build() -> void:
	add_theme_stylebox_override("panel", HudTheme.panel(22, HudTheme.GLASS_DEEP))
	custom_minimum_size = Vector2(430, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var t := HudTheme.label("Notificações", HudTheme.FS_TITLE, HudTheme.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var news := HudButton.make("bell", "Novidades", HudButton.Layout.TEXT, Vector2(140, 48))
	news.pressed.connect(func() -> void: release_center_requested.emit())
	head.add_child(news)
	var x := HudButton.make("close", "Fechar", HudButton.Layout.ICON, Vector2(52, 52))
	x.pressed.connect(func() -> void: visible = false)
	head.add_child(x)
	v.add_child(HudTheme.separator())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	v.add_child(_list)
	visible = false

func refresh(st: CompanyState) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if st.notifications.is_empty():
		_list.add_child(HudTheme.label("Nenhuma notificação.", HudTheme.FS_BODY, HudTheme.MUTED))
	for n in st.notifications:
		var b := VBoxContainer.new()
		b.add_theme_constant_override("separation", 0)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(HudTheme.label("%s  ·  Dia %d" % [n.title, n.day], HudTheme.FS_BODY, HudTheme.TEXT if not n.read else HudTheme.MUTED))
		var tx := HudTheme.label(String(n.text), HudTheme.FS_SMALL, HudTheme.MUTED)
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size = Vector2(380, 0)
		b.add_child(tx)
		_list.add_child(b)
	reset_size()

func toggle(st: CompanyState) -> void:
	visible = not visible
	refresh(st)
	if visible:
		read_all.emit()
