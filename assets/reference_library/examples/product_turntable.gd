extends Node3D
## Example-only product turntable for an isolated preview scene.
## Attach the imported GLB beneath this node. Keep it out of production scenes
## until frame-time and memory budgets have been measured.

@export_range(0.0, 1.5, 0.01) var radians_per_second := 0.35
@export var auto_rotate := true
@export var pause_when_unfocused := true

var _app_focused := true

func _ready() -> void:
    get_viewport().gui_focus_changed.connect(_on_gui_focus_changed)

func _process(delta: float) -> void:
    if not auto_rotate:
        return
    if pause_when_unfocused and not _app_focused:
        return
    rotate_y(radians_per_second * minf(delta, 0.05))

func _on_gui_focus_changed(_control: Control) -> void:
    _app_focused = true

func set_preview_active(active: bool) -> void:
    auto_rotate = active
