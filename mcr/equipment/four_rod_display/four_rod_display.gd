@tool
class_name FourRodDisplay
extends Node3D
## Four rod display on P603: 2 x 4 seven-segment modules (rod position digits). Model: four_rod_display.blend.

@export var tag: String = "FOUR ROD DISPLAY"
@export_multiline var description: String = ""
## Eight digits, top row then bottom row; -1 blanks a module.
@export var digits: PackedInt32Array = PackedInt32Array([4, 8, 4, 8, 4, 8, 4, 8]):
	set(v):
		digits = v
		ViewportFace.refresh(_face)
## Which modules are lit (brighter); others show unlit segments as on the photo.
@export var lit: PackedInt32Array = PackedInt32Array([0, 1, 0, 1, 0, 1, 0, 1]):
	set(v):
		lit = v
		ViewportFace.refresh(_face)

const SEGS: Dictionary = {
	0: "abcdef", 1: "bc", 2: "abdeg", 3: "abcdg", 4: "bcfg", 5: "acdfg", 6: "acdefg", 7: "abc", 8: "abcdefg", 9: "abcdfg",
}

var _face: Control


func _ready() -> void:
	_face = ViewportFace.attach(self, "Digits", "DigitView", Vector2i(512, 256), _draw_face, 1.2)
	ViewportFace.tag_pick_body(self, tag, "rod_matrix")


func _draw_face() -> void:
	var c: Control = _face
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.02, 0.02, 0.03))
	for k: int in range(8):
		var col: int = k % 4
		var row: int = k / 4
		var origin: Vector2 = Vector2(col * 128 + 34, row * 128 + 18)
		c.draw_rect(Rect2(Vector2(col * 128 + 4, row * 128 + 4), Vector2(120, 120)), Color(0.05, 0.05, 0.07))
		var on: bool = k < lit.size() and lit[k] == 1
		var colour: Color = Color(0.75, 0.82, 1.0) if on else Color(0.35, 0.4, 0.55)
		var d: int = digits[k] if k < digits.size() else -1
		if d >= 0:
			_seven(c, origin, SEGS.get(d, ""), colour)


func _seven(c: Control, o: Vector2, segs: String, col: Color) -> void:
	var w: float = 58.0
	var h: float = 44.0
	var t: float = 10.0
	var rects: Dictionary = {
		"a": Rect2(o + Vector2(t, 0), Vector2(w - 2 * t, t)), "g": Rect2(o + Vector2(t, h), Vector2(w - 2 * t, t)),
		"d": Rect2(o + Vector2(t, 2 * h), Vector2(w - 2 * t, t)), "f": Rect2(o + Vector2(0, t), Vector2(t, h - t)),
		"b": Rect2(o + Vector2(w - t, t), Vector2(t, h - t)), "e": Rect2(o + Vector2(0, h + t), Vector2(t, h - t)),
		"c": Rect2(o + Vector2(w - t, h + t), Vector2(t, h - t)),
	}
	for s: String in segs:
		c.draw_rect(rects[s], col)
