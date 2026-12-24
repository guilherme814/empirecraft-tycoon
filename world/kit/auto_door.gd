class_name AutoDoor
extends Node3D
## Porta de vidro de correr automática: abre quando algum alvo (Node3D) chega perto.

@export var width: float = 3.2
@export var height: float = 2.6
@export var trigger_radius: float = 2.6
var targets: Array[Node3D] = []
var _open: float = 0.0
var _left: Node3D
var _right: Node3D

func _ready() -> void:
	var pw := width * 0.5
	_left = _panel(pw)
	_right = _panel(pw)
	add_child(_left)
	add_child(_right)
	_apply()

func _panel(w: float) -> Node3D:
	var n := Node3D.new()
	var mb := MeshBuilder.new()
	mb.box("glass", Vector3(0, height / 2.0, 0), Vector3(w - 0.04, height - 0.1, 0.02))
	mb.box("aluminum_dark", Vector3(0, height - 0.03, 0), Vector3(w, 0.06, 0.06))
	mb.box("aluminum_dark", Vector3(0, 0.05, 0), Vector3(w, 0.1, 0.06))
	mb.box("aluminum_dark", Vector3(-w / 2.0 + 0.03, height / 2.0, 0), Vector3(0.06, height, 0.06))
	mb.box("aluminum_dark", Vector3(w / 2.0 - 0.03, height / 2.0, 0), Vector3(0.06, height, 0.06))
	mb.box("steel", Vector3(w / 2.0 - 0.12, 1.0, 0.04), Vector3(0.02, 0.5, 0.02))
	var mi := MeshInstance3D.new()
	mi.mesh = mb.build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n

func _process(delta: float) -> void:
	var want := 0.0
	var c := global_position
	for t in targets:
		if is_instance_valid(t) and Vector2(t.global_position.x - c.x, t.global_position.z - c.z).length() < trigger_radius:
			want = 1.0
			break
	_open = move_toward(_open, want, delta * 1.4)
	_apply()

func _apply() -> void:
	var pw := width * 0.5
	var s := smoothstep(0.0, 1.0, _open) * (pw - 0.08)
	if _left:
		_left.position = Vector3(-pw * 0.5 - s, 0, 0)
		_right.position = Vector3(pw * 0.5 + s, 0, 0.07)

func is_open() -> bool:
	return _open > 0.5
