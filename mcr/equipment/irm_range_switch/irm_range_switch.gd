@tool
class_name IrmRangeSwitch
extends Node3D
## GE IRM range switch (irm_range_switch.blend): aluminium plate, numbered dial, bar knob (Knob rotates).

const POSITIONS: int = 10
const SWEEP_DEG: float = 225.0

@export var tag: String = ""
@export_multiline var description: String = ""
@export_range(1, 10) var range_position: int = 6:
	set(v):
		range_position = clampi(v, 1, POSITIONS)
		_apply()
@export_enum("red", "black") var knob_colour: String = "red":
	set(v):
		knob_colour = v
		_apply()

var _dial: Control


func _ready() -> void:
	_dial = ViewportFace.attach(self, "Dial", "DialView", Vector2i(300, 320), _draw_dial)
	var dm: MeshInstance3D = get_node_or_null("Dial")
	if dm != null and dm.get_surface_override_material(0) is StandardMaterial3D:
		var mat: StandardMaterial3D = dm.get_surface_override_material(0)
		mat.metallic = 0.7       # printed straight on the brushed aluminium plate
		mat.roughness = 0.38
	ViewportFace.tag_pick_body(self, tag, "switch")
	Lens.legend(self, "RANGE SWITCH", Vector3(0, -0.012, 0.0045), 0.07, 26, 0.00018, Color(0.2, 0.2, 0.2))
	var ge: Label3D = Label3D.new()
	ge.text = "GENERAL  ELECTRIC"
	ge.font_size = 18
	ge.pixel_size = 0.00016
	ge.modulate = Color(0.25, 0.25, 0.25)
	ge.outline_size = 0
	ge.position = Vector3(0, -0.075, 0.0045)
	add_child(ge)
	_apply()


func angle_for(pos: int) -> float:
	return -SWEEP_DEG * 0.5 + SWEEP_DEG * float(pos - 1) / float(POSITIONS - 1)


func _apply() -> void:
	var k: MeshInstance3D = get_node_or_null("Knob")
	if k == null:
		return
	k.rotation.z = -deg_to_rad(angle_for(range_position))
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.1, 0.08) if knob_colour == "red" else Color(0.06, 0.06, 0.06)
	m.roughness = 0.3
	for i: int in range(k.get_surface_override_material_count()):
		k.set_surface_override_material(i, m)


func _draw_dial() -> void:
	var c: Control = _dial
	var f: Font = ThemeDB.fallback_font
	# numbers printed straight on the brushed aluminium (photo 08-34-28): background = plate colour
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.72, 0.74, 0.75))
	# knob centre sits 25 mm above the face bottom edge (face spans y 0.005..0.0835 m, 300 x 320 px)
	var centre: Vector2 = Vector2(c.size.x * 0.5, c.size.y * (1.0 - (0.030 - 0.005) / 0.0785))
	for p: int in range(1, POSITIONS + 1):
		var a: float = deg_to_rad(angle_for(p) - 90.0)
		var dir: Vector2 = Vector2(cos(a), sin(a))
		c.draw_line(centre + dir * 92, centre + dir * 108, Color(0.15, 0.15, 0.15), 3.0)
		var txt: String = str(p)
		var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		c.draw_string(f, centre + dir * 130 - Vector2(w * 0.5, -10), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.15, 0.15, 0.15))
