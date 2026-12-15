@tool
class_name ReactorModeSwitch
extends Node3D
## Reactor mode switch (key-lock, brass lever) on P603. Model: mode_switch.blend; Handle rotates about Z.
## Positions follow FSAR 7.2: SHUTDOWN, REFUEL, STARTUP/HOT STANDBY, RUN.

const POSITIONS: Array[String] = ["SHUTDOWN", "REFUEL", "STARTUP", "RUN"]
const ANGLES_DEG: Array[float] = [-135.0, -165.0, 165.0, 180.0]   # lever pointing left = RUN, as photographed

@export var tag: String = "REACTOR MODE"
@export_multiline var description: String = ""
@export_range(0, 3) var position_index: int = 3:
	set(v):
		position_index = clampi(v, 0, 3)
		_apply()


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "key_switch")
	_apply()


func _apply() -> void:
	var h: Node3D = get_node_or_null("Handle")
	if h != null:
		h.rotation.z = deg_to_rad(ANGLES_DEG[position_index] - 180.0)
