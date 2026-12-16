@tool
class_name PanelP603
extends Node3D
## H13-P603 reactor control benchboard, built piece by piece from the photos:
##   2026-05-01-08-34-31-968 (whole board),
##   2026-05-01-08-34-28-786 (centre: CRT insert, APRM/RBM, rod select matrix),
##   2026-05-01-08-34-41-856 (right end: SBLC, RPV monitors, SDV, RFW control, ANN PANEL P603-A8),
##   2026-05-01-08-56-44-150 (SRM level/period edgewise meters), 2026-05-01-09-00-20-481 (full core display).
## Positions are measured, not estimated by eye:
##   * vertical face: a plane homography fitted to the two 144 mm DX1000 squares in photo 08-34-28
##     (1.6 px rms) gives the CRT, APRM/RBM, DX1000, insert, mode switch and four-rod positions; those
##     then serve as control points (3-10 mm residual) for a homography in photo 08-34-31 that gives
##     the full core display, SRM, SBLC, RPV monitors and annunciators.
##   * camera: the vertical-face homography of photo 08-34-28 was decomposed into focal length (1706 px
##     on the 1600 px copy) and pose; main.gd --p603cam renders from it for photo overlays.
##   * desk: with that camera, the rod select lattice was back-projected onto a desk plane; the plane
##     angle (99 deg to the face) and position (outline line at the junction) that make the lattice
##     square give a 30.2 mm pitch (6 mm residual). Desk depth 0.63 m = 20.8 pitches (photo 08-34-31).
##   Items seen only in the wide photo 08-34-31 (SDV box edge, scram resets, CRD and RFW ends) carry
##   its lens distortion and are good to about +-3 cm.
## Vertical positions are (x from the board centre, height h measured up the vertical face from the
## desk junction). Desk positions are (x, d measured from the desk junction towards the operator).
## Shell: p603_shell.blend from tools/blender/panels/p603_shell.py (same profile numbers as below).
## Tagged items carry the tags in mcr/panels/panel_data.gd; untagged items are what the photos show
## but have no plant data yet.

const EQ: String = "res://mcr/equipment/%s/%s.tscn"
const PANEL_ID: String = "H13-P603"

# Profile points shared with tools/blender/panels/p603_shell.py (d back from the desk front, height y)
const DESK_FRONT: Vector2 = Vector2(0.07, 0.946)
const DESK_BACK: Vector2 = Vector2(0.697, 1.012)
const VERT_BASE: Vector2 = Vector2(0.712, 1.020)
const VERT_TOP: Vector2 = Vector2(0.788, 2.468)
## Equipment x is measured from the full-core display centre, which sits 0.18 m left of the board centre:
## the board runs 1.70 m right of it and 1.34 m left at the vertical base (photos 08-34-31, 08-34-41).
const EQUIP_X: float = -0.18

const KIND_OF: Dictionary = {
	"edgewise_meter": "meter", "dx1000": "screen", "numac_display": "screen", "crt_monitor": "screen",
	"four_rod_display": "rod_matrix", "full_core_display": "rod_matrix", "rod_select_matrix": "rod_matrix",
	"mode_switch": "key_switch", "key_lock_switch": "key_switch", "collared_pushbutton": "pushbutton",
	"pushbutton": "pushbutton", "square_pushbutton": "pushbutton", "guarded_pushbutton": "pushbutton",
	"irm_range_switch": "switch", "j_handle_switch": "switch", "joystick_switch": "switch", "test_switch_guard": "switch", "rfw_controller": "screen", "ma_station": "screen", "status_display": "lamp", "pistol_grip_switch": "switch",
	"valve_control_switch": "switch", "pilot_light": "lamp", "square_pilot_light": "lamp",
}
const PAINT: Color = Color("9ec3c5")
const INSERT_PAINT: Color = Color("aacfd0")
const SCRAM_PINK: Color = Color("d4566a")
const LINE_BLACK: Color = Color(0.05, 0.05, 0.06)

# ANN PANEL P603-A8 legends as read from photo 2026-05-01-08-34-41-856 (rows 2-6; row 1 not legible).
const A8_LEGENDS: PackedStringArray = [
	"", "", "", "", "", "", "", "",
	"", "", "", "", "LPRM UPSCALE", "APRM UPSCALE", "SETPOINT SETDOWN ACTIVE", "RFW TURB CONTR SIGNAL FAILURE",
	"ATWS-ARI TRIP", "TURBINE THROTTLE VLV CLOSURE TRIP", "NEUTRON MONITOR SYSTEM TRIP", "1/2 SCRAM SYSTEM B", "IRM UPSCL OR INOP", "FLOW REFERENCE OFF NORMAL", "RPV LEVEL HIGH/LOW ALERT", "RFW RPV PRESS HIGH/LOW",
	"ATWS-ARI IN TEST/ LOSS OF POWER", "MSL ISOL CLOSURE TRIP BYPASS", "SDV LEVEL HIGH TRIP BYPASS", "TURBINE GOV VLV FAST CLOSURE TRIP", "", "APRM DOWNSCALE", "RFW/TURBINE RPV LEVEL HIGH TRIP", "SLC TANK TEMP HIGH/LOW",
	"", "MODE SWITCH IN SHUTDOWN POSITION", "DRYWELL PRESS HIGH TRIP", "TURBINE GOV VLV THROTTLE VLV TRIP BYPASS", "3-ELEMENT RFW CONTR INOP", "LPRM DOWNSCALE", "", "SLC TANK LEVEL HIGH/LOW",
	"RPS DIV 2 OUT OF SERVICE", "SDV NOT DRAINED", "SCRAM VALVE PILOT AIR HDR PRESS HIGH", "SCRAM VALVE PILOT AIR HDR PRESS LOW", "", "RBM DOWNSCALE / TROUBLE", "", "SLC DIV 2 OUT OF SERVICE",
]


