@tool
class_name ValveControlSwitch
extends ControlSwitch
## Valve / pump control switch with knurled collar and bat handle (valve_control_switch.blend).


func _init() -> void:
	positions = PackedStringArray(["CLOSE", "AUTO", "OPEN"])
	angles_deg = PackedFloat32Array([-45.0, 0.0, 45.0])
