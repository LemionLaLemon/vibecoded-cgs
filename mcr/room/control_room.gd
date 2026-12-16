class_name ControlRoomShell
extends Node3D
## Control room (plan Phase 4 shell, Phase 5 panels). Geometry comes from the Blender build
## (tools/blender/build_mcr.py -> assets/mcr/*.glb). Layout comes from mcr/room/layout.json, which is
## traced from the 1981 WPPSS control room floor plan (Elev. 501 ft).
##
## Tagged components from mcr/panels/panel_data.gd are pickable (StaticBody3D with tag/kind/panel
## metadata) and carry a label plate. The rest of each panel face is filled with UNTAGGED dressing
## (annunciator boxes, edgewise meters, switch/lamp modules) so the boards look like the photos.
## Dressing is visual only: it has no tags, no pick bodies and no plant data behind it.

const LAYOUT_PATH: String = "res://mcr/room/layout.json"
const ROOM_GLB: String = "res://assets/mcr/mcr_room.glb"
const COMP_GLB: String = "res://assets/mcr/comp_%s.glb"
const SHORT_TAG_CHARS: int = 14
const NO_COLLIDE: PackedStringArray = ["Ceiling", "Troffers"]
const UP: Vector3 = Vector3.UP

const LAMP_COLOURS: Dictionary = {
	"red": Color(1.0, 0.16, 0.1), "green": Color(0.15, 0.95, 0.35), "white": Color(0.96, 0.94, 0.85),
	"amber": Color(1.0, 0.62, 0.12), "blue": Color(0.25, 0.45, 1.0),
}

# Item widths along the face (m) and which face they mount on.
const ITEM_W: Dictionary = {
	"edge2": 0.11, "edge3": 0.165, "edge4": 0.22, "radial": 0.12, "recorder": 0.15, "controller": 0.08,
	"lcd_aprm": 0.37, "lcd_panel": 0.41, "lcd_hmi": 0.39, "crt": 0.43, "annunciator": 0.46,
	"valve": 0.13, "pistol": 0.13, "jhandle": 0.14, "pb": 0.12, "mushroom": 0.12, "key": 0.10, "lamp": 0.07,
	"rod_display": 0.86, "rod_select": 0.44, "gap": 0.10,
}

const STRIP_COLOURS: Dictionary = {
	"black": Color(0.04, 0.04, 0.045), "yellow": Color(0.93, 0.78, 0.1), "brown": Color(0.42, 0.27, 0.15),
	"white": Color(0.94, 0.94, 0.91), "seam": Color(0.2, 0.3, 0.32),
}
const LINE_W: float = 0.009

const TALL: Array[String] = ["lcd_aprm", "lcd_panel", "lcd_hmi", "crt"]

const DESK_ROWS: Array[float] = [0.55, 0.22, 0.85]
const VERT_ROWS: Array[float] = [0.60, 0.33, 0.11]
const ANN_ROW: float = 0.87

static var _layout_cache: Dictionary = {}

var _mesh_cache: Dictionary = {}
var _scene_cache: Dictionary = {}
var _dressing: Dictionary = {}   # mesh key -> Array[Transform3D]
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Label text for a tag, truncated to max_chars with a marker. Full text is kept in metadata.
static func short_tag(tag: String, max_chars: int) -> String:
	if tag.length() <= max_chars:
		return tag
	return tag.substr(0, max_chars - 1) + "~"


static func layout() -> Dictionary:
	if _layout_cache.is_empty():
		var f: FileAccess = FileAccess.open(LAYOUT_PATH, FileAccess.READ)
		_layout_cache = JSON.parse_string(f.get_as_text())
	return _layout_cache


## Floor-plan pixel -> world metres (X east, Z south, floor at Y = 0).
static func to_world(p: Array) -> Vector3:
	var lay: Dictionary = layout()
	var s: float = lay["m_per_px"]
	return Vector3((float(p[0]) - lay["origin_px"][0]) * s, 0.0, (float(p[1]) - lay["origin_px"][1]) * s)


static func _segment(name: String) -> Dictionary:
	for seg: Dictionary in layout()["horseshoe_px"]["segments"]:
		if seg["name"] == name or seg["panel"] == name:
			return seg
	return {}


## Frame of one horseshoe segment: a = desk front start, u = along the desk, back = into the board.
static func segment_frame(seg: Dictionary) -> Dictionary:
	var pts: Array = layout()["horseshoe_px"]["points"]
	var a: Vector3 = to_world(pts[int(seg["from"])])
	var b: Vector3 = to_world(pts[int(seg["to"])])
	var u: Vector3 = (b - a).normalized()
	return {"a": a, "u": u, "back": Vector3(u.z, 0.0, -u.x), "length": a.distance_to(b)}


