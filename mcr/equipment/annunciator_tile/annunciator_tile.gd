@tool
class_name AnnunciatorTile
extends Node3D
## One annunciator window (cream pillow lens, black legend). Model: annunciator_tile.blend.
## state: 0 = clear, 1 = alarm (flashing), 2 = acknowledged (steady).

@export var tag: String = ""
@export var legend: String = "":
	set(v):
		legend = v
		_apply_legend()
@export_range(0, 2) var state: int = 0:
	set(v):
		state = v
		_apply_state(true)

const FLASH_HZ: float = 2.0
var _t: float = 0.0
var _lit: bool = false


func _ready() -> void:
	ViewportFace.tag_pick_body(self, tag if tag != "" else legend, "annunciator")
	_apply_legend()
	_apply_state(true)


func _apply_legend() -> void:
	if is_inside_tree() or Engine.is_editor_hint():
		Lens.legend(self, legend, Vector3(0.0, 0.0, 0.0068), 0.052, 34, 0.00013, Color(0.06, 0.06, 0.06), 11)


func _apply_state(force: bool) -> void:
	var on: bool = state == 2 or (state == 1 and fmod(_t * FLASH_HZ, 1.0) < 0.5)
	if on != _lit or force:
		_lit = on
		Lens.apply(get_node_or_null("Lens"), "cream", on, 1.1)


func _process(delta: float) -> void:
	if state == 1:
		_t += delta
		_apply_state(false)
