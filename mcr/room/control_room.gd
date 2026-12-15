class_name ControlRoomShell
extends Node3D
## Control room shell with panel population (plan Phase 4 shell, Phase 5 panels). Boxes are placeholder
## geometry. Components come from mcr/panels/panel_data.gd and are laid out in a grid on each panel face.
## Panel positions are placeholders (FSAR does not give room coordinates).

const PANEL_LAYOUT: Dictionary = {
	"H13-P601": {"pos": Vector3(-2.0, 0.0, 0.0), "size": Vector3(2.4, 1.0, 1.0)},
	"H13-P602": {"pos": Vector3(0.0, 0.0, 0.0), "size": Vector3(2.4, 1.0, 1.0)},
	"H13-P603": {"pos": Vector3(2.0, 0.0, 0.0), "size": Vector3(2.4, 1.0, 1.0)},
	"H13-P800": {"pos": Vector3(0.0, 0.0, -4.0), "size": Vector3(4.0, 2.4, 0.5)},
	"H13-P835": {"pos": Vector3(-5.0, 0.0, 1.5), "size": Vector3(3.0, 2.4, 0.5)},
	# Photo-only groups (panel IDs not seen): placed on a separate wall, placeholder position.
	"UNASSIGNED-TURBINE-BOP": {"pos": Vector3(5.0, 0.0, -4.0), "size": Vector3(4.0, 2.4, 0.5)},
	"UNASSIGNED-RADIATION-MONITORS": {"pos": Vector3(-7.0, 0.0, -4.0), "size": Vector3(3.0, 2.4, 0.5)},
	"UNASSIGNED-RWCU-DRAIN-LEAKAGE": {"pos": Vector3(-7.0, 0.0, 2.5), "size": Vector3(2.4, 2.0, 0.5)},
	"UNASSIGNED-PPC-OPS": {"pos": Vector3(5.0, 0.0, 2.5), "size": Vector3(2.4, 1.0, 1.0)},
}

const KIND_COLOUR: Dictionary = {
	"meter": Color(0.85, 0.85, 0.85), "switch": Color(0.1, 0.1, 0.1), "lamp": Color(0.2, 0.8, 0.3),
	"pushbutton": Color(0.9, 0.9, 0.9), "annunciator": Color(0.9, 0.7, 0.2), "recorder": Color(0.6, 0.6, 0.7),
	"rod_matrix": Color(0.3, 0.3, 0.4), "screen": Color(0.2, 0.4, 0.9), "key_switch": Color(0.7, 0.2, 0.2),
}

const GRID_COLS: int = 8
const SHORT_TAG_CHARS: int = 14


## Label text for a tag, truncated to max_chars with an ellipsis. Full text is kept in metadata.
static func short_tag(tag: String, max_chars: int) -> String:
	if tag.length() <= max_chars:
		return tag
	return tag.substr(0, max_chars - 1) + "~"


func _ready() -> void:
	build()


func build() -> void:
	for child: Node in get_children():
		child.queue_free()
	_build_room()
	for panel: Dictionary in PanelData.PANELS:
		var layout: Dictionary = PANEL_LAYOUT.get(panel["id"], {})
		if layout.is_empty():
			continue
		_build_panel(panel, layout)


## Floor, back wall, ceiling and light fittings. Dimensions are placeholders (room size not from FSAR).
func _build_room() -> void:
	_box("Floor", Vector3(0.0, -0.05, -2.0), Vector3(24.0, 0.1, 20.0), Color(0.35, 0.35, 0.38))
	# Floor collision so the first-person player can stand on it.
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "FloorCollision"
	floor_body.position = Vector3(0.0, -0.05, -2.0)
	var floor_shape: CollisionShape3D = CollisionShape3D.new()
	var floor_box: BoxShape3D = BoxShape3D.new()
	floor_box.size = Vector3(24.0, 0.1, 20.0)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	_box("Ceiling", Vector3(0.0, 3.2, -2.0), Vector3(24.0, 0.1, 20.0), Color(0.92, 0.92, 0.9))
	_box("BackWall", Vector3(0.0, 1.6, -8.0), Vector3(24.0, 3.2, 0.1), Color(0.55, 0.62, 0.6))
	for i: int in range(-1, 2):
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = Vector3(float(i) * 3.5, 3.0, -1.0)
		lamp.omni_range = 9.0
		lamp.light_energy = 0.5
		lamp.name = "RoomLight_%d" % (i + 1)
		add_child(lamp)


func _box(node_name: String, pos: Vector3, size: Vector3, colour: Color) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = pos
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = colour
	m.material_override = mat
	m.name = node_name
	add_child(m)


func _build_panel(panel: Dictionary, layout: Dictionary) -> void:
	var size: Vector3 = layout["size"]
	var base: Vector3 = layout["pos"]
	var body: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	body.mesh = mesh
	body.position = base + Vector3(0.0, size.y * 0.5, 0.0)
	body.name = String(panel["id"]).replace("-", "_")
	add_child(body)

	var title: Label3D = Label3D.new()
	title.text = String(panel["id"])
	title.font_size = 32
	title.pixel_size = 0.004
	title.position = base + Vector3(0.0, size.y + 0.12, size.z * 0.5 + 0.02)
	title.name = "Title_%s" % String(panel["id"]).replace("-", "_")
	add_child(title)

	var comps: Array = panel["components"]
	var rows: int = int(ceil(float(comps.size()) / float(GRID_COLS)))
	var cell_w: float = size.x / float(GRID_COLS)
	var cell_h: float = size.y / float(maxi(rows, 1))
	for i: int in range(comps.size()):
		var c: Dictionary = comps[i]
		var col: int = i % GRID_COLS
		var row: int = i / GRID_COLS
		var x: float = base.x - size.x * 0.5 + cell_w * (col + 0.5)
		var y: float = base.y + size.y - cell_h * (row + 0.5)
		var z: float = base.z + size.z * 0.5 + 0.02
		var pick_body: StaticBody3D = StaticBody3D.new()
		pick_body.position = Vector3(x, y, z)
		pick_body.name = "%s_%d" % [String(c["tag"]).replace(" ", "_").replace("/", "_"), i]
		pick_body.set_meta("tag", c["tag"])
		pick_body.set_meta("kind", c["kind"])
		pick_body.set_meta("panel", panel["id"])
		var block: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(cell_w * 0.6, cell_h * 0.6, 0.04)
		block.mesh = bm
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = KIND_COLOUR.get(c["kind"], Color.WHITE)
		block.material_override = mat
		pick_body.add_child(block)
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = bm.size
		shape.shape = box
		pick_body.add_child(shape)
		add_child(pick_body)
		var label: Label3D = Label3D.new()
		label.text = short_tag(c["tag"], SHORT_TAG_CHARS)
		label.font_size = 24
		label.pixel_size = 0.0035
		label.position = Vector3(x, y - cell_h * 0.42, z + 0.01)
		add_child(label)


func panel_ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for panel: Dictionary in PanelData.PANELS:
		if PANEL_LAYOUT.has(panel["id"]) and not String(panel["id"]).begins_with("UNASSIGNED-"):
			out.append(panel["id"])
	return out