## Mounting transform on a benchboard face ("desk" or "vertical") at s metres along the segment and
## fraction t across the face (0 = lower/front edge, 1 = upper/back edge). Basis: X along the board,
## Y up the face, Z out of the face.
static func face_xform(fr: Dictionary, face: String, s: float, t: float) -> Transform3D:
	var bb: Dictionary = layout()["benchboard"]
	var idx: Array = bb[face]
	var p0: Array = bb["profile"][int(idx[0])]
	var p1: Array = bb["profile"][int(idx[1])]
	var d: float = lerpf(p0[0], p1[0], t)
	var h: float = lerpf(p0[1], p1[1], t)
	var dd: float = float(p1[0]) - float(p0[0])
	var dh: float = float(p1[1]) - float(p0[1])
	var back: Vector3 = fr["back"]
	var y: Vector3 = (back * dd + UP * dh).normalized()
	var z: Vector3 = (UP * dd - back * dh).normalized()
	var x: Vector3 = y.cross(z)
	var pos: Vector3 = fr["a"] + fr["u"] * s + back * d + UP * h
	return Transform3D(Basis(x, y, z), pos)


static func face_length(face: String) -> float:
	var bb: Dictionary = layout()["benchboard"]
	var idx: Array = bb[face]
	var p0: Array = bb["profile"][int(idx[0])]
	var p1: Array = bb["profile"][int(idx[1])]
	return Vector2(float(p1[0]) - float(p0[0]), float(p1[1]) - float(p0[1])).length()


static func _cabinet(name: String) -> Dictionary:
	for c: Dictionary in layout()["cabinets_px"] + layout()["consoles_px"]:
		if c["name"] == name:
			return c
	return {}


## Frame of a cabinet's front face: a = left end at floor level, u = along the face, n = outward normal.
static func cabinet_frame(cab: Dictionary) -> Dictionary:
	var r: Array = cab["rect"]
	var p0: Vector3 = to_world([r[0], r[1]])
	var p1: Vector3 = to_world([r[2], r[3]])
	var n: Vector3 = {"N": Vector3.FORWARD, "S": Vector3.BACK, "E": Vector3.RIGHT, "W": Vector3.LEFT}[cab["face"]]
	var centre: Vector3 = (p0 + p1) * 0.5
	var half: Vector3 = (p1 - p0).abs() * 0.5
	var face_c: Vector3 = centre + n * absf(half.dot(n))
	var u: Vector3 = UP.cross(n)
	var length: float = absf((p1 - p0).dot(u))
	return {"a": face_c - u * length * 0.5, "u": u, "n": n, "length": length}


## Where to stand and what to look at for a named view (panel short name, H13 id, or mount id).
static func view_pose(name: String) -> Dictionary:
	var wide: bool = name.ends_with("_WIDE")
	var close: bool = name.ends_with("_CLOSE")
	var photo: bool = name.ends_with("_PHOTO")
	var key: String = name.trim_suffix("_WIDE").trim_suffix("_CLOSE").trim_suffix("_PHOTO")
	var seg: Dictionary = _segment(key)
	if seg.is_empty():
		seg = _segment("H13-" + key)
	if not seg.is_empty():
		var fr: Dictionary = segment_frame(seg)
		var mid: Vector3 = fr["a"] + fr["u"] * fr["length"] * 0.5
		if photo:
			# roughly the camera of photo 08-34-28: at the desk edge, eye ~1.85 m, looking down at the CRT insert
			return {"stand": mid - fr["back"] * 0.12, "look": mid + fr["back"] * 0.75 + UP * 1.30, "eye": 1.85}
		var dist: float = 3.6 if wide else (0.45 if close else 1.3)
		return {"stand": mid - fr["back"] * dist, "look": mid + fr["back"] * 1.1 + UP * 1.45}
	var mounts: Dictionary = layout()["mounts"]
	var mkey: String = key if mounts.has(key) else "H13-" + key
	if mounts.has(mkey):
		var m: Dictionary = mounts[mkey]
		var cab: Dictionary = _cabinet(m.get("cabinet", m.get("console", "")))
		var cf: Dictionary = cabinet_frame(cab)
		var span: Array = m.get("span", [0.0, 1.0])
		var c: Vector3 = cf["a"] + cf["u"] * cf["length"] * (float(span[0]) + float(span[1])) * 0.5
		return {"stand": c + cf["n"] * 1.8, "look": c + UP * 1.45}
	return {"stand": Vector3(0.0, 0.0, 0.0), "look": Vector3(0.0, 1.4, -1.0)}


