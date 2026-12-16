@tool
class_name TestSwitchGuard
extends Node3D
## SDV ATWS test switch in its grey sheet-metal guard (test_switch_guard.blend).

@export var tag: String = ""
@export_multiline var description: String = ""


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "switch")
