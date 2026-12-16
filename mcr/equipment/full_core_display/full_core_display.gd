@tool
class_name FullCoreDisplay
extends Node3D
## Full core display on the P603 vertical (photos 2026-05-01-08-34-31-968, 09-00-20-481): a black
## octagonal plate carrying four indicator modules per control rod on a 36 mm pitch (octagon ~1.2 m across, photo 08-34-31).
## Module layout (from the close-up): each pair of rods side by side shares a 4-wide block -
##   rod-number/DRIFT, rod-number/DRIFT, FULL IN/FULL OUT, FULL IN/FULL OUT
##   ACCUM/SCRAM, ACCUM/SCRAM, blank, blank
## and the rod row below is mirrored (ACCUM/SCRAM row first, then the DRIFT/FULL row).
## Modules are rod_display_cell.blend parts drawn with MultiMeshes; legends are one overlay texture.

const CELL_SCENE: String = "res://mcr/equipment/rod_display_cell/rod_display_cell.tscn"
const PITCH: float = 0.0262
const BORDER: float = 0.022
const PX: int = 48   # legend texture pixels per module

enum Kind { DRIFT, FULL, ACCUM, BLANK }

const C_WHITE: Color = Color(0.92, 0.92, 0.88)
const C_GREEN: Color = Color(0.25, 0.95, 0.4)
const C_RED: Color = Color(1.0, 0.32, 0.36)   # the FULL OUT filters glow pink-red in the photo
const C_ORANGE: Color = Color(1.0, 0.5, 0.12)
const C_BLUE: Color = Color(0.15, 0.55, 1.0)
const C_DARK: Color = Color(0.08, 0.09, 0.12)

@export var tag: String = "FULL CORE DISPLAY"
@export_multiline var description: String = ""
## Rod notch positions (00 full in .. 48 full out) in CoreMap.rods() order; empty = all full out.
@export var notches: PackedInt32Array = PackedInt32Array():
	set(v):
		notches = v
		_recolour()
@export var drift: PackedByteArray = PackedByteArray():
	set(v):
		drift = v
		_recolour()
@export var accum_trouble: PackedByteArray = PackedByteArray():
	set(v):
		accum_trouble = v
		_recolour()
@export var scrammed: bool = false:
	set(v):
		scrammed = v
		_recolour()

var _cells: Array = []   # [col, row, rod index, Kind]
var _cut: float = 0.0
var _cols: int = 0
var _rows: int = 0
var _legend_vp: SubViewport


func _ready() -> void:
	_layout()
	_build()


func _layout() -> void:
	_cells.clear()
	var rods: Array[Vector2i] = CoreMap.rods()
	var index: Dictionary = {}
	for k: int in range(rods.size()):
		index[rods[k]] = k
	for ij: Vector2i in rods:
		var i: int = ij.x
		var jj: int = CoreMap.N - 1 - ij.y
		var base_c: int = (i / 2) * 4
		var kc: int = i % 2
		var base_r: int = (jj / 2) * 4
		var df_row: int = base_r if jj % 2 == 0 else base_r + 3
		var ac_row: int = base_r + 1 if jj % 2 == 0 else base_r + 2
		var k: int = index[ij]
		# the last lattice column (x = 58) has no partner: its FULL module sits right beside it
		var full_c: int = base_c + 1 if i == CoreMap.N - 1 else base_c + 2 + kc
		_cells.append([base_c + kc, df_row, k, Kind.DRIFT])
		_cells.append([full_c, df_row, k, Kind.FULL])
		_cells.append([base_c + kc, ac_row, k, Kind.ACCUM])
		_cells.append([full_c, ac_row, k, Kind.BLANK])
	_cols = 0
	_rows = 0
	for c: Array in _cells:
		_cols = maxi(_cols, c[0] + 1)
		_rows = maxi(_rows, c[1] + 1)
	# Every grid position inside the octagon carries a module in the photo; the ones with no rod
	# function are blank (black lens, silver frame).
	var used: Dictionary = {}
	for c: Array in _cells:
		used[Vector2i(c[0], c[1])] = true
	# Chamfer the plate just clear of the outermost rod modules (their outer corners plus the border).
	var hw: float = _cols * PITCH * 0.5 + BORDER
	var hh: float = _rows * PITCH * 0.5 + BORDER
	var reach: float = 0.0
	for c: Array in _cells:
		var p: Vector3 = cell_position(c[0], c[1])
		reach = maxf(reach, absf(p.x) + absf(p.y) + PITCH)
	_cut = maxf(0.0, hw + hh - reach - BORDER * 1.41)
	var poly: PackedVector2Array = octagon()
	for col: int in range(-1, _cols + 1):
		for row: int in range(-1, _rows + 1):
			if used.has(Vector2i(col, row)):
				continue
			var p: Vector3 = cell_position(col, row)
			var inside: bool = true
			for dx: float in [-0.5, 0.5]:
				for dy: float in [-0.5, 0.5]:
					if not Geometry2D.is_point_in_polygon(Vector2(p.x + dx * PITCH, p.y + dy * PITCH), poly):
						inside = false
			if inside:
				_cells.append([col, row, -1, Kind.BLANK])


