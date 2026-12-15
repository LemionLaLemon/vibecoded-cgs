@tool
class_name CrtMonitor
extends Node3D
## Beige CRT (PPC-CRT-RWM, RMW operators console) on P603. Model: crt_monitor.blend.
## Draws the rod worth minimizer page: a grid of rod positions in orange on black with a red status line.

@export var tag: String = ""
@export_multiline var description: String = ""
## Rod notch positions by core coordinate key "xx-yy"; missing rods draw as "--".
@export var rod_positions: Dictionary = {}:
	set(v):
		rod_positions = v
		ViewportFace.refresh(_screen)
@export var status_line: String = "Latched Sequence: A2   RWM OPERABLE":
	set(v):
		status_line = v
		ViewportFace.refresh(_screen)

const ORANGE: Color = Color(1.0, 0.45, 0.2)
const RED: Color = Color(0.85, 0.12, 0.08)

var _screen: Control


func _ready() -> void:
	_screen = ViewportFace.attach(self, "Screen", "ScreenView", Vector2i(560, 420), _draw_screen, 1.1)
	ViewportFace.tag_pick_body(self, tag, "screen")


func _draw_screen() -> void:
	var c: Control = _screen
	var f: Font = ThemeDB.fallback_font
	var sz: Vector2 = c.size
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.02, 0.02))
	var cols: Array[int] = [2, 6, 10, 14, 18, 22, 26, 30, 34, 38, 42, 46, 50, 54, 58]
	var x0: float = 50.0
	var dx: float = (sz.x - 90.0) / cols.size()
	for i: int in range(cols.size()):
		c.draw_string(f, Vector2(x0 + i * dx, 20), "%02d" % cols[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ORANGE)
	var rows: Array[int] = [59, 55, 51, 47, 43, 39, 35, 31, 27, 23, 19, 15, 11, 7, 3]
	var dy: float = (sz.y - 120.0) / rows.size()
	for j: int in range(rows.size()):
		var y: float = 40 + j * dy
		c.draw_string(f, Vector2(10, y), "%02d" % rows[j], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ORANGE)
		c.draw_string(f, Vector2(sz.x - 34, y), "%02d" % rows[j], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ORANGE)
		for i: int in range(cols.size()):
			var ci: float = i - 7.0
			var cj: float = j - 7.0
			if ci * ci + cj * cj > 56.0:
				continue
			var key: String = "%02d-%02d" % [cols[i], rows[j]]
			var txt: String = "%02d" % int(rod_positions[key]) if rod_positions.has(key) else "**"
			c.draw_string(f, Vector2(x0 + i * dx, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ORANGE)
	c.draw_string(f, Vector2(20, sz.y - 54), "NORMAL      Rbork/Lbks     1 INSERT Errors     0 WITHDRAW Errors", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ORANGE)
	c.draw_rect(Rect2(Vector2(0, sz.y - 22), Vector2(sz.x, 18)), RED)
	c.draw_string(f, Vector2(8, sz.y - 8), status_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.85, 0.8))
