@tool
class_name ControlSwitch
extends Node3D
## Base for rotary control switches: rotates the model's handle part (handle_node) about its local Z
## to the angle of the current position. Angles are degrees clockwise from straight up, as seen from
## the front. Equipment scripts set their own defaults.

@export var tag: String = ""
@export_multiline var description: String = ""
@export var positions: PackedStringArray = PackedStringArray(["CLOSE", "NORM", "OPEN"]):
	set(v):
		positions = v
		_apply()
@export var angles_deg: PackedFloat32Array = PackedFloat32Array([-45.0, 0.0, 45.0]):
	set(v):
		angles_deg = v
		_apply()
@export var position_index: int = 1:
	set(v):
		position_index = v
		_apply()

var handle_node: String = "Handle"
var kind: String = "switch"


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, kind)
	_apply()


func _apply() -> void:
	var h: Node3D = get_node_or_null(handle_node)
	if h == null or angles_deg.is_empty():
		return
	var i: int = clampi(position_index, 0, angles_deg.size() - 1)
	h.rotation.z = -deg_to_rad(angles_deg[i])


func turn(step: int) -> void:
	position_index = clampi(position_index + step, 0, maxi(angles_deg.size() - 1, 0))
