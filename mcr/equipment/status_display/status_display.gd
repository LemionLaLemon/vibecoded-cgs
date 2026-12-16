@tool
class_name StatusDisplay
extends Node3D
## Bypass / inoperable status display (status_display.blend): two rows of four frosted windows in silver
## frames on a screwed black plate. colours[i] per window (row-major), lit lists the lit windows.

@export var tag: String = ""
@export var colours: PackedStringArray = PackedStringArray():
	set(v):
		colours = v
		_apply()
@export var lit: PackedInt32Array = PackedInt32Array():
	set(v):
		lit = v
		_apply()
@export var caption: String = "":
	set(v):
		caption = v
		_apply()


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag, "lamp")
	_apply()


func _apply() -> void:
	if not is_inside_tree():
		return
	for i: int in range(8):
		var lens: MeshInstance3D = find_child("Lens_%d" % i, true, false) as MeshInstance3D
		if lens != null:
			Lens.apply(lens, colours[i] if i < colours.size() and colours[i] != "" else "white", lit.has(i), 0.9)
	var l: Label3D = get_node_or_null("CaptionLabel")
	if l == null:
		l = Label3D.new()
		l.name = "CaptionLabel"
		add_child(l)
	l.text = caption
	l.font_size = 22
	l.pixel_size = 0.00010
	l.modulate = Color(0.08, 0.08, 0.08)
	l.outline_size = 0
	l.position = Vector3(0.0, -0.031, 0.0038)