## The black plate: a regular octagon round the module grid.
func octagon() -> PackedVector2Array:
	var hw: float = _cols * PITCH * 0.5 + BORDER
	var hh: float = _rows * PITCH * 0.5 + BORDER
	var cut: float = _cut
	return PackedVector2Array([
		Vector2(-hw + cut, hh), Vector2(hw - cut, hh), Vector2(hw, hh - cut), Vector2(hw, -hh + cut),
		Vector2(hw - cut, -hh), Vector2(-hw + cut, -hh), Vector2(-hw, -hh + cut), Vector2(-hw, hh - cut)])


func cell_position(col: int, row: int) -> Vector3:
	return Vector3((col - (_cols - 1) * 0.5) * PITCH, ((_rows - 1) * 0.5 - row) * PITCH, 0.010)


func _build() -> void:
	_build_plate()
	var housing: Mesh = MultiMeshUtil.part_mesh(CELL_SCENE, "Housing")
	var top: Mesh = MultiMeshUtil.part_mesh(CELL_SCENE, "LensTop")
	var bottom: Mesh = MultiMeshUtil.part_mesh(CELL_SCENE, "LensBottom")
	var xf: Array[Transform3D] = []
	for c: Array in _cells:
		xf.append(Transform3D(Basis(), cell_position(c[0], c[1])))
	MultiMeshUtil.make(self, "Housings", housing, xf)
	MultiMeshUtil.make(self, "Bezels", MultiMeshUtil.part_mesh(CELL_SCENE, "Bezel"), xf)
	_build_dots()
	_top_mesh = top
	_bottom_mesh = bottom
	_xf = xf
	_recolour()
	_build_legends()
	ViewportFace.tag_pick_body(self, tag, "rod_matrix")


## Small yellow marker dots where the 4 x 4 rod groups meet (photo 08-34-31).
func _build_dots() -> void:
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = 0.0016
	dot.height = 0.0016
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.7, 0.15)
	m.emission_enabled = true
	m.emission = Color(0.9, 0.7, 0.1)
	m.emission_energy_multiplier = 0.3
	dot.material = m
	var occupied: Dictionary = {}
	for c: Array in _cells:
		occupied[Vector2i(c[0], c[1])] = true
	var xf: Array[Transform3D] = []
	for col: int in range(4, _cols, 4):
		for row: int in range(4, _rows, 4):
			if occupied.has(Vector2i(col, row)) and occupied.has(Vector2i(col - 1, row - 1)):
				var p: Vector3 = (cell_position(col, row) + cell_position(col - 1, row - 1)) * 0.5
				xf.append(Transform3D(Basis(), Vector3(p.x, p.y, 0.0095)))
	MultiMeshUtil.make(self, "Dots", dot, xf)


func _notch(k: int) -> int:
	return notches[k] if k < notches.size() else 48


func _flag(arr: PackedByteArray, k: int) -> bool:
	return k < arr.size() and arr[k] != 0