func _ready() -> void:
	build()


func build() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.free()
	_dressing.clear()
	_rng.seed = 501
	_build_room()
	_build_environment()
	for seg: Dictionary in layout()["horseshoe_px"]["segments"]:
		_populate_segment(seg)
	var mounts: Dictionary = layout()["mounts"]
	for pid: String in mounts.keys():
		if pid.begins_with("_"):
			continue
		_populate_mount(pid, mounts[pid])
	_flush_dressing()


func panel_ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for panel: Dictionary in PanelData.PANELS:
		var pid: String = panel["id"]
		if pid.begins_with("UNASSIGNED-"):
			continue
		if not _segment(pid).is_empty() or layout()["mounts"].has(pid):
			out.append(pid)
	return out


# ------------------------------------------------------------------ room and lighting

func _build_room() -> void:
	var packed: PackedScene = load(ROOM_GLB) as PackedScene
	if packed == null:
		push_error("control room model missing: run tools/blender/build_mcr.py")
		return
	var room: Node3D = packed.instantiate()
	room.name = "RoomModel"
	add_child(room)
	# Segments with their own panel scene drop the generic swept board from the room model.
	for seg: Dictionary in layout()["horseshoe_px"]["segments"]:
		if seg.has("scene"):
			var generic: Node = room.find_child("HS_" + String(seg["name"]), true, false)
			if generic != null:
				generic.get_parent().remove_child(generic)
				generic.free()
	for mi: Node in room.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.name in NO_COLLIDE:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		if m.name == "Floor":
			continue
		m.create_trimesh_collision()
	# The carpet is a single one-sided face; a trimesh of it lets the player tunnel through.
	# Use a 0.5 m thick box under the whole room instead.
	var lay: Dictionary = layout()
	var lo: Vector3 = Vector3(INF, 0.0, INF)
	var hi: Vector3 = Vector3(-INF, 0.0, -INF)
	for p: Array in lay["room_px"]:
		var w: Vector3 = to_world(p)
		lo = Vector3(minf(lo.x, w.x), 0.0, minf(lo.z, w.z))
		hi = Vector3(maxf(hi.x, w.x), 0.0, maxf(hi.z, w.z))
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "FloorCollision"
	floor_body.position = Vector3((lo.x + hi.x) * 0.5, -0.25, (lo.z + hi.z) * 0.5)
	var fs: CollisionShape3D = CollisionShape3D.new()
	var fb: BoxShape3D = BoxShape3D.new()
	fb.size = Vector3(hi.x - lo.x + 2.0, 0.5, hi.z - lo.z + 2.0)
	fs.shape = fb
	floor_body.add_child(fs)
	add_child(floor_body)


func _build_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.74, 0.74)   # only seen in metal reflections (room is closed)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.96, 0.94)
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.82
	# Forward+ only (ignored by the compatibility renderer): contact shading that the flat ambient lacks.
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.ssao_detail = 0.6
	env.ssil_enabled = true
	env.ssil_radius = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.3
	var we: WorldEnvironment = WorldEnvironment.new()
	we.name = "Environment"
	we.environment = env
	add_child(we)
	# The troffer field as a whole: light from overhead, so the desks (facing up) read brighter than the
	# vertical faces, as in the photos.
	var sky: DirectionalLight3D = DirectionalLight3D.new()
	sky.name = "CeilingField"
	sky.rotation_degrees = Vector3(-80.0, 15.0, 0.0)
	sky.light_energy = 0.40
	sky.light_color = Color(1.0, 0.98, 0.95)
	sky.shadow_enabled = true
	sky.shadow_blur = 3.0
	sky.directional_shadow_max_distance = 25.0
	add_child(sky)
	# Fluorescent troffers: a grid of omni lights just under the ceiling; the ones over the horseshoe
	# cast soft shadows.
	var lay: Dictionary = layout()
	var ceil_y: float = lay["ceiling_m"]
	var lo: Vector3 = to_world([150, 120])
	var hi: Vector3 = to_world([1880, 1380])
	var hs_lo: Vector3 = to_world([1100, 330])
	var hs_hi: Vector3 = to_world([1800, 1250])
	var nx: int = 7
	var nz: int = 5
	for i: int in range(nx):
		for k: int in range(nz):
			var l: OmniLight3D = OmniLight3D.new()
			l.position = Vector3(lerpf(lo.x, hi.x, (i + 0.5) / nx), ceil_y - 0.15, lerpf(lo.z, hi.z, (k + 0.5) / nz))
			l.omni_range = 8.0
			l.omni_attenuation = 1.2
			l.light_energy = 0.65
			l.light_color = Color(1.0, 0.98, 0.94)
			var over_hs: bool = l.position.x > hs_lo.x and l.position.x < hs_hi.x and l.position.z > hs_lo.z and l.position.z < hs_hi.z
			l.shadow_enabled = over_hs
			l.shadow_blur = 2.0
			l.name = "RoomLight_%d_%d" % [i, k]
			add_child(l)


