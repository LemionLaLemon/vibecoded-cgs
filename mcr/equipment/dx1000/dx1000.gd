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
@export var card_lines: PackedStringArray = PackedStringArray():
	set(v):
		card_lines = v
		_refresh()

var _screen: Control
var _card: Control
var _logo: Control


func _ready() -> void:
	_screen = ViewportFace.attach(self, "Screen", "ScreenView", Vector2i(560, 420), _draw_screen, 0.9)
	_card = ViewportFace.attach(self, "LabelCard", "CardView", Vector2i(310, 110), _draw_card)
	_logo = ViewportFace.attach(self, "Logo", "LogoView", Vector2i(240, 40), _draw_logo)
	ViewportFace.tag_pick_body(self, tag, "screen")
	_refresh()


func _refresh() -> void:
	ViewportFace.refresh(_screen)
	ViewportFace.refresh(_card)


func set_value(i: int, v: float) -> void:
	if i >= 0 and i < values.size():
		values[i] = v
		ViewportFace.refresh(_screen)


func _draw_screen() -> void:
	var c: Control = _screen
	var f: Font = ThemeDB.fallback_font
	var sz: Vector2 = c.size
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.95, 0.96, 0.97))
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(sz.x, 44)), Color(0.08, 0.12, 0.35))
	c.draw_string(f, Vector2(8, 19), group_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	c.draw_string(f, Vector2(8, 38), "05/01/2026 08:39:16", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	c.draw_rect(Rect2(Vector2(210, 8), Vector2(28, 28)), Color(0.85, 0.15, 0.15))
	c.draw_rect(Rect2(Vector2(250, 12), Vector2(60, 22)), Color(0.75, 0.78, 0.85))
	var n: int = maxi(channels.size(), 1)
	var row_h: float = (sz.y - 44.0) / n
	for i: int in range(channels.size()):
		var y0: float = 44.0 + i * row_h
		if i > 0:
			c.draw_line(Vector2(0, y0), Vector2(sz.x, y0), Color(0.1, 0.1, 0.1), 2.0)
		c.draw_string(f, Vector2(10, y0 + 26), channels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE_NAME, Color(0.1, 0.1, 0.1))
		var unit: String = units[i] if i < units.size() else ""
		c.draw_string(f, Vector2(sz.x - 34, y0 + 26), unit, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE_NAME, Color(0.1, 0.1, 0.1))
		var v: float = values[i] if i < values.size() else 0.0
		var txt: String = ("%." + str(decimals) + "f") % v
		var fs: int = int(minf(FONT_SIZE_VALUE, row_h * 0.62))
		var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		c.draw_string(f, Vector2(sz.x - 40 - w, y0 + row_h * 0.86), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.1, 0.35, 0.85))


func _draw_card() -> void:
	var c: Control = _card
	var f: Font = ThemeDB.fallback_font
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.93, 0.93, 0.91))
	var marks: Array[Color] = [Color(0.85, 0.15, 0.1), Color(0.2, 0.3, 0.8), Color(0.2, 0.3, 0.8), Color(0.85, 0.15, 0.1)]
	for i: int in range(4):
		var y: float = i * c.size.y / 4.0
		c.draw_line(Vector2(0, y), Vector2(c.size.x, y), Color(0.2, 0.2, 0.2), 1.5)
		c.draw_rect(Rect2(Vector2(4, y + 9), Vector2(8, 8)), marks[i])
		if i < card_lines.size():
			var w: float = f.get_string_size(card_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			c.draw_string(f, Vector2(c.size.x * 0.55 - w * 0.5, y + 22), card_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.1, 0.1, 0.1))


func _draw_logo() -> void:
	var c: Control = _logo
	var f: Font = ThemeDB.fallback_font
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.23, 0.24, 0.255))
	c.draw_string(f, Vector2(4, 30), "YOKOGAWA", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.9, 0.9, 0.9))
	var x: float = 4 + f.get_string_size("YOKOGAWA ", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	c.draw_colored_polygon(PackedVector2Array([Vector2(x, 21), Vector2(x + 9, 12), Vector2(x + 18, 21), Vector2(x + 9, 30)]), Color(0.9, 0.9, 0.9))