## Lens colours; alpha is the lit level.
func _colours(top: bool) -> Array[Color]:
	var out: Array[Color] = []
	for c: Array in _cells:
		var k: int = c[2]
		var col: Color = C_DARK
		var lit: float = 0.0
		match c[3]:
			Kind.DRIFT:
				col = C_WHITE if top else (C_RED if _flag(drift, k) else C_WHITE)
				lit = 0.05 if top else (1.0 if _flag(drift, k) else 0.05)
			Kind.FULL:
				if top:
					# the FULL OUT lamp floods the whole frosted lens red in the photo; FULL IN lights green
					col = C_GREEN if _notch(k) != 48 else C_RED
					lit = 1.0 if _notch(k) == 0 or _notch(k) == 48 else 0.0
				else:
					# FULL OUT lights red: at power almost every rod is full out, which gives the red
					# pattern in photo 08-34-31 (APRMs reading ~101 %).
					col = C_RED
					lit = 1.0 if _notch(k) == 48 else 0.0
			Kind.ACCUM:
				col = C_ORANGE if top else C_BLUE
				lit = (1.0 if _flag(accum_trouble, k) else 0.0) if top else (1.0 if scrammed else 0.0)
			Kind.BLANK:
				col = C_DARK
				lit = 0.0
		out.append(Color(col.r, col.g, col.b, lit))
	return out


var _top_mesh: Mesh
var _bottom_mesh: Mesh
var _xf: Array[Transform3D] = []


func _recolour() -> void:
	if _top_mesh == null:
		return
	# unlit lenses are frosted pale grey with black legends, as in photo 08-34-31
	MultiMeshUtil.make_lens_groups(self, "LensTop", _top_mesh, _xf, _colours(true), 0.1, 0.58)
	MultiMeshUtil.make_lens_groups(self, "LensBottom", _bottom_mesh, _xf, _colours(false), 0.1, 0.58)


func _build_plate() -> void:
	var hw: float = _cols * PITCH * 0.5 + BORDER
	var hh: float = _rows * PITCH * 0.5 + BORDER
	var poly: PackedVector2Array = octagon()
	var mi: MeshInstance3D = get_node_or_null("Plate")
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Plate"
		add_child(mi)
	mi.mesh = ExtrudedPlate.make(poly, 0.010, Color(0.05, 0.05, 0.06))
	var body: StaticBody3D = get_node_or_null("PickBody")
	if body != null:
		var cs: CollisionShape3D = body.get_child(0)
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = Vector3(hw * 2.0, hh * 2.0, 0.02)
		cs.shape = bs
		cs.position = Vector3(0, 0, 0.01)


func _build_legends() -> void:
	_legend_vp = get_node_or_null("LegendView")
	if _legend_vp == null:
		_legend_vp = SubViewport.new()
		_legend_vp.name = "LegendView"
		add_child(_legend_vp)
		_legend_vp.add_child(Control.new())
	_legend_vp.size = Vector2i(_cols * PX, _rows * PX)
	_legend_vp.transparent_bg = true
	_legend_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas: Control = _legend_vp.get_child(0)
	canvas.size = Vector2(_legend_vp.size)
	if not canvas.draw.is_connected(_draw_legends):
		canvas.draw.connect(_draw_legends.bind(canvas))
	var quad: MeshInstance3D = get_node_or_null("Legends")
	if quad == null:
		quad = MeshInstance3D.new()
		quad.name = "Legends"
		add_child(quad)
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(_cols * PITCH, _rows * PITCH)
	quad.mesh = qm
	quad.position = Vector3(0, 0, 0.0186)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = _legend_vp.get_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material_override = m


func _draw_legends(canvas: Control) -> void:
	var f: Font = ThemeDB.fallback_font
	var rods: Array[Vector2i] = CoreMap.rods()
	for c: Array in _cells:
		var x0: float = c[0] * PX
		var y0: float = c[1] * PX
		var lines: Array = []
		match c[3]:
			Kind.DRIFT:
				lines = [CoreMap.label(rods[c[2]]), "DRIFT"]
			Kind.FULL:
				lines = ["FULL IN", "FULL OUT"]
			Kind.ACCUM:
				lines = ["ACCUM", "SCRAM"]
			_:
				continue
		for h: int in range(2):
			var txt: String = lines[h]
			var fs: int = 10
			var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			while w > PX * 0.82 and fs > 6:
				fs -= 1
				w = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			canvas.draw_string(f, Vector2(x0 + (PX - w) * 0.5, y0 + PX * (0.36 + 0.36 * h)), txt,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.05, 0.05, 0.05))
