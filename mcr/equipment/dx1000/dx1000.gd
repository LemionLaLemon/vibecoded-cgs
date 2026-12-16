@tool
class_name DX1000
extends Node3D
## Yokogawa DX1000 paperless recorder in digital-display mode (P603 APRM/RBM/IRM readouts).
## Model: dx1000.blend. The screen shows one row per channel: name at top left, unit at top right,
## value in large blue digits; a dark-blue status bar runs along the top as on the photos.

const FONT_SIZE_NAME: int = 22
const FONT_SIZE_VALUE: int = 96

@export var tag: String = ""
@export_multiline var description: String = ""
@export var group_name: String = "GROUP 1":
	set(v):
		group_name = v
		_refresh()
@export var channels: PackedStringArray = PackedStringArray(["CH 1", "CH 2"]):
	set(v):
		channels = v
		_refresh()
@export var units: PackedStringArray = PackedStringArray(["%", "%"]):
	set(v):
		units = v
		_refresh()
@export var values: PackedFloat32Array = PackedFloat32Array([0.0, 0.0]):
	set(v):
		values = v
		_refresh()
@export var decimals: int = 1:
	set(v):
		decimals = v
		_refresh()
## Channel names printed on the label card under the screen (up to four).
## Trend screen (pens scrolling down a grid, as on the SRM recorders in photo 08-34-31) instead of digits.
@export var trend: bool = false:
	set(v):
		trend = v
		if _screen != null:
			ViewportFace.refresh(_screen)
@export var card_lines: PackedStringArray = PackedStringArray():
	set(v):
		card_lines = v
		_refresh()

var _screen: Control
var _card: Control
var _logo: Control


func _ready() -> void:
	_screen = ViewportFace.attach(self, "Screen", "ScreenView", Vector2i(640, 510), _draw_screen, 0.4)
	_card = ViewportFace.attach(self, "LabelCard", "CardView", Vector2i(400, 104), _draw_card)
	_logo = ViewportFace.attach(self, "Logo", "LogoView", Vector2i(320, 56), _draw_logo)
	ViewportFace.tag_pick_body(self, tag, "screen")
	var k: Label3D = get_node_or_null("KeypadLegend")
	if k == null:
		k = Label3D.new()
		k.name = "KeypadLegend"
		add_child(k)
	k.text = "DISP/\nENTER"
	k.font_size = 20
	k.pixel_size = 0.000085
	k.outline_size = 0
	k.modulate = Color(0.92, 0.92, 0.92)
	k.position = Vector3(0.047, -0.050, 0.0175)
	_refresh()


func _refresh() -> void:
	ViewportFace.refresh(_screen)
	ViewportFace.refresh(_card)


func set_value(i: int, v: float) -> void:
	if i >= 0 and i < values.size():
		values[i] = v
		ViewportFace.refresh(_screen)


static func _bold(px: int) -> Font:
	var fv: FontVariation = FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.25
	return fv


## Screen layout from the DX1000 photo and the P603 units: two-line status bar on dark navy (group and
## date/time, memory icon, DISP tag, time-remaining box, function icons on the right), then one digital
## row per channel (tag top-left, unit top-right, large right-aligned blue value) on white.
func _draw_screen() -> void:
	var c: Control = _screen
	var f: Font = ThemeDB.fallback_font
	var fb: Font = _bold(0)
	var sz: Vector2 = c.size
	var bar: float = sz.y * 0.125
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.97, 0.97, 0.97))
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(sz.x, bar)), Color(0.05, 0.09, 0.30))
	c.draw_string(f, Vector2(8, bar * 0.42), group_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	c.draw_string(f, Vector2(8, bar * 0.88), "2026/05/01 08:39:16", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	# memory (drum) icon, DISP tag, time-remaining box
	var x0: float = sz.x * 0.38
	c.draw_rect(Rect2(Vector2(x0, 6), Vector2(bar - 12, bar - 12)), Color(0.15, 0.6, 0.65))
	c.draw_rect(Rect2(Vector2(x0 + 9, 12), Vector2(bar - 30, bar - 26)), Color(0.9, 0.95, 0.95), false, 3.0)
	c.draw_string(f, Vector2(x0 + bar, bar * 0.62), "DISP", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	var tb: Rect2 = Rect2(Vector2(sz.x * 0.535, 12), Vector2(sz.x * 0.17, bar - 24))
	c.draw_rect(tb, Color(0.92, 0.94, 0.97))
	c.draw_rect(tb, Color(0.3, 0.35, 0.5), false, 2.0)
	c.draw_string(f, tb.position + Vector2(8, tb.size.y * 0.78), "11h:49min", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.05, 0.05, 0.1))
	for k: int in range(3):
		var ib: Rect2 = Rect2(Vector2(sz.x * (0.725 + k * 0.075), 8), Vector2(sz.x * 0.06, bar - 16))
		c.draw_rect(ib, Color(0.92, 0.94, 0.97), false, 2.5)
	c.draw_rect(Rect2(Vector2(sz.x * 0.95, 6), Vector2(sz.x * 0.045, bar - 12)), Color(0.85, 0.12, 0.12))
	if trend:
		_draw_trend(c, Rect2(Vector2(0, bar), Vector2(sz.x, sz.y - bar)))
		return
	var n: int = maxi(channels.size(), 1)
	var row_h: float = (sz.y - bar) / n
	for i: int in range(channels.size()):
		var y0: float = bar + i * row_h
		if i > 0:
			c.draw_line(Vector2(0, y0), Vector2(sz.x, y0), Color(0.08, 0.08, 0.08), 3.0)
		c.draw_string(f, Vector2(10, y0 + 30), channels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.08, 0.08, 0.08))
		var unit: String = units[i] if i < units.size() else ""
		var uw: float = f.get_string_size(unit, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		c.draw_string(f, Vector2(sz.x - 14 - uw, y0 + 30), unit, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.08, 0.08, 0.08))
		var v: float = values[i] if i < values.size() else 0.0
		var txt: String = ("%." + str(decimals) + "f") % v
		var fs: int = int(minf(150.0, row_h * 0.66))
		var w: float = fb.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		c.draw_string(fb, Vector2(sz.x - 30 - w, y0 + row_h * 0.88), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.1, 0.33, 0.86))


