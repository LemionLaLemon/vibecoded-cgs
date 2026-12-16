@tool
class_name MaStation
extends Node3D
## RFW manual/auto station on the P603 desk (ma_station.blend).

@export var tag: String = ""
@export_multiline var description: String = ""


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "screen")
