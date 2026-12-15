@tool
class_name PistolGripSwitch
extends ControlSwitch
## GE SB-1 pistol-grip control switch (pistol_grip_switch.blend). The handle points down at NORMAL
## (as on the user's SB-1 photo); TRIP/CLOSE are 45 degrees either side.


func _init() -> void:
	positions = PackedStringArray(["TRIP", "NORMAL", "CLOSE"])
	angles_deg = PackedFloat32Array([-45.0, 0.0, 45.0])
