@tool
class_name IndicatorBlock
extends Node3D
## Block of small square backlit indicators (indicator_block_<C>x<R>.blend from
## tools/blender/equipment/indicator_block.py). Legends and lit state per window, row-major.

@export var tag: String = ""
@export var cols: int = 2:
	set(v):
		cols = v
		_build()
@export var rows: int = 3:
	set(v):
		rows = v
		_build()
@export var legends: PackedStringArray = PackedStringArray():
	set(v):
		legends = v
		_build()
@export_enum("white", "cream", "yellow", "amber", "green", "red") var colour: String = "white":
	set(v):
		colour = v
		_build()
## Indices of lit windows.
@export var lit: PackedInt32Array = PackedInt32Array():
	set(v):
		lit = v
		_build()

const PITCH: float = 0.022


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_inside_tree():
		return
	var old: Node = get_node_or_null("Model")
	if old != null:
		remove_child(old)
		old.free()
	var path: String = "res://mcr/equipment/indicator_block/indicator_block_%dx%d.blend" % [cols, rows]
	if not ResourceLoader.exists(path):
		push_warning("no indicator block model %dx%d; add it to tools/blender/equipment/indicator_block.py" % [cols, rows])
		return
	var m: Node3D = (load(path) as PackedScene).instantiate()
	m.name = "Model"
	add_child(m)
	for i: int in range(cols * rows):
		var lens: MeshInstance3D = m.find_child("Lens_%d" % i, true, false) as MeshInstance3D
		Lens.apply(lens, colour, lit.has(i), 0.9)
		if i < legends.size() and legends[i] != "":
			var c: int = i % cols
			var r: int = i / cols
			var holder: Node3D = Node3D.new()
			holder.position = Vector3((c - (cols - 1) * 0.5) * PITCH, ((rows - 1) * 0.5 - r) * PITCH, 0.0137)
			m.add_child(holder)
			Lens.legend(holder, legends[i], Vector3.ZERO, 0.016, 22, 0.00009, Color(0.06, 0.06, 0.06), 6)
