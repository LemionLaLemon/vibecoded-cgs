@tool
class_name EdgewiseMeter
extends Node3D
## GE type 180 vertical edgewise meter (P603 SRM LEVEL/PERIOD style). Model: edgewise_meter.blend.
## The scale and the unit strip are drawn into SubViewports and shown on the Scale and UnitStrip
## meshes, which are bands of the meter's curved front (an arc about X, radius 135 mm). The Pointer
## swings about its origin, the pivot behind the meter. value is in engineering units.

const POINTER_A0: float = -0.45694   # pointer elevation at the bottom / top of the drawn scale, radians
const POINTER_A1: float = 0.44825    # (printed by tools/blender/equipment/edgewise_meter.py)
const SCALE_PX: Vector2i = Vector2i(128, 820)
const UNIT_PX: Vector2i = Vector2i(58, 820)

@export var tag: String = ""
@export_multiline var description: String = ""
@export var min_value: float = 0.0:
	set(v):
		min_value = v
		_redraw()
@export var max_value: float = 100.0:
	set(v):
		max_value = v
		_redraw()
## Logarithmic scale: min/max are decades (e.g. -1 and 6 for 10^-1 .. 10^6 cps).
@export var log_scale: bool = false:
	set(v):
		log_scale = v
		_redraw()
@export var major_step: float = 20.0:
	set(v):
		major_step = v
		_redraw()
@export var minor_divisions: int = 5:
	set(v):
		minor_divisions = v
		_redraw()
@export var unit_text: String = "PERCENT":
	set(v):
		unit_text = v
		_redraw()
## Coloured bands beside the ticks: each entry is Vector3(from, to, palette index 0=red 1=yellow 2=green).
@export var bands: Array[Vector3] = []:
	set(v):
		bands = v
		_redraw()
@export var value: float = 0.0:
	set(v):
		value = v
		_move_pointer()

const BAND_COLOURS: Array[Color] = [Color(0.8, 0.1, 0.1), Color(0.95, 0.85, 0.2), Color(0.2, 0.7, 0.4)]

var _scale_vp: SubViewport
var _unit_vp: SubViewport
var _scale_canvas: Control
var _unit_canvas: Control


func _ready() -> void:
	_scale_vp = _make_viewport("ScaleView", SCALE_PX)
	_unit_vp = _make_viewport("UnitView", UNIT_PX)
	_scale_canvas = _scale_vp.get_child(0)
	_unit_canvas = _unit_vp.get_child(0)
	_scale_canvas.draw.connect(_draw_scale)
	_unit_canvas.draw.connect(_draw_unit)
	_apply_texture($Scale, _scale_vp)
	_apply_texture($UnitStrip, _unit_vp)
	ViewportFace.tag_pick_body(self, tag, "meter")
	_redraw()
	_move_pointer()


func _make_viewport(vp_name: String, size: Vector2i) -> SubViewport:
	var vp: SubViewport = get_node_or_null(vp_name)
	if vp == null:
		vp = SubViewport.new()
		vp.name = vp_name
		add_child(vp)
		var c: Control = Control.new()
		vp.add_child(c)
	vp.size = size
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas: Control = vp.get_child(0)
	canvas.size = Vector2(size)
	return vp


func _apply_texture(mi: MeshInstance3D, vp: SubViewport) -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.roughness = 0.45
	mi.set_surface_override_material(0, m)


func _redraw() -> void:
	if _scale_canvas == null:
		return
	_scale_canvas.queue_redraw()
	_unit_canvas.queue_redraw()
	_scale_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_unit_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Fraction 0..1 of scale travel for a value.
func fraction(v: float) -> float:
	if log_scale:
		var lv: float = log(maxf(v, 1e-30)) / log(10.0)
		return clampf((lv - min_value) / (max_value - min_value), 0.0, 1.0)
	return clampf((v - min_value) / (max_value - min_value), 0.0, 1.0)


