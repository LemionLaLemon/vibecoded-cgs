@tool
class_name RodSelectMatrix
extends Node3D
## Rod select pushbutton matrix on the P603 desk (photo 2026-05-01-08-34-28-786): one button per
## control rod on the core lattice (34 x 32 mm pitch) plus NO ROD SEL at the lower left. Buttons are
## rod_select_button.blend parts drawn with MultiMeshes; rod numbers are one overlay texture.
## The selected rod's lens is lit.

const BUTTON_SCENE: String = "res://mcr/equipment/rod_select_button/rod_select_button.tscn"
const PITCH: Vector2 = Vector2(0.034, 0.032)
const PX: int = 64

@export var tag: String = "ROD SELECT MATRIX"
@export_multiline var description: String = ""
## Index into CoreMap.rods() of the selected rod; -1 for none.
@export var selected: int = -1:
	set(v):
		selected = v
		_recolour()

var _rods: Array[Vector2i] = []


func _ready() -> void:
	_rods = CoreMap.rods()
	var housing: Mesh = MultiMeshUtil.part_mesh(BUTTON_SCENE, "Housing")
	var lens: Mesh = MultiMeshUtil.part_mesh(BUTTON_SCENE, "Lens")
	var xf: Array[Transform3D] = []
	for ij: Vector2i in _rods:
		xf.append(Transform3D(Basis(), button_position(ij)))
	xf.append(Transform3D(Basis(), no_rod_sel_position()))
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://mcr/equipment/instance_lens.gdshader")
	MultiMeshUtil.make(self, "Housings", housing, xf)
	MultiMeshUtil.make(self, "Lenses", lens, xf, _colours(), mat)
	_build_legends()
	ViewportFace.tag_pick_body(self, tag, "rod_matrix")


func button_position(ij: Vector2i) -> Vector3:
	return Vector3((ij.x - 7) * PITCH.x, (ij.y - 7) * PITCH.y, 0.0)


func no_rod_sel_position() -> Vector3:
	return Vector3(-7.6 * PITCH.x, -5.2 * PITCH.y, 0.0)


func _colours() -> Array[Color]:
	var out: Array[Color] = []
	for k: int in range(_rods.size() + 1):
		var lit: bool = k == selected or (k == _rods.size() and selected < 0)
		out.append(Color(1.0, 0.45, 0.4, 1.0) if lit else Color(0.98, 0.98, 0.95, 0.35))
	return out


func _recolour() -> void:
	var m: MultiMeshInstance3D = get_node_or_null("Lenses")
	if m == null:
		return
	var cs: Array[Color] = _colours()
	for i: int in range(cs.size()):
		m.multimesh.set_instance_color(i, cs[i])


func _build_legends() -> void:
	var vp: SubViewport = get_node_or_null("LegendView")
	if vp == null:
		vp = SubViewport.new()
		vp.name = "LegendView"
		add_child(vp)
		vp.add_child(Control.new())
	var cols: int = 17
	var rows: int = 17
	vp.size = Vector2i(cols * PX, rows * PX)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas: Control = vp.get_child(0)
	canvas.size = Vector2(vp.size)
	if not canvas.draw.is_connected(_draw_legends):
		canvas.draw.connect(_draw_legends.bind(canvas, cols, rows))
	var quad: MeshInstance3D = get_node_or_null("Legends")
	if quad == null:
		quad = MeshInstance3D.new()
		quad.name = "Legends"
		add_child(quad)
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(cols * PITCH.x, rows * PITCH.y)
	quad.mesh = qm
	quad.position = Vector3(0, 0, 0.0108)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material_override = m


func _draw_legends(canvas: Control, cols: int, rows: int) -> void:
	var f: Font = ThemeDB.fallback_font
	var items: Array = []
	for ij: Vector2i in _rods:
		items.append([button_position(ij), [CoreMap.label(ij)]])
	items.append([no_rod_sel_position(), ["NO ROD", "SEL"]])
	for it: Array in items:
		var p: Vector3 = it[0]
		var cx: float = (p.x / PITCH.x + cols * 0.5) * PX
		var cy: float = (rows * 0.5 - p.y / PITCH.y) * PX
		var lines: Array = it[1]
		for h: int in range(lines.size()):
			var fs: int = 14 if lines.size() == 1 else 11
			var w: float = f.get_string_size(lines[h], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var y: float = cy + 6 + (h - (lines.size() - 1) * 0.5) * 14
			canvas.draw_string(f, Vector2(cx - w * 0.5, y), lines[h], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.04, 0.04, 0.04))