# ------------------------------------------------------------------ meshes

func _scene(key: String) -> PackedScene:
	if not _scene_cache.has(key):
		_scene_cache[key] = load(COMP_GLB % key) as PackedScene
	return _scene_cache[key]


func _mesh(key: String) -> Mesh:
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	if key.begins_with("strip:"):
		var bm: BoxMesh = BoxMesh.new()
		var sm: StandardMaterial3D = StandardMaterial3D.new()
		sm.albedo_color = STRIP_COLOURS[key.get_slice(":", 1)]
		sm.roughness = 0.6
		bm.material = sm
		_mesh_cache[key] = bm
		return bm
	var base: String = key.get_slice(":", 0)
	var inst: Node = _scene(base).instantiate()
	var found: Array[Node] = inst.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh
	inst.free()
	if key.contains(":"):
		mesh = _recoloured(mesh, key.get_slice(":", 1), key.get_slice(":", 2) == "on")
	_mesh_cache[key] = mesh
	return mesh


## Copy of a lamp or pushbutton mesh with the lens/button surface recoloured.
func _recoloured(mesh: Mesh, colour_key: String, lit: bool) -> Mesh:
	var copy: ArrayMesh = mesh.duplicate() as ArrayMesh
	var c: Color = LAMP_COLOURS.get(colour_key, Color.WHITE)
	for i: int in range(copy.get_surface_count()):
		var mat: Material = copy.surface_get_material(i)
		if mat == null or not (mat.resource_name in ["lens", "button"]):
			continue
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.resource_name = mat.resource_name
		m.roughness = 0.3
		if lit:
			m.albedo_color = c
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 1.6
		else:
			m.albedo_color = c.darkened(0.55)
		copy.surface_set_material(i, m)
	return copy


func _dress(key: String, xf: Transform3D) -> void:
	if not _dressing.has(key):
		_dressing[key] = []
	_dressing[key].append(xf)


func _flush_dressing() -> void:
	for key: String in _dressing.keys():
		var xfs: Array = _dressing[key]
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh(key)
		mm.instance_count = xfs.size()
		for i: int in range(xfs.size()):
			mm.set_instance_transform(i, xfs[i])
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.name = "Dressing_" + key.replace(":", "_")
		add_child(mmi)


# ------------------------------------------------------------------ item placement

