@tool
class_name SbmSwitch
extends ControlSwitch
## GE SBM breaker control switch with pistol grip (sbm_switch.blend). Legends engraved white on the
## escutcheon; the target flag shows green after a trip and red after a close.

@export var legend_top: String = "BREAKER CONTROL":
	set(v):
		legend_top = v
		_legends()
@export var legend_left: String = "TRIP":
	set(v):
		legend_left = v
		_legends()
@export var legend_right: String = "CLOSE":
	set(v):
		legend_right = v
		_legends()
@export var flag_red: bool = false:
	set(v):
		flag_red = v
		_flag()


func _init() -> void:
	positions = PackedStringArray(["TRIP", "NORMAL", "CLOSE"])
	angles_deg = PackedFloat32Array([45.0, 0.0, -45.0])


func _ready() -> void:
	super._ready()
	_legends()
	_flag()


func _label(n: String, text: String, pos: Vector3, rot_deg: float, px: int) -> void:
	var l: Label3D = get_node_or_null(n)
	if l == null:
		l = Label3D.new()
		l.name = n
		add_child(l)
	l.text = text
	l.font_size = px
	l.pixel_size = 0.00011
	l.outline_size = 0
	l.modulate = Color(0.93, 0.93, 0.9)
	l.position = pos
	l.rotation.z = deg_to_rad(rot_deg)


func _legends() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return
	_label("LegendTop", legend_top, Vector3(0, 0.0303, 0.0064), 0.0, 36)
	_label("LegendLeft", legend_left, Vector3(-0.019, 0.004, 0.0064), 62.0, 44)
	_label("LegendRight", legend_right, Vector3(0.019, 0.004, 0.0064), -62.0, 44)


func _flag() -> void:
	var f: MeshInstance3D = get_node_or_null("Flag")
	if f != null:
		Lens.apply(f, "red" if flag_red else "green", true, 0.6)
