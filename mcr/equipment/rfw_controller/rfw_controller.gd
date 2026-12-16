@tool
class_name RfwController
extends Node3D
## RFW CONTROL SYSTEM hand station on the P603 desk (rfw_controller.blend).

@export var tag: String = ""
@export_multiline var description: String = ""


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "screen")