## Place one item (dressing when comp is empty, tagged component otherwise) at a face transform.
## Returns the half extents used for the pick box.
func _place(kind: String, xf: Transform3D, comp: Dictionary, panel_id: String) -> void:
	var size: Vector3 = Vector3(ITEM_W.get(kind, 0.1), 0.12, 0.05)
	var keys: Array = []   # [mesh key, local transform]
	match kind:
		"edge2", "edge3", "edge4":
			var n: int = int(kind.substr(4))
			for k: int in range(n):
				keys.append(["edgewise", Transform3D(Basis(), Vector3((k - (n - 1) * 0.5) * 0.055, 0.0, 0.0))])
			size = Vector3(n * 0.055, 0.17, 0.03)
		"radial":
			keys.append(["radial_meter", Transform3D()])
			size = Vector3(0.11, 0.11, 0.02)
		"recorder", "controller", "crt", "lcd_aprm", "lcd_panel", "lcd_hmi", "annunciator", "rod_display", "rod_select":
			keys.append([kind, Transform3D()])
			size = Vector3(ITEM_W[kind], {"recorder": 0.144, "controller": 0.144, "crt": 0.34, "lcd_aprm": 0.28,
				"lcd_panel": 0.30, "lcd_hmi": 0.30, "annunciator": 0.236, "rod_display": 0.84, "rod_select": 0.43}[kind], 0.05)
		"valve", "pistol", "jhandle", "key", "mushroom", "pb":
			var body: String = {"valve": "valve_switch", "pistol": "pistol_switch", "jhandle": "j_handle",
				"key": "key_switch", "mushroom": "mushroom", "pb": "pushbutton:" + _pick(["red", "green", "white", "amber"]) + ":off"}[kind]
			keys.append([body, Transform3D()])
			if kind != "pb":
				# indicating lamp pair above the switch: one lit, one dark (as in the photos)
				var red_on: bool = _rng.randf() < 0.5
				keys.append(["pilot_light:red:" + ("on" if red_on else "off"), Transform3D(Basis(), Vector3(-0.026, 0.062, 0.0))])
				keys.append(["pilot_light:green:" + ("off" if red_on else "on"), Transform3D(Basis(), Vector3(0.026, 0.062, 0.0))])
			size = Vector3(0.09, 0.09, 0.05)
		"lamp":
			var col: String = _pick(["red", "green", "white", "amber"])
			keys.append(["pilot_light:" + col + ":" + ("on" if _rng.randf() < 0.5 else "off"), Transform3D()])
			size = Vector3(0.045, 0.045, 0.03)
		_:
			return
	if comp.is_empty():
		for k: Array in keys:
			_dress(k[0], xf * (k[1] as Transform3D))
		if kind != "annunciator" and kind != "rod_display" and kind != "rod_select":
			_dress("label_plate", xf * Transform3D(Basis().scaled(Vector3(0.06, 0.015, 1.0)), Vector3(0.0, -size.y * 0.5 - 0.016, 0.0)))
		return
	# Tagged component: real scene instances under a pickable body, plus an engraved label plate.
	var pick: StaticBody3D = StaticBody3D.new()
	pick.transform = xf
	pick.name = "%s_%d" % [String(comp["tag"]).replace(" ", "_").replace("/", "_").replace(".", "_"), get_child_count()]
	pick.set_meta("tag", comp["tag"])
	pick.set_meta("kind", comp["kind"])
	pick.set_meta("panel", panel_id)
	for k: Array in keys:
		var key: String = k[0]
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = _mesh(key)
		mi.transform = k[1]
		pick.add_child(mi)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.0, 0.0, size.z * 0.5)
	pick.add_child(shape)
	add_child(pick)
	var text: String = short_tag(comp["tag"], SHORT_TAG_CHARS)
	var plate_w: float = maxf(0.06, text.length() * 0.0072 + 0.012)
	var plate_xf: Transform3D = xf * Transform3D(Basis(), Vector3(0.0, -size.y * 0.5 - 0.018, 0.0))
	_dress("label_plate", plate_xf * Transform3D(Basis().scaled(Vector3(plate_w, 0.02, 1.0)), Vector3.ZERO))
	var label: Label3D = Label3D.new()
	label.text = text
	label.font_size = 28
	label.pixel_size = 0.00042
	label.modulate = Color(0.05, 0.05, 0.05)
	label.outline_size = 0
	label.transform = plate_xf * Transform3D(Basis(), Vector3(0.0, 0.0, 0.0035))
	add_child(label)


func _pick(options: Array) -> String:
	return options[_rng.randi_range(0, options.size() - 1)]


## Model kind for a tagged component.
static func item_kind(comp: Dictionary, panel_id: String) -> String:
	var tag: String = comp["tag"]
	var k: String = comp["kind"]
	if tag.begins_with("MSIV ISOLATION LOGIC"):
		return "mushroom"
	if tag == "ROD SELECT MATRIX":
		return "rod_select"
	if k == "rod_matrix":
		return "rod_display"
	match k:
		"switch":
			return "pistol" if panel_id in ["H13-P800", "H13-P602"] else ("jhandle" if panel_id == "UNASSIGNED-TURBINE-BOP" else "valve")
		"key_switch":
			return "key"
		"pushbutton":
			return "pb"
		"lamp":
			return "lamp"
		"annunciator":
			return "annunciator"
		"recorder":
			return "recorder"
		"meter":
			if tag.begins_with("DIESEL") or tag.begins_with("FDR-RIS"):
				return "radial"
			return "edge4" if tag.begins_with("BUS") else "edge2"
		"screen":
			if tag == "PPC-CRT-RWM":
				return "crt"
			if tag.begins_with("APRM") or tag.begins_with("RBM"):
				return "lcd_aprm"
			if tag.begins_with("DEH") or tag.contains("HMI") or tag.contains("STATUS DISPLAY"):
				return "lcd_hmi"
			if panel_id == "H13-P835" or panel_id.contains("RADIATION") or panel_id.contains("RWCU"):
				return "controller"
			if tag.contains("SYSTEM") or tag.contains("CONTROL"):
				return "lcd_panel"
			return "recorder"
	return "edge2"


