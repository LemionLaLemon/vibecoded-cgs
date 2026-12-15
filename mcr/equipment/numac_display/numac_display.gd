@tool
class_name NumacDisplay
extends Node3D
## NUMAC operator display (APRM-MON-ODA / RBM-MON-ODA) on P603. Model: numac_display.blend.
## Title strip and screen are drawn in SubViewports: amber text and bar graphs on black, as on the photo.

@export var tag: String = ""
@export_multiline var description: String = ""
@export var title: String = "AVERAGE POWER RANGE MONITOR":
	set(v):
		title = v
		_refresh()
## "aprm" draws one flux bar with the value; "rbm" draws the rod block bar list.
@export_enum("aprm", "rbm") var mode: String = "aprm":
	set(v):
		mode = v
		_refresh()
@export var channel_name: String = "APRM 1":
	set(v):
		channel_name = v
		_refresh()
@export var value: float = 100.0:
	set(v):
		value = v
		_refresh()
@export var bars: PackedFloat32Array = PackedFloat32Array([0.4, 0.55, 0.62, 0.3, 0.48, 0.35, 0.22]):
	set(v):
		bars = v
		_refresh()

const AMBER: Color = Color(0.95, 0.72, 0.15)
const AMBER_DIM: Color = Color(0.55, 0.42, 0.1)

var _screen: Control
var _title: Control


func _ready() -> void:
	_screen = ViewportFace.attach(self, "Screen", "ScreenView", Vector2i(520, 252), _draw_screen, 1.0)
	_title = ViewportFace.attach(self, "Title", "TitleView", Vector2i(560, 40), _draw_title)
	ViewportFace.tag_pick_body(self, tag, "screen")
	_refresh()


func _refresh() -> void:
	ViewportFace.refresh(_screen)
	ViewportFace.refresh(_title)


func _draw_title() -> void:
	var c: Control = _title
	var f: Font = ThemeDB.fallback_font
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.067, 0.07, 0.078))
	var w: float = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	c.draw_string(f, Vector2((c.size.x - w) * 0.5, 30), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.92, 0.92, 0.92))


func _draw_screen() -> void:
	var c: Control = _screen
	var f: Font = ThemeDB.fallback_font
	var sz: Vector2 = c.size
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.02, 0.02))
	c.draw_string(f, Vector2(10, 18), "ODA 1      " + channel_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER_DIM)
	c.draw_string(f, Vector2(sz.x - 130, 18), "RUN MODE  OPERATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER_DIM)
	c.draw_line(Vector2(8, 24), Vector2(sz.x - 8, 24), AMBER_DIM, 1.0)
	if mode == "aprm":
		c.draw_string(f, Vector2(sz.x * 0.38, 40), "APRM BARGRAPH", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER_DIM)
		c.draw_string(f, Vector2(10, 64), channel_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBER)
		var frac: float = clampf(value / 125.0, 0.0, 1.0)
		c.draw_rect(Rect2(Vector2(10, 78), Vector2(sz.x * 0.62, 22)), AMBER_DIM, false, 1.5)
		c.draw_rect(Rect2(Vector2(10, 78), Vector2(sz.x * 0.62 * frac, 22)), AMBER)
		c.draw_string(f, Vector2(sz.x * 0.74, 98), "%.1f" % value, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, AMBER)
		c.draw_string(f, Vector2(sz.x * 0.74, 120), "FLOW 95.1", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AMBER_DIM)
		c.draw_rect(Rect2(Vector2(10, 170), Vector2(sz.x * 0.5, 8)), AMBER_DIM)
		c.draw_rect(Rect2(Vector2(10, 190), Vector2(sz.x * 0.62, 4)), AMBER_DIM)
	else:
		for i: int in range(bars.size()):
			var y: float = 40 + i * 24
			c.draw_string(f, Vector2(10, y + 12), "LPRM %02d-%02d" % [16 + i * 8, 33 - i * 4], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, AMBER_DIM)
			c.draw_rect(Rect2(Vector2(110, y), Vector2(sz.x * 0.45, 12)), AMBER_DIM, false, 1.0)
			c.draw_rect(Rect2(Vector2(110, y), Vector2(sz.x * 0.45 * bars[i], 12)), AMBER)
			c.draw_string(f, Vector2(sz.x * 0.72, y + 12), "%.1f" % (bars[i] * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AMBER)
		c.draw_string(f, Vector2(sz.x * 0.72, sz.y - 40), "%.1f" % value, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, AMBER)
	var keys: Array[String] = ["MODE", "STATUS", "DISPLAY OFF", "ESC"]
	for k: int in range(4):
		c.draw_string(f, Vector2(30 + k * sz.x / 4.0, sz.y - 8), keys[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, AMBER_DIM)