func _move_pointer() -> void:
	var p: Node3D = get_node_or_null("Pointer")
	if p == null:
		return
	# rotating by -a about X lifts the pointer to elevation a on the arc
	p.rotation.x = -lerpf(POINTER_A0, POINTER_A1, fraction(value))


## Scale y (pixels) for fraction f; the drawn scale spans the pointer travel.
func _y_of(f: float) -> float:
	var top: float = SCALE_PX.y * 0.045
	var bot: float = SCALE_PX.y * (1.0 - 0.045)
	return lerpf(bot, top, f)


func _draw_scale() -> void:
	var c: Control = _scale_canvas
	var font: Font = ThemeDB.fallback_font
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(SCALE_PX)), Color(0.95, 0.95, 0.92))
	var w: float = SCALE_PX.x
	for b: Vector3 in bands:
		var y0: float = _y_of(_frac_of_scale(b.x))
		var y1: float = _y_of(_frac_of_scale(b.y))
		c.draw_rect(Rect2(Vector2(w * 0.56, y1), Vector2(w * 0.26, y0 - y1)), BAND_COLOURS[clampi(int(b.z), 0, 2)])
	if log_scale:
		var d0: int = int(floor(min_value))
		var d1: int = int(ceil(max_value))
		for d: int in range(d0, d1 + 1):
			var f: float = (d - min_value) / (max_value - min_value)
			if f >= -0.001 and f <= 1.001:
				var y: float = _y_of(f)
				c.draw_line(Vector2(w * 0.60, y), Vector2(w, y), Color.BLACK, 3.5)
				_bold(c, font, Vector2(w * 0.03, y + 15), "10", 42)
				_bold(c, font, Vector2(w * 0.40, y - 7), str(d), 22)
			if d < d1:
				for k: int in range(2, 10):
					var fk: float = (d + log(k) / log(10.0) - min_value) / (max_value - min_value)
					if fk > 0.0 and fk < 1.0:
						c.draw_line(Vector2(w * (0.82 if k != 5 else 0.72), _y_of(fk)), Vector2(w, _y_of(fk)), Color.BLACK, 2.0)
	else:
		var n_major: int = int(round((max_value - min_value) / major_step))
		for i: int in range(n_major + 1):
			var v: float = min_value + i * major_step
			var y: float = _y_of(_frac_of_scale(v))
			c.draw_line(Vector2(w * 0.60, y), Vector2(w, y), Color.BLACK, 3.5)
			var txt: String = str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v
			_bold(c, font, Vector2(w * 0.03, y + 14), txt, 38)
			if i < n_major:
				for k: int in range(1, minor_divisions):
					var ym: float = _y_of(_frac_of_scale(v + major_step * k / minor_divisions))
					c.draw_line(Vector2(w * 0.82, ym), Vector2(w, ym), Color.BLACK, 2.0)


## Engraved numerals: the fallback font drawn twice, offset by a pixel, reads as the meters' bold face.
func _bold(c: Control, font: Font, at: Vector2, txt: String, size: int) -> void:
	c.draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.BLACK)
	c.draw_string(font, at + Vector2(1.2, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.BLACK)


func _frac_of_scale(v: float) -> float:
	return clampf((v - min_value) / (max_value - min_value), 0.0, 1.0)


func _draw_unit() -> void:
	var c: Control = _unit_canvas
	var font: Font = ThemeDB.fallback_font
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(UNIT_PX)), Color(0.95, 0.95, 0.92))
	# Letters stacked top to bottom, as printed on the meters.
	var letters: String = unit_text
	var n: int = maxi(letters.length(), 1)
	var step: float = minf(44.0, UNIT_PX.y * 0.8 / n)
	var y: float = UNIT_PX.y * 0.5 - step * n * 0.5 + step * 0.8
	for ch: String in letters:
		var cw: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		_bold(c, font, Vector2(UNIT_PX.x * 0.5 - cw * 0.5, y), ch, 30)
		y += step