func _draw_card() -> void:
	var c: Control = _card
	var f: Font = ThemeDB.fallback_font
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.94, 0.94, 0.92))
	var marks: Array[Color] = [Color(0.85, 0.15, 0.1), Color(0.15, 0.6, 0.25), Color(0.2, 0.3, 0.8), Color(0.55, 0.3, 0.7)]
	for i: int in range(4):
		var y: float = i * c.size.y / 4.0
		if i > 0:
			c.draw_line(Vector2(0, y), Vector2(c.size.x, y), Color(0.25, 0.25, 0.25), 1.5)
		c.draw_rect(Rect2(Vector2(4, y + 5), Vector2(16, 16)), marks[i])
		c.draw_string(f, Vector2(7, y + 19), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		if i < card_lines.size():
			var w: float = f.get_string_size(card_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			c.draw_string(f, Vector2(c.size.x * 0.55 - w * 0.5, y + 20), card_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.1, 0.1, 0.1))


func _draw_logo() -> void:
	var c: Control = _logo
	var f: Font = _bold(0)
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.2, 0.22, 0.24))
	c.draw_string(f, Vector2(2, 44), "YOKOGAWA", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color(0.85, 0.86, 0.86))
	var x: float = 14 + f.get_string_size("YOKOGAWA", HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	c.draw_colored_polygon(PackedVector2Array([Vector2(x, 29), Vector2(x + 15, 14), Vector2(x + 30, 29), Vector2(x + 15, 44)]), Color(0.92, 0.92, 0.92))


## Vertical trend: scale strip on top, grid, and two pens drawn as slowly wandering traces.
func _draw_trend(c: Control, r: Rect2) -> void:
	var f: Font = ThemeDB.fallback_font
	var strip: float = 46.0
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, strip)), Color(0.9, 0.92, 0.95))
	var pens: Array[Color] = [Color(0.85, 0.12, 0.12), Color(0.12, 0.3, 0.85)]
	for i: int in range(mini(channels.size(), 2)):
		c.draw_rect(Rect2(r.position + Vector2(8 + i * r.size.x * 0.5, 8), Vector2(14, 14)), pens[i])
		c.draw_string(f, r.position + Vector2(28 + i * r.size.x * 0.5, 22), channels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.1, 0.1, 0.1))
	var g: Rect2 = Rect2(r.position + Vector2(10, strip + 6), r.size - Vector2(20, strip + 14))
	c.draw_rect(g, Color(0.97, 0.97, 0.97))
	for k: int in range(1, 10):
		var x: float = g.position.x + g.size.x * k / 10.0
		c.draw_line(Vector2(x, g.position.y), Vector2(x, g.end.y), Color(0.75, 0.78, 0.82), 1.0)
	for k: int in range(1, 6):
		var y: float = g.position.y + g.size.y * k / 6.0
		c.draw_line(Vector2(g.position.x, y), Vector2(g.end.x, y), Color(0.75, 0.78, 0.82), 1.0)
	for i: int in range(mini(channels.size(), 2)):
		var pts: PackedVector2Array = PackedVector2Array()
		var base: float = 0.35 + 0.3 * i
		for k: int in range(41):
			var t: float = k / 40.0
			var xw: float = base + 0.04 * sin(t * 9.0 + i * 2.0) + 0.02 * sin(t * 23.0 + i)
			pts.append(Vector2(g.position.x + g.size.x * xw, g.position.y + g.size.y * t))
		c.draw_polyline(pts, pens[i], 3.0)
	c.draw_rect(g, Color(0.3, 0.3, 0.35), false, 2.0)