static func is_desk_kind(kind: String) -> bool:
	return kind in ["valve", "pistol", "jhandle", "pb", "mushroom", "key", "lamp", "rod_select"]


const DESK_FILL: Dictionary = {
	"eccs": ["valve", "valve", "valve", "pb", "gap", "lamp"],
	"recirc": ["pistol", "valve", "pb", "pb", "gap"],
	"core": ["pb", "pb", "valve", "key", "gap"],
	"electrical": ["pistol", "pistol", "pistol", "gap"],
	"turbine": ["jhandle", "valve", "valve", "pb", "gap"],
	"generic": ["valve", "pistol", "pb", "gap"],
}
const VERT_FILL: Dictionary = {
	"eccs": ["edge3", "edge2", "recorder", "edge3", "gap"],
	"recirc": ["recorder", "edge2", "edge3", "radial", "gap"],
	"core": ["edge2", "recorder", "edge3", "gap"],
	"electrical": ["edge4", "edge3", "radial", "gap"],
	"turbine": ["recorder", "edge3", "edge2", "lcd_panel", "gap"],
	"generic": ["edge3", "radial", "recorder", "gap"],
}


## Lay items left to right in rows across a face, skipping reserved spans, then fill to the end.
## Tall items (screens) are placed first and keep the same span free in the row below.
func _flow(place_fn: Callable, length: float, rows: Array[float], tagged: Array, fill: Array,
		reserved: Array, margin: float = 0.14) -> void:
	var queue: Array = []
	for it: Array in tagged:
		if it[0] in TALL:
			queue.append(it)
	for it: Array in tagged:
		if not (it[0] in TALL):
			queue.append(it)
	var carry: Array = []
	for ri: int in range(rows.size()):
		var t: float = rows[ri]
		var row_res: Array = reserved + carry
		var next_carry: Array = []
		var s: float = margin
		while s < length - margin:
			var item: Array
			if not queue.is_empty():
				item = queue.pop_front()
			else:
				var k: String = _pick(fill)
				if ri > 0 and k in TALL:
					k = "edge2"
				item = [k, {}]
			var w: float = ITEM_W.get(item[0], 0.1)
			var jump: float = -1.0
			for r: Vector2 in row_res:
				if s + w > r.x and s < r.y:
					jump = maxf(jump, r.y + 0.04)
			if jump > 0.0 or s + w > length - margin:
				if not (item[1] as Dictionary).is_empty():
					queue.push_front(item)
				if jump > 0.0:
					s = jump
					continue
				break
			if item[0] != "gap":
				place_fn.call(item[0], s + w * 0.5, t, item[1])
				if item[0] in TALL:
					next_carry.append(Vector2(s - 0.02, s + w + 0.02))
			s += w + 0.035
		carry = next_carry
	if not queue.is_empty():
		push_warning("control room: %d tagged items did not fit" % queue.size())


## A line on a benchboard face from (s0, t0) to (s1, t1); horizontal or vertical only.
func _face_line(fr: Dictionary, face: String, s0: float, t0: float, s1: float, t1: float, colour: String) -> void:
	var flen: float = face_length(face)
	var c: Transform3D = face_xform(fr, face, (s0 + s1) * 0.5, (t0 + t1) * 0.5)
	var sx: float = maxf(absf(s1 - s0), LINE_W)
	var sy: float = maxf(absf(t1 - t0) * flen, LINE_W)
	_dress("strip:" + colour, c * Transform3D(Basis().scaled(Vector3(sx, sy, 0.002)), Vector3(0.0, 0.0, 0.001)))


func _face_rect(fr: Dictionary, face: String, s0: float, t0: float, s1: float, t1: float, colour: String) -> void:
	_face_line(fr, face, s0, t0, s1, t0, colour)
	_face_line(fr, face, s0, t1, s1, t1, colour)
	_face_line(fr, face, s0, t0, s0, t1, colour)
	_face_line(fr, face, s1, t0, s1, t1, colour)


## Section boundaries along a segment (photos: boards are divided into outlined system sections).
func _sections(length: float, reserved: Array) -> Array:
	var out: Array = []
	var s: float = 0.1
	while s < length - 0.5:
		var w: float = _rng.randf_range(0.9, 1.7)
		var e: float = minf(s + w, length - 0.1)
		if length - 0.1 - e < 0.5:
			e = length - 0.1
		var cut: bool = false
		for r: Vector2 in reserved:
			if e > r.x and s < r.y:
				if r.x - s > 0.4:
					out.append(Vector2(s, r.x - 0.03))
				s = r.y + 0.03
				cut = true
				break
		if cut:
			continue
		out.append(Vector2(s, e))
		s = e
	return out


