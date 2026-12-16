@tool
class_name AnnunciatorBox
extends Node3D
## Annunciator window box (e.g. ANN PANEL P603-A8): flat black box with rows x cols annunciator_tile
## instances at 70 x 55 mm pitch, row numbers on the left border and the panel nameplate on the bottom
## border (photo 08-34-41). Legends fill row by row. The node origin is the centre of the window grid.

const TILE: PackedScene = preload("res://mcr/equipment/annunciator_tile/annunciator_tile.tscn")
const PITCH: Vector2 = Vector2(0.070, 0.055)
const BORDER: float = 0.020
const BORDER_BOTTOM: float = 0.040
const DEPTH: float = 0.028

@export var box_name: String = "ANN PANEL P603-A8":
	set(v):
		box_name = v
		_build()
@export var rows: int = 6:
	set(v):
		rows = v
		_build()
@export var cols: int = 7:
	set(v):
		cols = v
		_build()
@export var legends: PackedStringArray = PackedStringArray():
	set(v):
		legends = v
		_build()


func _ready() -> void:
	_build()


## Outer size of the box (the bottom border is deeper; the box extends that much further down).
func size() -> Vector2:
	return Vector2(cols * PITCH.x + 2 * BORDER, rows * PITCH.y + BORDER + BORDER_BOTTOM)


func tile(i: int) -> AnnunciatorTile:
	return get_node_or_null("Tiles/Tile_%d" % i)


func _build() -> void:
	if not is_inside_tree():
		return
	for n: String in ["Frame", "Tiles", "Nameplate"]:
		var old: Node = get_node_or_null(n)
		if old != null:
			remove_child(old)
			old.free()
	var s: Vector2 = size()
	var frame_path: String = "res://mcr/equipment/annunciator_frame/annunciator_frame_%dx%d.blend" % [rows, cols]
	var frame: Node3D
	if ResourceLoader.exists(frame_path):
		frame = (load(frame_path) as PackedScene).instantiate()
	else:
		push_warning("no modelled annunciator frame %dx%d; add the size to tools/blender/equipment/annunciator_frame.py" % [rows, cols])
		var mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(s.x, s.y, DEPTH)
		mi.mesh = bm
		mi.position = Vector3(0, 0, DEPTH * 0.5)
		frame = mi
	frame.name = "Frame"
	add_child(frame)
	var tiles: Node3D = Node3D.new()
	tiles.name = "Tiles"
	add_child(tiles)
	for r: int in range(rows):
		for c: int in range(cols):
			var i: int = r * cols + c
			var t: AnnunciatorTile = TILE.instantiate()
			t.name = "Tile_%d" % i
			t.position = Vector3((c - (cols - 1) * 0.5) * PITCH.x, ((rows - 1) * 0.5 - r) * PITCH.y, DEPTH - 0.0045)
			if i < legends.size():
				t.legend = legends[i]
			tiles.add_child(t)
	var plate: Node3D = Node3D.new()
	plate.name = "Nameplate"
	add_child(plate)
	var pm: MeshInstance3D = MeshInstance3D.new()
	var pb: BoxMesh = BoxMesh.new()
	pb.size = Vector3(0.085, 0.026, 0.0015)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color(0.93, 0.93, 0.9)
	pb.material = pmat
	pm.mesh = pb
	plate.add_child(pm)
	plate.position = Vector3(0, -rows * PITCH.y * 0.5 - BORDER_BOTTOM * 0.5, DEPTH + 0.0008)
	for r: int in range(rows):
		var num: Label3D = Label3D.new()
		num.text = str(r + 1)
		num.font_size = 32
		num.pixel_size = 0.00028
		num.outline_size = 0
		num.modulate = Color(0.85, 0.85, 0.82)
		num.position = Vector3(-cols * PITCH.x * 0.5 - BORDER * 0.5, ((rows - 1) * 0.5 - r) * PITCH.y, DEPTH + 0.0005)
		plate.add_child(num)
		num.position -= plate.position
	var cut: int = box_name.rfind(" ")
	var plate_text: String = box_name if cut < 0 else box_name.substr(0, cut) + "\n" + box_name.substr(cut + 1)
	Lens.legend(plate, plate_text, Vector3(0, 0, 0.0009), 0.08, 26, 0.00017, Color(0.06, 0.06, 0.06), 30)
