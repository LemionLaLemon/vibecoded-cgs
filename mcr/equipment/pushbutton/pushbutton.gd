@tool
class_name Pushbutton
extends Node3D
## GE CR104P pushbutton (pushbutton.blend). Button colour per instance; press() pushes it in.

@export var tag: String = ""
@export_multiline var description: String = ""
@export_enum("black", "red", "green", "grey") var colour: String = "black":
	set(v):
		colour = v
		_apply()

const COLOURS: Dictionary = {"black": Color(0.07, 0.07, 0.07), "red": Color(0.7, 0.08, 0.06),
	"green": Color(0.1, 0.5, 0.2), "grey": Color(0.55, 0.56, 0.56)}


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "pushbutton")
	_apply()


func _apply() -> void:
	var b: MeshInstance3D = get_node_or_null("Button")
	if b == null:
		return
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = COLOURS.get(colour, Color.BLACK)
	m.roughness = 0.35
	b.set_surface_override_material(0, m)


func press() -> void:
	var b: Node3D = get_node_or_null("Button")
	if b == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(b, "position:z", b.position.z - 0.004, 0.05)
	tw.tween_property(b, "position:z", b.position.z, 0.08)