func _populate_segment(seg: Dictionary) -> void:
	var fr: Dictionary = segment_frame(seg)
	if seg.has("scene"):
		# Panel modelled as its own scene (origin: floor under the middle of the desk front edge,
		# X along the board, Z towards the operator).
		var panel_scene: Node3D = (load(seg["scene"]) as PackedScene).instantiate()
		panel_scene.name = String(seg["panel"]).replace("-", "_")
		var mid: Vector3 = fr["a"] + fr["u"] * float(fr["length"]) * 0.5
		panel_scene.transform = Transform3D(Basis(fr["u"], UP, -fr["back"]), mid)
		if panel_scene.has_method("build"):
			panel_scene.call("build")
		add_child(panel_scene)
		var t: Label3D = Label3D.new()
		t.name = "Title_%s" % String(seg["panel"]).replace("-", "_")
		t.text = seg["panel"]
		t.visible = false   # the P603 scene carries its own plates; kept for lookups
		add_child(t)
		return
	var length: float = fr["length"]
	var panel_id: String = seg["panel"]
	var style: String = seg["style"]
	var anchor: Node3D = Node3D.new()
	anchor.name = (panel_id if panel_id != "" else seg["name"]).replace("-", "_")
	anchor.transform = face_xform(fr, "vertical", length * 0.5, 0.5)
	anchor.set_meta("segment", seg["name"])
	add_child(anchor)

	var desk: Array = []
	var vert: Array = []
	var ann: Array = []
	var specials: Array = []
	var panel: Dictionary = PanelData.find(panel_id) if panel_id != "" else {}
	if not panel.is_empty():
		for c: Dictionary in panel["components"]:
			var k: String = item_kind(c, panel_id)
			if k in ["rod_display", "rod_select"]:
				specials.append([k, c])
			elif k == "annunciator":
				ann.append([k, c])
			elif is_desk_kind(k):
				desk.append([k, c])
			else:
				vert.append([k, c])

	var desk_reserved: Array = []
	var vert_reserved: Array = []
	if style == "core":
		var mid: float = length * 0.5
		var rod_disp: Dictionary = {}
		var rod_sel: Dictionary = {}
		for sp: Array in specials:
			if sp[0] == "rod_display":
				rod_disp = sp[1]
			else:
				rod_sel = sp[1]
		_place("rod_display", face_xform(fr, "vertical", mid, 0.56), rod_disp, panel_id)
		_place("rod_select", face_xform(fr, "desk", mid, 0.52), rod_sel, panel_id)
		vert_reserved.append(Vector2(mid - 0.47, mid + 0.47))
		desk_reserved.append(Vector2(mid - 0.26, mid + 0.26))

	# System sections: outlined areas on the vertical and the desk, a blank nameplate on each, and
	# a small keep-out at each boundary so instruments do not straddle a line.
	var sections: Array = _sections(length, vert_reserved)
	for sec: Vector2 in sections:
		_face_rect(fr, "vertical", sec.x, 0.02, sec.y, 0.76, "black")
		_face_rect(fr, "desk", sec.x, 0.06, sec.y, 0.97, "black")
		var plate_w: float = minf(0.55, (sec.y - sec.x) * 0.5)
		_dress("strip:white", face_xform(fr, "vertical", (sec.x + sec.y) * 0.5, 0.735)
			* Transform3D(Basis().scaled(Vector3(plate_w, 0.03, 0.003)), Vector3(0.0, 0.0, 0.0015)))
		vert_reserved.append(Vector2(sec.y - 0.02, sec.y + 0.02))
		desk_reserved.append(Vector2(sec.y - 0.02, sec.y + 0.02))
		if style in ["turbine", "electrical"]:
			# one-line / flow-path mimic on the desk, running behind each switch row
			for t: float in DESK_ROWS:
				_face_line(fr, "desk", sec.x + 0.08, t + 0.11, sec.y - 0.08, t + 0.11, "yellow" if style == "turbine" else "black")
	# Lower front: door seams every ~0.9 m.
	var nd: int = maxi(1, roundi(length / 0.9))
	for k: int in range(1, nd):
		_face_line(fr, "lower", length * k / nd, 0.03, length * k / nd, 0.97, "seam")

	# Annunciator band along the top of the vertical section.
	var ann_place: Callable = func(kind: String, s: float, t: float, comp: Dictionary) -> void:
		_place(kind, face_xform(fr, "vertical", s, t), comp, panel_id)
	var ann_res: Array = []
	if style == "core":
		ann_res = vert_reserved
	_flow(ann_place, length, [ANN_ROW] as Array[float], ann, ["annunciator", "annunciator", "gap"], ann_res, 0.2)

	var place_v: Callable = func(kind: String, s: float, t: float, comp: Dictionary) -> void:
		_place(kind, face_xform(fr, "vertical", s, t), comp, panel_id)
	var place_d: Callable = func(kind: String, s: float, t: float, comp: Dictionary) -> void:
		_place(kind, face_xform(fr, "desk", s, t), comp, panel_id)
	# Large displays go in the upper instrument row; smaller instruments flow through all rows.
	_flow(place_v, length, VERT_ROWS, vert, VERT_FILL[style], vert_reserved)
	_flow(place_d, length, DESK_ROWS, desk, DESK_FILL[style], desk_reserved)

	var title: Label3D = Label3D.new()
	title.text = panel_id if panel_id != "" else "H13-" + String(seg["name"])
	title.font_size = 48
	title.pixel_size = 0.0018
	title.modulate = Color(0.08, 0.08, 0.08)
	title.outline_size = 0
	title.transform = face_xform(fr, "vertical", length * 0.5, 1.0) * Transform3D(Basis(), Vector3(0.0, 0.07, 0.04))
	title.name = "Title_%s" % title.text.replace("-", "_")
	add_child(title)