func _ready() -> void:
	if get_child_count() == 0:
		build()


func build() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.free()
	var shell: Node3D = (load("res://mcr/panels/p603/p603_shell.blend") as PackedScene).instantiate()
	shell.name = "Shell"
	add_child(shell)
	_vertical()
	_desk()


# ---------------------------------------------------------------- frames

## Transform on the vertical face at x (m right of centre) and h (m up the face from the desk junction).
static func vert_xf(x: float, h: float, lift: float = 0.0) -> Transform3D:
	var up: Vector3 = Vector3(0.0, VERT_TOP.y - VERT_BASE.y, -(VERT_TOP.x - VERT_BASE.x)).normalized()
	var n: Vector3 = Vector3(0.0, -up.z, up.y)
	var base: Vector3 = Vector3(x + EQUIP_X, VERT_BASE.y, -VERT_BASE.x)
	return Transform3D(Basis(Vector3.RIGHT, up, n), base + up * h + n * lift)


## Transform on the desk at x and d (m from the desk junction towards the operator). Y points up the slope.
static func desk_xf(x: float, d: float, lift: float = 0.0) -> Transform3D:
	var up: Vector3 = Vector3(0.0, DESK_BACK.y - DESK_FRONT.y, -(DESK_BACK.x - DESK_FRONT.x)).normalized()
	var n: Vector3 = Vector3(0.0, -up.z, up.y)
	var base: Vector3 = Vector3(x + EQUIP_X, DESK_BACK.y, -DESK_BACK.x)
	return Transform3D(Basis(Vector3.RIGHT, up, n), base - up * d + n * lift)


# ---------------------------------------------------------------- helpers

func put(scene: String, xf: Transform3D, props: Dictionary = {}, node_name: String = "") -> Node3D:
	var n: Node3D = (load(EQ % [scene, scene]) as PackedScene).instantiate()
	n.transform = xf
	for k: String in props.keys():
		n.set(k, props[k])
	if node_name != "":
		n.name = node_name
	add_child(n)
	# Tag the pick body here as well as in the equipment's _ready, so panels built outside the tree
	# (tests, tools) still expose their tags.
	var body: Node = n.get_node_or_null("PickBody")
	if body != null:
		body.set_meta("panel", PANEL_ID)
		var tag: String = String(n.get("tag")) if n.get("tag") != null else ""
		if tag != "":
			body.set_meta("tag", tag)
			body.set_meta("kind", KIND_OF.get(scene, "switch"))
	return n


func plate(text: String, xf: Transform3D, w: float = 0.075, h: float = 0.022) -> void:
	put("nameplate", xf, {"text": text, "size": Vector2(w, h)})


func rect(xf_of: Callable, x0: float, y0: float, x1: float, y1: float, colour: Color, lift: float = 0.0015) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(absf(x1 - x0), absf(y1 - y0), 0.003)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.6
	bm.material = m
	mi.mesh = bm
	mi.transform = xf_of.call((x0 + x1) * 0.5, (y0 + y1) * 0.5, lift)
	add_child(mi)


