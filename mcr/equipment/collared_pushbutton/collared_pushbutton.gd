@tool
class_name CollaredPushbutton
extends Node3D
## Reactor manual scram pushbutton in a red collar (collared_pushbutton.blend). press() pushes Button in.

@export var tag: String = ""
@export_multiline var description: String = ""


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "pushbutton")


func press() -> void:
	var b: Node3D = get_node_or_null("Button")
	if b == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(b, "position:z", b.position.z - 0.006, 0.06)
	tw.tween_property(b, "position:z", b.position.z, 0.1)
