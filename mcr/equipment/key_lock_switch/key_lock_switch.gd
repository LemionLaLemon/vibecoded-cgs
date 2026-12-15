@tool
class_name KeyLockSwitch
extends ControlSwitch
## Key lock selector switch (key_lock_switch.blend). The Key part turns.


func _init() -> void:
	handle_node = "Key"
	kind = "key_switch"
	positions = PackedStringArray(["OFF", "ON"])
	angles_deg = PackedFloat32Array([0.0, 90.0])
	position_index = 0