## Black demarcation line from (x0,y0) to (x1,y1) on a face (any direction).
func line(xf_of: Callable, x0: float, y0: float, x1: float, y1: float) -> void:
	var w: float = 0.0035
	var dx: float = x1 - x0
	var dy: float = y1 - y0
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(sqrt(dx * dx + dy * dy) + w, w, 0.003)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = LINE_BLACK
	m.roughness = 0.6
	bm.material = m
	mi.mesh = bm
	var xf: Transform3D = xf_of.call((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0.0012)
	mi.transform = xf * Transform3D(Basis(Vector3.BACK, atan2(dy, dx)), Vector3.ZERO)
	add_child(mi)


## Closed outline through the corner points, each corner cut by a small chamfer as on the panel.
func poly(xf_of: Callable, pts: Array, cut: float = 0.012, closed: bool = true) -> void:
	var n: int = pts.size()
	var segs: int = n if closed else n - 1
	for i: int in range(segs):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var d: Vector2 = (b - a).normalized()
		var ca: float = cut if (closed or i > 0) else 0.0
		var cb: float = cut if (closed or i < segs - 1) else 0.0
		var a2: Vector2 = a + d * ca
		var b2: Vector2 = b - d * cb
		line(xf_of, a2.x, a2.y, b2.x, b2.y)
		if closed or i < segs - 1:
			var c: Vector2 = pts[(i + 2) % n] if (closed or i + 2 < n) else b
			var d2: Vector2 = (c - b).normalized()
			var c2: Vector2 = b + d2 * cut
			line(xf_of, b2.x, b2.y, c2.x, c2.y)


func outline(xf_of: Callable, x0: float, y0: float, x1: float, y1: float) -> void:
	line(xf_of, x0, y0, x1, y0)
	line(xf_of, x0, y1, x1, y1)
	line(xf_of, x0, y0, x0, y1)
	line(xf_of, x1, y0, x1, y1)


func edgewise_pair(x: float, h: float, tags: Array, props: Dictionary, caption: String) -> void:
	for k: int in range(2):
		var p: Dictionary = props.duplicate()
		p["tag"] = tags[k]
		put("edgewise_meter", vert_xf(x + (k - 0.5) * 0.047, h), p)
		plate(tags[k], vert_xf(x + (k - 0.5) * 0.047, h + 0.095), 0.046, 0.016)
	plate(caption, vert_xf(x, h - 0.097), 0.094, 0.024)


## Small black block of square backlit indicators (indicator_block scene, modelled per size).
func indicator_block(xf: Transform3D, cols: int, rows: int, legends: Array, colour: String) -> void:
	put("indicator_block", xf, {"cols": cols, "rows": rows, "legends": PackedStringArray(legends), "colour": colour})


## Black legend strip on the desk (STABILIZER VALVES / RDCS STATUS columns) with white section titles.
func legend_strip(x: float, d0: float, d1: float, w: float, titles: Array) -> void:
	# the black strip itself is part of p603_shell.blend (Inserts)
	for t: Array in titles:
		var l: Label3D = Label3D.new()
		l.text = t[0]
		l.font_size = 26
		l.pixel_size = 0.00022
		l.modulate = Color(0.92, 0.92, 0.92)
		l.outline_size = 0
		l.transform = desk_xf(x, t[1], 0.0034)
		add_child(l)


# ---------------------------------------------------------------- vertical section

func _vertical() -> void:
	var v: Callable = vert_xf
	# Full core display: about 0.88 m across, bottom edge at h 0.51 (centre h 0.925).
	put("full_core_display", vert_xf(0.0, 0.925), {"tag": "FULL CORE DISPLAY"}, "FullCoreDisplay")
	plate("APRM CHANNELS 1 & 3\nAPRM-MON-ODA1", vert_xf(-0.32, 0.525), 0.085, 0.024)
	plate("APRM CHANNELS 2 & 4\nAPRM-MON-ODA2", vert_xf(0.33, 0.52), 0.085, 0.024)

	# CRT insert (raised plate in p603_shell.blend): RWM CRT, bypass key switch, four rod display.
	put("crt_monitor", vert_xf(0.0, 0.396, 0.004), {"tag": "PPC-CRT-RWM"})
	plate("PPC-CRT-RWM\nRMW OPERATORS CONSOLE", vert_xf(0.0, 0.275, 0.004), 0.10, 0.024)
	put("key_lock_switch", vert_xf(-0.072, 0.249, 0.004), {"tag": "RWM BYPASS SWITCH", "positions": PackedStringArray(["NORMAL", "BYPASS"])})
	plate("NORMAL BYPASS", vert_xf(-0.072, 0.278, 0.004), 0.05, 0.011)
	plate("RWM\nBYPASS SWITCH", vert_xf(-0.072, 0.222, 0.004), 0.05, 0.017)
	put("four_rod_display", vert_xf(0.066, 0.254, 0.004), {"tag": "FOUR ROD DISPLAY"})
	plate("FOUR ROD DISPLAY", vert_xf(0.066, 0.218, 0.004), 0.06, 0.012)
	put("mode_switch", vert_xf(-0.031, 0.129), {"tag": "REACTOR MODE", "position_index": 3})
	plate("REACTOR MODE", vert_xf(-0.031, 0.18), 0.055, 0.012)

	# NUMAC displays either side of the insert.
	put("numac_display", vert_xf(-0.318, 0.398), {"tag": "APRM-MON-ODA1", "title": "AVERAGE POWER RANGE MONITOR", "channel_name": "APRM 1", "value": 101.3})
	put("numac_display", vert_xf(0.331, 0.394), {"tag": "APRM-MON-ODA2", "title": "AVERAGE POWER RANGE MONITOR", "channel_name": "APRM 2", "value": 98.7})
	put("numac_display", vert_xf(-0.314, 0.147), {"tag": "RBM-MON-ODA/A", "title": "ROD BLOCK MONITOR", "mode": "rbm", "channel_name": "RBM A", "value": 0.0})
	put("numac_display", vert_xf(0.326, 0.139), {"tag": "RBM-MON-ODA/B", "title": "ROD BLOCK MONITOR", "mode": "rbm", "channel_name": "RBM B", "value": 0.0})
	plate("RBM CHANNEL A\nRBM-MON-ODA/A", vert_xf(-0.41, 0.257), 0.07, 0.02)
	plate("RBM CHANNEL B\nRBM-MON-ODA/B", vert_xf(0.42, 0.25), 0.07, 0.02)

	# DX1000 readouts: IRM/APRM/RBM row (h 0.30) and the SRM recorders above.
	put("dx1000", vert_xf(-0.834, 0.294), {"channels": PackedStringArray(["APRM 1"]), "units": PackedStringArray(["%"]), "values": PackedFloat32Array([101.4]), "card_lines": PackedStringArray(["IRM A", "IRM E", "APRM 1", ""])})
	put("dx1000", vert_xf(-0.603, 0.294), {"tag": "IRM-LR-603C", "channels": PackedStringArray(["APRM 3", "RBM A"]), "values": PackedFloat32Array([104.9, 0.0]), "card_lines": PackedStringArray(["IRM C", "IRM G", "APRM 3", "RBM A"])})
	put("dx1000", vert_xf(0.615, 0.299), {"channels": PackedStringArray(["APRM 4", "RBM B"]), "values": PackedFloat32Array([103.3, 0.0]), "card_lines": PackedStringArray(["IRM B", "IRM F", "APRM 4", "RBM B"])})
	put("dx1000", vert_xf(0.819, 0.298), {"channels": PackedStringArray(["APRM 2"]), "units": PackedStringArray(["%"]), "values": PackedFloat32Array([98.2]), "card_lines": PackedStringArray(["IRM D", "IRM H", "APRM 2", ""])})
	plate("IRM/APRM/RBM MONITORS", vert_xf(-0.72, 0.085), 0.11, 0.014)
	plate("IRM/APRM/RBM MONITORS", vert_xf(0.72, 0.08), 0.11, 0.014)
	put("dx1000", vert_xf(-0.756, 0.689), {"channels": PackedStringArray(["SRM A", "SRM B"]), "units": PackedStringArray(["CPS", "CPS"]), "values": PackedFloat32Array([0.0, 0.0]), "trend": true})
	put("dx1000", vert_xf(0.759, 0.670), {"channels": PackedStringArray(["SRM C", "SRM D"]), "units": PackedStringArray(["CPS", "CPS"]), "values": PackedFloat32Array([0.0, 0.0]), "trend": true})

	# SRM level (log CPS) and period edgewise pairs (photo 08-56-44 for the faces).
	var level: Dictionary = {"log_scale": true, "min_value": -1.0, "max_value": 6.0, "unit_text": "COUNTS PER SECOND", "value": 0.5}
	var period: Dictionary = {"min_value": 0.0, "max_value": 100.0, "major_step": 20.0, "unit_text": "PERIOD SECONDS", "value": 100.0,
		"bands": [Vector3(0, 15, 0), Vector3(15, 30, 1), Vector3(30, 60, 2)] as Array[Vector3]}
	edgewise_pair(-0.527, 0.924, ["SRM-LCRM-600A", "SRM-LCRM-600B"], level, "A    B\nLEVEL")
	edgewise_pair(-0.528, 0.695, ["SRM-LI-601A", "SRM-LI-601B"], period, "A    B\nPERIOD")
	edgewise_pair(0.545, 0.914, ["SRM-LCRM-600C", "SRM-LCRM-600D"], level, "C    D\nLEVEL")
	edgewise_pair(0.544, 0.687, ["SRM-LI-601C", "SRM-LI-601D"], period, "C    D\nPERIOD")
	var srm_status: Array = ["UPSC TRIP", "UPSC TRIP", "PERIOD", "PERIOD", "DNSC BYPASS", "DNSC BYPASS"]
	indicator_block(vert_xf(-0.671, 0.928), 2, 3, srm_status, "white")
	plate("A   B\nSRM STATUS", vert_xf(-0.671, 0.862), 0.055, 0.02)
	indicator_block(vert_xf(0.744, 0.905), 2, 3, srm_status, "white")
	plate("C   D\nSRM STATUS", vert_xf(0.744, 0.839), 0.055, 0.02)
	plate("SRM A/B MONITORS", vert_xf(-0.60, 1.078), 0.09, 0.013)
	plate("SRM C/D MONITORS", vert_xf(0.62, 1.018), 0.09, 0.013)

	# Scram group solenoid lamps (4 white) and backup scram lamps (2 amber), top corners.
	for c: Vector2 in [Vector2(-0.651, 1.167), Vector2(0.693, 1.140)]:
		for k: int in range(4):
			put("square_pilot_light", vert_xf(c.x + (k - 1.5) * 0.032, c.y), {"colour": "white", "lit": true})
		put("square_pilot_light", vert_xf(c.x - 0.017, c.y - 0.054), {"colour": "amber", "lit": false})
		put("square_pilot_light", vert_xf(c.x + 0.017, c.y - 0.054), {"colour": "amber", "lit": false})
		plate("SCRAM GROUP SOLENOIDS", vert_xf(c.x, c.y - 0.031), 0.10, 0.011)
		plate("BACKUP SCRAM SYSTEM", vert_xf(c.x, c.y - 0.084), 0.09, 0.011)

	# Standby liquid control section.
	plate("STANDBY LIQUID CONTROL", vert_xf(0.965, 0.995), 0.16, 0.02)
	for k: int in range(2):
		put("square_pilot_light", vert_xf(0.958 + k * 0.032, 0.962), {"colour": "white", "lit": true})
	put("edgewise_meter", vert_xf(0.898, 0.835), {"unit_text": "PERCENT"})
	for k: int in range(2):
		put("edgewise_meter", vert_xf(1.073 + (k - 0.5) * 0.047, 0.833), {"unit_text": "PSIG", "max_value": 1500.0, "major_step": 300.0})
	for k: int in range(3):
		put("pilot_light", vert_xf(0.955, 0.884 - k * 0.05), {"colour": "green", "lit": true})
		put("pilot_light", vert_xf(0.995, 0.884 - k * 0.05), {"colour": "red", "lit": false})
	for k: int in range(2):
		put("pilot_light", vert_xf(0.965 + k * 0.096, 0.687), {"colour": "green", "lit": true})
		put("pilot_light", vert_xf(1.005 + k * 0.096, 0.687), {"colour": "red", "lit": false})
		put("key_lock_switch", vert_xf(0.987 + k * 0.096, 0.621), {"positions": PackedStringArray(["OFF", "START"])})

	# RPV monitors (red-outlined box).
	rect(v, 1.125, 0.453, 1.29, 0.907, Color(0.6, 0.12, 0.1), 0.0008)
	rect(v, 1.131, 0.459, 1.284, 0.901, PAINT, 0.0012)
	plate("RPV MONITORS", vert_xf(1.208, 0.89), 0.07, 0.012)
	for k: int in range(3):
		put("edgewise_meter", vert_xf(1.208 + (k - 1) * 0.047, 0.795), {"unit_text": "INCHES", "max_value": 60.0, "major_step": 10.0})
	put("edgewise_meter", vert_xf(1.178, 0.563), {"unit_text": "PSIG", "max_value": 1200.0, "major_step": 200.0})
	put("edgewise_meter", vert_xf(1.254, 0.563), {"unit_text": "PSIG", "max_value": 1200.0, "major_step": 200.0})

	# Right end beyond the RPV box (photo 08-34-41): second pair of bypass/inoperable status displays,
	# a group of four and a pair of edgewise meters, a single pair lower down, and a fifth DX1000.
	put("status_display", vert_xf(1.42, 0.93), {"caption": "RPS BYPASS AND INOPERABLE"})
	put("status_display", vert_xf(1.59, 0.93), {"caption": "STATUS DISPLAY - DIV 2"})
	for k: int in range(4):
		put("edgewise_meter", vert_xf(1.41 + (k - 1.5) * 0.047, 0.795), {"unit_text": "PERCENT"})
	for k: int in range(2):
		put("edgewise_meter", vert_xf(1.59 + (k - 0.5) * 0.047, 0.795), {"unit_text": "PERCENT"})
		put("edgewise_meter", vert_xf(1.49 + (k - 0.5) * 0.047, 0.55), {"unit_text": "INCHES", "max_value": 60.0, "major_step": 10.0})
	put("dx1000", vert_xf(1.475, 0.297), {"channels": PackedStringArray(["RX PRESSURE", "RX LEVEL"]), "units": PackedStringArray(["PSIG", "IN"]), "values": PackedFloat32Array([1021.6, 36.9])})

	# RFW control system readouts.
	put("dx1000", vert_xf(1.077, 0.300), {"channels": PackedStringArray(["TOTAL STEAM FLOW", "TOTAL FEED FLOW"]), "units": PackedStringArray(["MLB/HR", "MLB/HR"]), "values": PackedFloat32Array([14.73, 15.44]), "decimals": 2})
	put("dx1000", vert_xf(1.282, 0.298), {"channels": PackedStringArray(["SPEED", "SPEED"]), "units": PackedStringArray(["RPM", "RPM"]), "values": PackedFloat32Array([39.61, 36.39]), "decimals": 2})

	# Left end: bypass blocks, APRM/IRM joystick switches, CRD lamps.
	put("status_display", vert_xf(-0.98, 0.955), {"colours": PackedStringArray(["white", "white", "yellow", "yellow", "white", "white", "yellow", "yellow"]),
		"lit": PackedInt32Array([2, 3, 6, 7]), "caption": "SRM BYPASS AND INOPERABLE"})
	put("status_display", vert_xf(-0.838, 0.955), {"caption": "IRM BYPASS AND INOPERABLE\nSTATUS DISPLAY - DIV 1"})
	put("joystick_switch", vert_xf(-1.063, 0.503), {"tag": "IRM BYPASS", "tilt_deg": 62.0, "tilt_dir_deg": 180.0})
	put("joystick_switch", vert_xf(-0.842, 0.502), {"tag": "APRM BYPASS", "tilt_deg": 62.0, "tilt_dir_deg": 180.0})
	put("joystick_switch", vert_xf(1.047, 0.489), {"tag": "RBM BYPASS", "tilt_deg": 62.0, "tilt_dir_deg": 0.0})
	plate("IRM BYPASS", vert_xf(-1.07, 0.56), 0.05, 0.012)
	plate("APRM BYPASS", vert_xf(-0.85, 0.56), 0.05, 0.012)
	put("pilot_light", vert_xf(-1.249, 0.183), {"colour": "green", "lit": true})
	put("pilot_light", vert_xf(-1.209, 0.183), {"colour": "red", "lit": false})
	put("pilot_light", vert_xf(-1.249, 0.143), {"colour": "green", "lit": true})
	put("pilot_light", vert_xf(-1.209, 0.143), {"colour": "red", "lit": true})
	plate("CRD SYSTEM", vert_xf(-1.21, 0.08), 0.08, 0.014)
	plate("RFW CONTROL SYSTEM", vert_xf(1.22, 0.08), 0.10, 0.014)

	# Annunciator boxes, flat on the vertical face (nameplates centred under them, photo 08-34-31/41).
	put("annunciator_box", vert_xf(1.13, 1.205), {"box_name": "ANN PANEL P603-A8", "rows": 6, "cols": 8, "legends": A8_LEGENDS})
	put("annunciator_box", vert_xf(-1.03, 1.217), {"box_name": "ANN PANEL", "rows": 6, "cols": 8})

	# Demarcation lines, traced in the undistorted photo 08-34-31 and projected onto the face through its
	# fitted camera (docs/cgs_design_data.md section 41). Corners carry the panel's small chamfers.
	poly(v, [Vector2(-0.425, 1.448), Vector2(-0.425, 0.495), Vector2(0.45, 0.495), Vector2(0.45, 1.448)], 0.012, false)   # full core display
	poly(v, [Vector2(-0.72, 1.06), Vector2(-0.455, 1.06), Vector2(-0.455, 0.58), Vector2(-0.84, 0.58),
		Vector2(-0.84, 0.79), Vector2(-0.72, 0.79)])                                                                   # SRM A/B monitors
	poly(v, [Vector2(0.475, 1.035), Vector2(0.832, 1.035), Vector2(0.832, 0.57), Vector2(0.475, 0.57)])            # SRM C/D monitors
	poly(v, [Vector2(-1.09, 0.562), Vector2(-0.462, 0.562), Vector2(-0.462, 0.063), Vector2(-0.948, 0.063),
		Vector2(-0.948, 0.445), Vector2(-1.09, 0.445)])                                                                # IRM/APRM/RBM left
	poly(v, [Vector2(0.475, 0.543), Vector2(1.085, 0.543), Vector2(1.085, 0.437), Vector2(0.945, 0.437),
		Vector2(0.945, 0.063), Vector2(0.475, 0.063)])                                                                 # IRM/APRM/RBM right
	poly(v, [Vector2(0.975, 0.0), Vector2(0.975, 0.41), Vector2(1.31, 0.41), Vector2(1.31, 0.95)], 0.012, false)     # RFW control system
	poly(v, [Vector2(0.842, 1.015), Vector2(1.105, 1.015), Vector2(1.105, 0.592), Vector2(0.842, 0.592)])          # standby liquid control


# ---------------------------------------------------------------- desk
# (x, d) from the camera-matched desk plane of photo 08-34-28; ends from the wide photo (+-3 cm).

func _desk() -> void:
	var dk: Callable = desk_xf
	put("rod_select_matrix", desk_xf(0.0, 0.346), {"tag": "ROD SELECT MATRIX", "selected": 92})
	outline(dk, -0.44, 0.012, 0.44, 0.615)
	plate("ROD SELECT", desk_xf(0.0, 0.60), 0.06, 0.014)
	put("pushbutton", desk_xf(-0.223, 0.538), {"colour": "grey"})

	# Left strip (x -0.44..-0.325, d 0.10..0.57): stabilizer valves, accumulator/select, drift, overrides.
	var lx: float = -0.383
	legend_strip(lx, 0.10, 0.57, 0.115, [["STABILIZER VALVES", 0.118], ["ROD DRIFT", 0.32], ["ROD MOTION OVERRIDES", 0.405]])
	put("square_pushbutton", desk_xf(lx - 0.028, 0.155), {"legend": "A VALVES SELECTED", "colour": "grey"})
	put("square_pushbutton", desk_xf(lx + 0.028, 0.155), {"legend": "B VALVES SELECTED", "colour": "white", "lit": true})
	put("square_pushbutton", desk_xf(lx - 0.028, 0.21), {"legend": "VALVE", "colour": "grey"})
	put("square_pushbutton", desk_xf(lx - 0.028, 0.27), {"legend": "ACCUMULATOR TROUBLE", "colour": "yellow"})
	put("square_pushbutton", desk_xf(lx + 0.028, 0.27), {"legend": "SELECT BLOCK", "colour": "yellow"})
	put("guarded_pushbutton", desk_xf(lx - 0.026, 0.365), {"legend": "", "colour": "yellow"})
	put("square_pushbutton", desk_xf(lx + 0.030, 0.365), {"legend": "", "colour": "yellow"})
	put("square_pushbutton", desk_xf(lx, 0.45), {"legend": "CONTINUOUS WITHDRAW", "colour": "grey"})
	put("square_pushbutton", desk_xf(lx - 0.028, 0.525, -0.003), {"legend": "", "colour": "red", "scale": Vector3(1.4, 1.4, 1.1)})
	put("guarded_pushbutton", desk_xf(lx + 0.030, 0.525), {"legend": "CONTINUOUS", "colour": "yellow"})
	plate("CONTINUOUS\nINSERT    WITHDRAW", desk_xf(lx, 0.595), 0.11, 0.026)

	# Right strip (x 0.322..0.432): RDCS status, RPIS status, rod motion blocks, rod motion controls.
	var rx: float = 0.377
	legend_strip(rx, 0.105, 0.575, 0.11, [["RDCS STATUS", 0.12], ["RPIS STATUS", 0.20], ["ROD MOTION BLOCKS", 0.275], ["ROD MOTION CONTROLS", 0.355]])
	put("square_pushbutton", desk_xf(rx - 0.027, 0.155), {"legend": "RDCS INOP", "colour": "yellow"})
	put("square_pushbutton", desk_xf(rx + 0.027, 0.155), {"legend": "RDCS ACTIVITY CONTROL", "colour": "yellow"})
	put("square_pushbutton", desk_xf(rx + 0.027, 0.235), {"legend": "RPIS INOP", "colour": "yellow"})
	put("square_pushbutton", desk_xf(rx - 0.027, 0.31), {"legend": "INSERT BLOCK", "colour": "yellow"})
	put("square_pushbutton", desk_xf(rx + 0.027, 0.31), {"legend": "WITHDRAW BLOCK", "colour": "yellow"})
	put("square_pushbutton", desk_xf(rx + 0.027, 0.395), {"legend": "SETTLE", "colour": "grey"})
	put("square_pushbutton", desk_xf(rx - 0.027, 0.455), {"legend": "INSERT", "colour": "grey"})
	put("square_pushbutton", desk_xf(rx + 0.027, 0.455), {"legend": "WITHDRAW", "colour": "grey"})
	put("guarded_pushbutton", desk_xf(rx - 0.027, 0.525), {"legend": "", "colour": "yellow"})
	put("guarded_pushbutton", desk_xf(rx + 0.027, 0.525), {"legend": "", "colour": "yellow"})
	plate("INSERT   WITHDRAW", desk_xf(rx, 0.597), 0.11, 0.014)

	# Manual scram: collared pushbuttons on the pink plates (in p603_shell.blend), bypass strips behind.
	for side: float in [-1.0, 1.0]:
		var cx: float = 0.60 * side
		var names: Array = ["A1", "B1"] if side < 0 else ["A2", "B2"]
		for k: int in range(2):
			put("collared_pushbutton", desk_xf(cx + (k - 0.5) * 0.10, 0.092, 0.002), {"tag": "REACTOR SCRAM LOGIC " + names[k]})
			plate("REACTOR SCRAM\nLOGIC " + names[k], desk_xf(cx + (k - 0.5) * 0.10, 0.058, 0.002), 0.075, 0.02)
		plate("PUSH BOTH %s/%s TO SCRAM" % names, desk_xf(cx, 0.127, 0.002), 0.13, 0.012)
		indicator_block(desk_xf(0.57 * side, 0.02), 6, 1, ["APRM 1", "APRM 3", "IRM", "", "", ""], "yellow")

	# IRM range select: upper pairs red knobs (d 0.28), lower pairs black knobs (d 0.553).
	var irm: Array = [
		[-0.667, 0.28, "IRM CHANNEL A", "red"], [-0.548, 0.28, "IRM CHANNEL C", "red"],
		[-0.685, 0.553, "IRM CHANNEL E", "black"], [-0.558, 0.553, "IRM CHANNEL G", "black"],
		[0.544, 0.28, "IRM CHANNEL B", "red"], [0.667, 0.28, "IRM CHANNEL D", "red"],
		[0.558, 0.553, "IRM CHANNEL F", "black"], [0.685, 0.553, "IRM CHANNEL H", "black"],
	]
	for it: Array in irm:
		put("irm_range_switch", desk_xf(it[0], it[1]), {"tag": it[2], "knob_colour": it[3], "range_position": 6})
		plate(it[2], desk_xf(it[0], it[1] - 0.10), 0.075, 0.015)
		indicator_block(desk_xf(it[0], it[1] - 0.135), 1, 2, ["", "BYPASS"], "cream")
	poly(dk, [Vector2(-0.715, 0.13), Vector2(-0.49, 0.13), Vector2(-0.49, 0.62), Vector2(-0.715, 0.62)])
	poly(dk, [Vector2(0.49, 0.13), Vector2(0.715, 0.13), Vector2(0.715, 0.62), Vector2(0.49, 0.62)])
	plate("IRM RANGE SELECT", desk_xf(-0.607, 0.168), 0.10, 0.014)
	plate("IRM RANGE SELECT", desk_xf(0.607, 0.168), 0.10, 0.014)

	# SDV system (positions back-projected from photo 08-34-31; lamps and buttons corrected for height).
	poly(dk, [Vector2(0.722, 0.0), Vector2(0.928, 0.0), Vector2(0.97, 0.35), Vector2(0.95, 0.38),
		Vector2(0.77, 0.38), Vector2(0.722, 0.34)])
	plate("SDV SYSTEM", desk_xf(0.826, 0.018), 0.09, 0.018)
	for k: int in range(2):
		var x: float = [0.776, 0.876][k]
		put("pushbutton", desk_xf(x, 0.052), {"colour": "black"})
		plate(["INBOARD TEST\nSIGNAL A", "OUTBOARD TEST\nSIGNAL A"][k], desk_xf(x, 0.03), 0.055, 0.014)
	put("pilot_light", desk_xf(0.763, 0.125), {"colour": "green", "lit": false})
	put("pilot_light", desk_xf(0.806, 0.125), {"colour": "red", "lit": true})
	plate("HEADER VENT", desk_xf(0.785, 0.152), 0.06, 0.011)
	put("pilot_light", desk_xf(0.769, 0.18), {"colour": "green", "lit": false})
	put("pilot_light", desk_xf(0.811, 0.178), {"colour": "red", "lit": true})
	plate("HEADER DRAIN", desk_xf(0.79, 0.206), 0.06, 0.011)
	put("key_lock_switch", desk_xf(0.905, 0.19), {})
	plate("SDV VENT/DRAIN\nBYPASS", desk_xf(0.865, 0.16), 0.05, 0.014)
	for k: int in range(2):
		var x: float = [0.816, 0.919][k]
		put("test_switch_guard", desk_xf(x, 0.345), {"tag": "SDV ATWS TEST " + ["A", "B"][k]})
		plate("ATWS SDV\nTEST", desk_xf(x - 0.01, 0.30), 0.05, 0.014)

	# Scram reset pushbuttons (right of the lower IRM pair).
	for k: int in range(2):
		var x: float = [0.827, 0.922][k]
		var logic: String = ["LOGIC A1/B1", "LOGIC A2/B2"][k]
		put("pushbutton", desk_xf(x, 0.565), {"tag": "REACTOR SCRAM RESET " + logic})
		plate("RESET", desk_xf(x, 0.52), 0.06, 0.016)
		plate("REACTOR SCRAM\n" + logic, desk_xf(x, 0.49), 0.065, 0.019)

	# CRD system (left end) and RFW control (right end), wide photo only.
	poly(dk, [Vector2(-0.77, 0.005), Vector2(-1.28, 0.005), Vector2(-1.03, 0.615), Vector2(-0.77, 0.615)])
	put("joystick_switch", desk_xf(-0.99, 0.05), {"tilt_deg": 8.0, "tilt_dir_deg": 90.0})
	plate("IRM DETECTOR\nDRIVE", desk_xf(-0.93, 0.045), 0.05, 0.014)
	indicator_block(desk_xf(-0.86, 0.235), 4, 6, [], "cream")
	plate("APRM/IRM DETECTOR\nPOSITION", desk_xf(-0.86, 0.335), 0.07, 0.016)
	put("joystick_switch", desk_xf(-0.91, 0.39), {"tilt_deg": 8.0, "tilt_dir_deg": 90.0})
	poly(dk, [Vector2(1.02, 0.0), Vector2(1.02, 0.63)], 0.0, false)
	put("rfw_controller", desk_xf(1.31, 0.065), {"tag": "RFW CONTROL STATION", "scale": Vector3(1.0, 0.8, 1.0)})
	put("j_handle_switch", desk_xf(1.11, 0.52), {"tag": "REACTOR VESSEL LEVEL CONTROL"})
	put("j_handle_switch", desk_xf(1.22, 0.52), {"tag": "REACTOR VESSEL LEVEL CONTROL"})
	# Right end of the desk (photo 08-34-41): RFW manual/auto station, three amber lamps over pushbuttons.
	put("ma_station", desk_xf(1.30, 0.26), {"tag": "RFW MASTER FLOW CONTROLLER"})
	for k: int in range(3):
		var x: float = 1.32 + k * 0.07
		put("square_pilot_light", desk_xf(x, 0.38), {"colour": "amber", "lit": false})
		put("pushbutton", desk_xf(x, 0.45), {})
		plate("RESET", desk_xf(x, 0.415), 0.05, 0.012)
