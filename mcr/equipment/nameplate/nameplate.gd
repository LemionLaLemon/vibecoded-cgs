@tool
class_name Nameplate
extends Node3D
## Engraved nameplate: off-white laminate plate with black text (e.g. "SRM-LCRM-600A", "REACTOR SCRAM
## LOGIC A1"), as on every board in the photos. Size and text per instance.

@export var text: String = "NAMEPLATE":
	set(v):
		text = v
		_build()
@export var size: Vector2 = Vector2(0.075, 0.022):
	set(v):
		size = v
		_build()
@export var font_px: int = 30:
	set(v):
		font_px = v
		_build()
@export var plate_colour: Color = Color(0.93, 0.93, 0.9):
	set(v):
		plate_colour = v
		_build()


func _ready() -> void:
	_build()


func _build() -> void:
	var mi: MeshInstance3D = get_node_or_null("Plate")
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Plate"
		add_child(mi)
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.0016)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = plate_colour
	m.roughness = 0.55
	bm.material = m
	mi.mesh = bm
	mi.position = Vector3(0, 0, 0.0008)
	var max_chars: int = maxi(6, int(size.x / 0.0055))
	Lens.legend(self, text, Vector3(0, 0, 0.0018), size.x * 0.92, font_px, 0.00017, Color(0.05, 0.05, 0.05), max_chars)
