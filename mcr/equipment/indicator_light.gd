@tool
class_name IndicatorLight
extends Node3D
## Base for pilot lights: recolours the model's "Lens" part, lit or dark.

@export var tag: String = ""
@export_multiline var description: String = ""
@export_enum("red", "green", "white", "amber", "blue", "yellow") var colour: String = "red":
	set(v):
		colour = v
		_apply()
@export var lit: bool = false:
	set(v):
		lit = v
		_apply()


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "lamp")
	_apply()


func _apply() -> void:
	Lens.apply(get_node_or_null("Lens"), colour, lit, 0.9)
