@tool
class_name SquarePushbutton
extends Node3D
## Illuminated square pushbutton, chrome bezel (square_pushbutton.blend). Lens colour and legend per instance; press() pushes the
## Button part in briefly.

@export var tag: String = ""
@export_multiline var description: String = ""
@export var legend: String = "":
	set(v):
		legend = v
		_apply()
@export_enum("yellow", "white", "grey", "green", "red", "amber", "blue") var colour: String = "yellow":
	set(v):
		colour = v
		_apply()
@export var lit: bool = false:
	set(v):
		lit = v
		_apply()


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag if tag != "" else legend, "pushbutton")
	_apply()


func _apply() -> void:
	var b: Node3D = get_node_or_null("Button")
	if b == null:
		return
	Lens.apply(b.get_node_or_null(".") as MeshInstance3D, colour, lit, 0.8)
	Lens.legend(b, legend, Vector3(0, 0, 0.0045), 0.026, 24, 0.00014, Color(0.06, 0.06, 0.06), 10)


func press() -> void:
	var b: Node3D = get_node_or_null("Button")
	if b == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(b, "position:z", b.position.z - 0.003, 0.05)
	tw.tween_property(b, "position:z", b.position.z, 0.08)
