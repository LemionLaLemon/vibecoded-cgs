@tool
class_name JoystickSwitch
extends Node3D
## Bypass joystick switch (joystick_switch.blend). The Handle part (lever and mushroom knob) pivots at its
## origin; tilt_deg leans it towards tilt_dir_deg, measured in the panel plane from +X (0 = right,
## 90 = up, 180 = left). On P603 the vertical-face IRM/APRM bypass joysticks rest leaning left.

@export var tag: String = ""
@export_multiline var description: String = ""
@export_range(0.0, 80.0) var tilt_deg: float = 0.0:
	set(v):
		tilt_deg = v
		_apply()
@export var tilt_dir_deg: float = 180.0:
	set(v):
		tilt_dir_deg = v
		_apply()


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "switch")
	_apply()


func _apply() -> void:
	var h: Node3D = get_node_or_null("Handle")
	if h == null:
		return
	var a: float = deg_to_rad(tilt_dir_deg)
	var axis: Vector3 = Vector3(-sin(a), cos(a), 0.0)
	h.basis = Basis(axis, deg_to_rad(tilt_deg)) if tilt_deg > 0.0 else Basis()
