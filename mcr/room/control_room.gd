class_name ControlRoomShell
extends Node3D
## Procedural control room shell (plan Phase 4, placeholder geometry). Builds a benchboard run and
## vertical panels at FSAR-assigned panel IDs. Geometry is simple boxes; panel IDs are placed
## per docs/reference_index.md and docs/panel_P601.md. Dimensions are placeholders.

const PANELS: Array = [
	{"id": "H13-P601", "kind": "bench", "pos": Vector3(-2.0, 0.0, 0.0), "size": Vector3(2.4, 1.0, 1.0)},
	{"id": "H13-P602", "kind": "bench", "pos": Vector3(0.0, 0.0, 0.0), "size": Vector3(2.4, 1.0, 1.0)},
	{"id": "H13-P603", "kind": "bench", "pos": Vector3(2.0, 0.0, 0.0), "size": Vector3(2.4, 1.0, 1.0)},
	{"id": "H13-P800", "kind": "vertical", "pos": Vector3(0.0, 0.0, -4.0), "size": Vector3(4.0, 2.4, 0.5)},
	{"id": "H13-P835", "kind": "vertical", "pos": Vector3(-5.0, 0.0, 1.5), "size": Vector3(3.0, 2.4, 0.5)},
]


func _ready() -> void:
	build()


func build() -> void:
	for p: Dictionary in PANELS:
		var body: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = p["size"]
		body.mesh = mesh
		body.position = p["pos"] + Vector3(0.0, p["size"].y * 0.5, 0.0)
		body.name = String(p["id"]).replace("-", "_")
		add_child(body)


func panel_ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for p: Dictionary in PANELS:
		out.append(p["id"])
	return out
