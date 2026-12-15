@tool
class_name JHandleSwitch
extends ControlSwitch
## J-handle control switch (j_handle_switch.blend). Default positions OFF / AUTO / ON.


func _init() -> void:
	positions = PackedStringArray(["STOP", "NORM", "START"])
	angles_deg = PackedFloat32Array([-45.0, 0.0, 45.0])