func _populate_mount(panel_id: String, mount: Dictionary) -> void:
	var cab: Dictionary = _cabinet(mount.get("cabinet", mount.get("console", "")))
	if cab.is_empty():
		return
	var cf: Dictionary = cabinet_frame(cab)
	var span: Array = mount.get("span", [0.0, 1.0])
	var s0: float = cf["length"] * float(span[0])
	var s1: float = cf["length"] * float(span[1])
	var panel: Dictionary = PanelData.find(panel_id)
	var anchor: Node3D = Node3D.new()
	anchor.name = panel_id.replace("-", "_")
	var basis: Basis = Basis(cf["u"], UP, cf["n"])
	var is_console: bool = mount.has("console")
	var mid: Vector3 = cf["a"] + cf["u"] * (s0 + s1) * 0.5
	anchor.transform = Transform3D(basis, mid + UP * 1.4)
	add_child(anchor)
	var comps: Array = panel.get("components", [])
	if is_console:
		# PPC screens: pick boxes over the workstation monitors (monitors are part of the room model).
		# Same pitch as build_consoles() in tools/blender/build_mcr.py: 1.6 m desks, monitors at +-0.38 m,
		# screens 0.66 m behind the console front edge, centred 1.06 m above the floor.
		var desks: int = maxi(1, int(float(cf["length"]) / 1.6))
		for i: int in range(mini(comps.size(), desks * 2)):
			var s: float = float(cf["length"]) * ((i / 2) + 0.5) / desks + (-0.38 if i % 2 == 0 else 0.38)
			var pos: Vector3 = cf["a"] + cf["u"] * s - cf["n"] * 0.66 + UP * 1.06
			var pick: StaticBody3D = StaticBody3D.new()
			pick.transform = Transform3D(basis, pos)
			pick.name = "%s_%d" % [String(comps[i]["tag"]).replace(".", "_").replace(" ", "_"), get_child_count()]
			pick.set_meta("tag", comps[i]["tag"])
			pick.set_meta("kind", comps[i]["kind"])
			pick.set_meta("panel", panel_id)
			var shape: CollisionShape3D = CollisionShape3D.new()
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(0.56, 0.36, 0.1)
			shape.shape = box
			pick.add_child(shape)
			add_child(pick)
	else:
		var place: Callable = func(kind: String, s: float, t: float, comp: Dictionary) -> void:
			var pos: Vector3 = cf["a"] + cf["u"] * (s0 + s) + UP * t + cf["n"] * 0.002
			_place(kind, Transform3D(basis, pos), comp, panel_id)
		var tagged: Array = []
		for c: Dictionary in comps:
			tagged.append([item_kind(c, panel_id), c])
		_flow(place, s1 - s0, [1.75, 1.45, 1.15] as Array[float], tagged, ["controller", "controller", "gap"], [], 0.08)
	var title: Label3D = Label3D.new()
	title.text = panel_id
	title.font_size = 48
	title.pixel_size = 0.0016
	title.modulate = Color(0.08, 0.08, 0.08)
	title.outline_size = 0
	var top_h: float = 1.3 if is_console else 2.05
	title.transform = Transform3D(basis, mid + UP * top_h + cf["n"] * 0.01)
	title.name = "Title_%s" % panel_id.replace("-", "_")
	add_child(title)
