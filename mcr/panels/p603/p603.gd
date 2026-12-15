@tool
class_name PanelP603
extends Node3D
## H13-P603 reactor control benchboard, built piece by piece from the photos:
##   2026-05-01-08-34-31-968 (whole board; scale 639 px/m on the vertical from the 144 mm DX1000 fronts,
##   cross-checked by the 162 mm SRM edgewise meters),
##   2026-05-01-08-34-28-786 (centre: CRT insert, APRM/RBM, rod select matrix),
##   2026-05-01-08-34-41-856 (right end: SBLC, RPV monitors, SDV, RFW control, ANN PANEL P603-A8),
##   2026-05-01-08-56-44-150 (SRM level/period edgewise meters), 2026-05-01-09-00-20-481 (full core display).
## Vertical positions are (x from the board centre, height h measured up the vertical face from the
## desk junction). Desk positions are (x, d measured from the desk junction towards the operator).
## Shell: p603_shell.blend from tools/blender/panels/p603_shell.py (same profile numbers as below).
## Tagged items carry the tags in mcr/panels/panel_data.gd; untagged items are what the photos show
## but have no plant data yet.

const EQ: String = "res://mcr/equipment/%s/%s.tscn"
const PANEL_ID: String = "H13-P603"

# Profile points shared with tools/blender/panels/p603_shell.py (d back from the desk front, height y)
const DESK_FRONT: Vector2 = Vector2(0.07, 0.945)
const DESK_BACK: Vector2 = Vector2(0.79, 1.085)
const VERT_BASE: Vector2 = Vector2(0.81, 1.100)
const VERT_TOP: Vector2 = Vector2(0.953, 2.460)

const KIND_OF: Dictionary = {
	"edgewise_meter": "meter", "dx1000": "screen", "numac_display": "screen", "crt_monitor": "screen",
	"four_rod_display": "rod_matrix", "full_core_display": "rod_matrix", "rod_select_matrix": "rod_matrix",
	"mode_switch": "key_switch", "key_lock_switch": "key_switch", "collared_pushbutton": "pushbutton",
	"pushbutton": "pushbutton", "square_pushbutton": "pushbutton", "guarded_pushbutton": "pushbutton",
	"irm_range_switch": "switch", "j_handle_switch": "switch", "pistol_grip_switch": "switch",
	"valve_control_switch": "switch", "pilot_light": "lamp", "square_pilot_light": "lamp",
}
const PAINT: Color = Color("8cc6cb")
const INSERT_PAINT: Color = Color("9fd3d6")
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
	var base: Vector3 = Vector3(x, VERT_BASE.y, -VERT_BASE.x)
	return Transform3D(Basis(Vector3.RIGHT, up, n), base + up * h + n * lift)


## Transform on the desk at x and d (m from the desk junction towards the operator). Y points up the slope.
static func desk_xf(x: float, d: float, lift: float = 0.0) -> Transform3D:
	var up: Vector3 = Vector3(0.0, DESK_BACK.y - DESK_FRONT.y, -(DESK_BACK.x - DESK_FRONT.x)).normalized()
	var n: Vector3 = Vector3(0.0, -up.z, up.y)
	var base: Vector3 = Vector3(x, DESK_BACK.y, -DESK_BACK.x)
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


## Black demarcation line from (x0,y0) to (x1,y1) on a face (horizontal or vertical runs).
func line(xf_of: Callable, x0: float, y0: float, x1: float, y1: float) -> void:
	var w: float = 0.006
	rect(xf_of, minf(x0, x1) - w * 0.5, minf(y0, y1) - w * 0.5, maxf(x0, x1) + w * 0.5, maxf(y0, y1) + w * 0.5, LINE_BLACK, 0.0012)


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


## Small black block of square backlit indicators (SRM STATUS, CRD bypass blocks).
func indicator_block(xf: Transform3D, cols: int, rows: int, legends: Array, colour: String) -> void:
	var pitch: float = 0.022
	var frame: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(cols * pitch + 0.012, rows * pitch + 0.012, 0.012)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(0.07, 0.07, 0.075)
	bm.material = m
	frame.mesh = bm
	frame.transform = xf * Transform3D(Basis(), Vector3(0, 0, 0.006))
	add_child(frame)
	for r: int in range(rows):
		for c: int in range(cols):
			var i: int = r * cols + c
			var local: Transform3D = Transform3D(Basis().scaled(Vector3(0.55, 0.55, 0.55)),
				Vector3((c - (cols - 1) * 0.5) * pitch, ((rows - 1) * 0.5 - r) * pitch, 0.008))
			put("square_pushbutton", xf * local, {"legend": legends[i] if i < legends.size() else "", "colour": colour})


## Black legend strip on the desk (STABILIZER VALVES / RDCS STATUS columns) with white section titles.
func legend_strip(x: float, d0: float, d1: float, w: float, titles: Array) -> void:
	rect(desk_xf, x - w * 0.5, d0, x + w * 0.5, d1, Color(0.09, 0.09, 0.1), 0.002)
	for t: Array in titles:
		var l: Label3D = Label3D.new()
		l.text = t[0]
		l.font_size = 26
		l.pixel_size = 0.00022
		l.modulate = Color(0.92, 0.92, 0.92)
		l.outline_size = 0
		l.transform = desk_xf(x, t[1], 0.0045)
		add_child(l)


# ---------------------------------------------------------------- vertical section
# Positions: x = (px - 744) / 639, h = (770 - py) / 639 in photo 08-34-31 (1600 px wide copy).

func _vertical() -> void:
	var v: Callable = vert_xf
	# Full core display above the CRT insert (octagon bottom at h 0.39, ~0.82 m across).
	put("full_core_display", vert_xf(0.0, 0.80), {"tag": "FULL CORE DISPLAY"}, "FullCoreDisplay")
	plate("APRM CHANNELS 1 & 3\nAPRM-MON-ODA1", vert_xf(-0.36, 0.42), 0.085, 0.024)
	plate("APRM CHANNELS 2 & 4\nAPRM-MON-ODA2", vert_xf(0.36, 0.42), 0.085, 0.024)

	# CRT insert: lighter raised plate with the RWM CRT, bypass key switch and four rod display.
	rect(v, -0.165, 0.13, 0.17, 0.385, INSERT_PAINT, 0.004)
	put("crt_monitor", vert_xf(0.0, 0.29, 0.005), {"tag": "PPC-CRT-RWM"})
	plate("PPC-CRT-RWM\nRMW OPERATORS CONSOLE", vert_xf(0.0, 0.18, 0.005), 0.10, 0.024)
	put("key_lock_switch", vert_xf(-0.044, 0.145, 0.005), {"tag": "RWM BYPASS SWITCH", "positions": PackedStringArray(["NORMAL", "BYPASS"])})
	plate("NORMAL BYPASS", vert_xf(-0.044, 0.172, 0.005), 0.05, 0.012)
	plate("RWM\nBYPASS SWITCH", vert_xf(-0.044, 0.118, 0.005), 0.05, 0.018)
	put("four_rod_display", vert_xf(0.061, 0.162, 0.005), {"tag": "FOUR ROD DISPLAY"})
	plate("FOUR ROD DISPLAY", vert_xf(0.061, 0.115, 0.005), 0.06, 0.013)
	put("mode_switch", vert_xf(-0.04, 0.055), {"tag": "REACTOR MODE", "position_index": 3})
	plate("REACTOR MODE", vert_xf(-0.04, 0.105), 0.055, 0.013)

	# NUMAC displays either side of the insert.
	put("numac_display", vert_xf(-0.30, 0.29), {"tag": "APRM-MON-ODA1", "title": "AVERAGE POWER RANGE MONITOR", "channel_name": "APRM 1", "value": 101.3})
	put("numac_display", vert_xf(0.30, 0.29), {"tag": "APRM-MON-ODA2", "title": "AVERAGE POWER RANGE MONITOR", "channel_name": "APRM 2", "value": 98.7})
	put("numac_display", vert_xf(-0.28, 0.083), {"tag": "RBM-MON-ODA/A", "title": "ROD BLOCK MONITOR", "mode": "rbm", "channel_name": "RBM A", "value": 0.0})
	put("numac_display", vert_xf(0.29, 0.083), {"tag": "RBM-MON-ODA/B", "title": "ROD BLOCK MONITOR", "mode": "rbm", "channel_name": "RBM B", "value": 0.0})
	plate("RBM CHANNEL A\nRBM-MON-ODA/A", vert_xf(-0.38, 0.188), 0.07, 0.02)
	plate("RBM CHANNEL B\nRBM-MON-ODA/B", vert_xf(0.40, 0.188), 0.07, 0.02)

	# DX1000 readouts (IRM/APRM/RBM monitors row and the SRM recorders above).
	put("dx1000", vert_xf(-0.76, 0.21), {"channels": PackedStringArray(["APRM 1"]), "units": PackedStringArray(["%"]), "values": PackedFloat32Array([101.4]), "card_lines": PackedStringArray(["IRM A", "IRM E", "APRM 1", ""])})
	put("dx1000", vert_xf(-0.55, 0.21), {"tag": "IRM-LR-603C", "channels": PackedStringArray(["APRM 3", "RBM A"]), "values": PackedFloat32Array([105.8, 0.0]), "card_lines": PackedStringArray(["IRM C", "IRM G", "APRM 3", "RBM A"])})
	put("dx1000", vert_xf(0.56, 0.22), {"channels": PackedStringArray(["APRM 4", "RBM B"]), "values": PackedFloat32Array([101.6, 0.0]), "card_lines": PackedStringArray(["IRM B", "IRM F", "APRM 4", "RBM B"])})
	put("dx1000", vert_xf(0.76, 0.22), {"channels": PackedStringArray(["APRM 2"]), "units": PackedStringArray(["%"]), "values": PackedFloat32Array([99.1]), "card_lines": PackedStringArray(["IRM D", "IRM H", "APRM 2", ""])})
	plate("IRM/APRM/RBM MONITORS", vert_xf(-0.65, 0.025), 0.11, 0.015)
	plate("IRM/APRM/RBM MONITORS", vert_xf(0.66, 0.025), 0.11, 0.015)
	put("dx1000", vert_xf(-0.76, 0.57), {"channels": PackedStringArray(["SRM A", "SRM B"]), "units": PackedStringArray(["CPS", "CPS"]), "values": PackedFloat32Array([0.0, 0.0])})
	put("dx1000", vert_xf(0.73, 0.56), {"channels": PackedStringArray(["SRM C", "SRM D"]), "units": PackedStringArray(["CPS", "CPS"]), "values": PackedFloat32Array([0.0, 0.0])})

	# SRM level (log CPS) and period edgewise pairs, A/B left and C/D right (photo 08-56-44).
	var level: Dictionary = {"log_scale": true, "min_value": -1.0, "max_value": 6.0, "unit_text": "COUNTS PER SECOND", "value": 0.5}
	var period: Dictionary = {"min_value": 0.0, "max_value": 100.0, "major_step": 20.0, "unit_text": "PERIOD SECONDS", "value": 100.0,
		"bands": [Vector3(0, 15, 0), Vector3(15, 30, 1), Vector3(30, 60, 2)] as Array[Vector3]}
	edgewise_pair(-0.56, 0.82, ["SRM-LCRM-600A", "SRM-LCRM-600B"], level, "A    B\nLEVEL")
	edgewise_pair(-0.52, 0.58, ["SRM-LI-601A", "SRM-LI-601B"], period, "A    B\nPERIOD")
	edgewise_pair(0.54, 0.81, ["SRM-LCRM-600C", "SRM-LCRM-600D"], level, "C    D\nLEVEL")
	edgewise_pair(0.53, 0.58, ["SRM-LI-601C", "SRM-LI-601D"], period, "C    D\nPERIOD")
	var srm_status: Array = ["UPSC TRIP", "UPSC TRIP", "PERIOD", "PERIOD", "DNSC BYPASS", "DNSC BYPASS"]
	indicator_block(vert_xf(-0.71, 0.82), 2, 3, srm_status, "white")
	plate("A   B\nSRM STATUS", vert_xf(-0.71, 0.745), 0.055, 0.02)
	indicator_block(vert_xf(0.76, 0.81), 2, 3, srm_status, "white")
	plate("C   D\nSRM STATUS", vert_xf(0.76, 0.735), 0.055, 0.02)
	plate("SRM A/B MONITORS", vert_xf(-0.64, 0.945), 0.09, 0.014)
	plate("SRM C/D MONITORS", vert_xf(0.62, 0.935), 0.09, 0.014)

	# Scram group / backup scram indicators at the top corners (4 white + 2 amber, photo 08-34-31).
	for side: float in [-1.0, 1.0]:
		var cx: float = -0.74 if side < 0 else 0.71
		for k: int in range(4):
			put("square_pilot_light", vert_xf(cx + (k - 1.5) * 0.032, 1.10), {"colour": "white", "lit": true})
		put("square_pilot_light", vert_xf(cx - 0.017, 1.035), {"colour": "amber", "lit": false})
		put("square_pilot_light", vert_xf(cx + 0.017, 1.035), {"colour": "amber", "lit": false})
		plate("SCRAM GROUP SOLENOIDS", vert_xf(cx, 1.069), 0.10, 0.012)
		plate("BACKUP SCRAM SYSTEM", vert_xf(cx, 1.005), 0.09, 0.012)

	# Standby liquid control section (right).
	outline(v, 0.80, 0.48, 1.15, 0.95)
	plate("STANDBY LIQUID CONTROL", vert_xf(0.975, 0.91), 0.17, 0.022)
	put("edgewise_meter", vert_xf(0.90, 0.73), {"unit_text": "PERCENT"})
	for k: int in range(2):
		put("edgewise_meter", vert_xf(1.08 + (k - 0.5) * 0.047, 0.73), {"unit_text": "PSIG", "max_value": 1500.0, "major_step": 300.0})
	for k: int in range(3):
		put("pilot_light", vert_xf(0.97, 0.78 - k * 0.05), {"colour": "green", "lit": true})
		put("pilot_light", vert_xf(1.01, 0.78 - k * 0.05), {"colour": "red", "lit": false})
	put("pilot_light", vert_xf(0.94, 0.58), {"colour": "green", "lit": true})
	put("pilot_light", vert_xf(0.98, 0.58), {"colour": "red", "lit": false})
	put("pilot_light", vert_xf(1.03, 0.58), {"colour": "green", "lit": true})
	put("pilot_light", vert_xf(1.07, 0.58), {"colour": "red", "lit": false})
	put("key_lock_switch", vert_xf(0.96, 0.52), {"positions": PackedStringArray(["OFF", "START"])})
	put("key_lock_switch", vert_xf(1.06, 0.52), {"positions": PackedStringArray(["OFF", "START"])})

	# RPV monitors (red-outlined box, right end).
	rect(v, 1.09, 0.36, 1.29, 0.83, Color(0.6, 0.12, 0.1), 0.0008)
	rect(v, 1.10, 0.37, 1.28, 0.82, PAINT, 0.0012)
	plate("RPV MONITORS", vert_xf(1.19, 0.80), 0.08, 0.013)
	for k: int in range(3):
		put("edgewise_meter", vert_xf(1.19 + (k - 1) * 0.047, 0.69), {"unit_text": "INCHES", "max_value": 60.0, "major_step": 10.0})
	put("edgewise_meter", vert_xf(1.15, 0.46), {"unit_text": "PSIG", "max_value": 1200.0, "major_step": 200.0})
	put("edgewise_meter", vert_xf(1.22, 0.46), {"unit_text": "PSIG", "max_value": 1200.0, "major_step": 200.0})

	# RFW control system readouts (right of the IRM/APRM row).
	put("dx1000", vert_xf(0.99, 0.22), {"channels": PackedStringArray(["TOTAL STEAM FLOW", "TOTAL FEED FLOW"]), "units": PackedStringArray(["MLB/HR", "MLB/HR"]), "values": PackedFloat32Array([14.73, 15.44]), "decimals": 2})
	put("dx1000", vert_xf(1.18, 0.22), {"channels": PackedStringArray(["SPEED", "SPEED"]), "units": PackedStringArray(["RPM", "RPM"]), "values": PackedFloat32Array([39.61, 36.39]), "decimals": 2})

	# Left end: bypass blocks and the APRM/IRM joystick switches.
	indicator_block(vert_xf(-1.10, 0.88), 3, 2, [], "yellow")
	indicator_block(vert_xf(-0.94, 0.88), 3, 2, [], "white")
	for x: float in [-1.0, -0.80, 0.97]:
		put("j_handle_switch", vert_xf(x, 0.39), {"scale": Vector3(0.6, 0.6, 0.6)})
	put("pilot_light", vert_xf(-1.14, 0.13), {"colour": "green", "lit": true})
	put("pilot_light", vert_xf(-1.10, 0.13), {"colour": "red", "lit": false})
	put("pilot_light", vert_xf(-1.14, 0.09), {"colour": "green", "lit": true})
	put("pilot_light", vert_xf(-1.10, 0.09), {"colour": "red", "lit": true})
	plate("CRD SYSTEM", vert_xf(-1.12, 0.025), 0.08, 0.016)
	plate("RFW CONTROL SYSTEM", vert_xf(1.15, 0.025), 0.10, 0.016)

	# Annunciator boxes at the top corners, tilted forward (ANN PANEL P603-A8 right, photo 08-34-41).
	var tilt: Basis = Basis(Vector3.RIGHT, deg_to_rad(-12.0))
	var a8: Node3D = put("annunciator_box", vert_xf(1.27, 1.15), {"box_name": "ANN PANEL P603-A8", "rows": 6, "cols": 8, "legends": A8_LEGENDS})
	a8.transform.basis = a8.transform.basis * tilt
	var al: Node3D = put("annunciator_box", vert_xf(-1.27, 1.15), {"box_name": "ANN PANEL", "rows": 6, "cols": 8})
	al.transform.basis = al.transform.basis * tilt

	# Demarcation lines (photo 08-34-31).
	outline(v, -0.44, 0.39, 0.43, 1.25)          # full core display area
	outline(v, -0.84, 0.47, -0.44, 0.97)         # SRM A/B monitors
	outline(v, 0.44, 0.48, 0.79, 0.96)           # SRM C/D monitors
	outline(v, -1.05, 0.02, -0.44, 0.44)         # IRM/APRM/RBM monitors left
	outline(v, 0.45, 0.02, 0.89, 0.44)           # IRM/APRM/RBM monitors right


# ---------------------------------------------------------------- desk
# Positions: x from the photo at the local desk scale (650 px/m at the junction, ~800 at the front),
# d = depth from the junction (0 at y 785, 0.70 at the steel edge, y 1170) in photo 08-34-31.

func _desk() -> void:
	var dk: Callable = desk_xf
	# Rod select matrix and its outlined centre section.
	put("rod_select_matrix", desk_xf(0.0, 0.30), {"tag": "ROD SELECT MATRIX", "selected": 92})
	outline(dk, -0.56, 0.02, 0.56, 0.68)
	plate("ROD SELECT", desk_xf(0.0, 0.66), 0.06, 0.016)

	# Left strip: stabilizer valves, accumulator / rod selection, rod drift, rod motion overrides.
	legend_strip(-0.41, 0.06, 0.56, 0.15, [["STABILIZER VALVES", 0.075], ["ROD DRIFT", 0.30], ["ROD MOTION OVERRIDES", 0.385]])
	put("square_pushbutton", desk_xf(-0.45, 0.11), {"legend": "A VALVES SELECTED", "colour": "grey"})
	put("square_pushbutton", desk_xf(-0.37, 0.11), {"legend": "B VALVES SELECTED", "colour": "white", "lit": true})
	put("square_pushbutton", desk_xf(-0.45, 0.18), {"legend": "VALVE", "colour": "grey"})
	put("square_pushbutton", desk_xf(-0.45, 0.25), {"legend": "ACCUMULATOR TROUBLE", "colour": "yellow"})
	put("square_pushbutton", desk_xf(-0.37, 0.25), {"legend": "SELECT BLOCK", "colour": "yellow"})
	put("guarded_pushbutton", desk_xf(-0.45, 0.34), {"legend": "", "colour": "yellow"})
	put("square_pushbutton", desk_xf(-0.37, 0.34), {"legend": "", "colour": "yellow"})
	put("square_pushbutton", desk_xf(-0.41, 0.43), {"legend": "CONTINUOUS WITHDRAW", "colour": "grey"})
	put("square_pushbutton", desk_xf(-0.45, 0.51, -0.004), {"legend": "", "colour": "red", "scale": Vector3(1.4, 1.4, 1.2)})
	put("guarded_pushbutton", desk_xf(-0.37, 0.51), {"legend": "CONTINUOUS", "colour": "yellow"})
	plate("CONTINUOUS\nINSERT    WITHDRAW", desk_xf(-0.41, 0.585), 0.11, 0.026)

	# Right strip: RDCS status, RPIS status, rod motion blocks, rod motion controls.
	legend_strip(0.35, 0.06, 0.56, 0.14, [["RDCS STATUS", 0.075], ["RPIS STATUS", 0.15], ["ROD MOTION BLOCKS", 0.22], ["ROD MOTION CONTROLS", 0.295]])
	put("square_pushbutton", desk_xf(0.315, 0.105), {"legend": "RDCS INOP", "colour": "yellow"})
	put("square_pushbutton", desk_xf(0.385, 0.105), {"legend": "RDCS ACTIVITY CONTROL", "colour": "yellow"})
	put("square_pushbutton", desk_xf(0.385, 0.18), {"legend": "RPIS INOP", "colour": "yellow"})
	put("square_pushbutton", desk_xf(0.315, 0.255), {"legend": "INSERT BLOCK", "colour": "yellow"})
	put("square_pushbutton", desk_xf(0.385, 0.255), {"legend": "WITHDRAW BLOCK", "colour": "yellow"})
	put("square_pushbutton", desk_xf(0.385, 0.33), {"legend": "SETTLE", "colour": "grey"})
	put("square_pushbutton", desk_xf(0.315, 0.42), {"legend": "INSERT", "colour": "grey"})
	put("square_pushbutton", desk_xf(0.385, 0.42), {"legend": "WITHDRAW", "colour": "grey"})
	put("guarded_pushbutton", desk_xf(0.315, 0.51), {"legend": "", "colour": "yellow"})
	put("guarded_pushbutton", desk_xf(0.385, 0.51), {"legend": "", "colour": "yellow"})
	plate("INSERT    WITHDRAW", desk_xf(0.35, 0.585), 0.10, 0.016)

	# Manual scram: collared pushbuttons on pink plates (A1/B1 left, A2/B2 right).
	for side: float in [-1.0, 1.0]:
		var cx: float = -0.53 if side < 0 else 0.52
		rect(dk, cx - 0.10, 0.02, cx + 0.10, 0.11, SCRAM_PINK, 0.001)
		var names: Array = ["A1", "B1"] if side < 0 else ["A2", "B2"]
		for k: int in range(2):
			put("collared_pushbutton", desk_xf(cx + (k - 0.5) * 0.085, 0.065, 0.002), {"tag": "REACTOR SCRAM LOGIC " + names[k]})
			plate("REACTOR SCRAM\nLOGIC " + names[k], desk_xf(cx + (k - 0.5) * 0.085, 0.03, 0.002), 0.07, 0.02)
		plate("PUSH BOTH %s/%s TO SCRAM" % names, desk_xf(cx, 0.099, 0.002), 0.12, 0.014)
		indicator_block(desk_xf(cx - 0.16 * side, 0.015), 6, 1, ["APRM 1", "APRM 3", "IRM", "", "", ""], "yellow")

	# IRM range select: upper pair red knobs, lower pair black knobs (photo 08-34-31).
	var irm: Array = [
		[-0.64, 0.26, "IRM CHANNEL A", "red"], [-0.52, 0.26, "IRM CHANNEL C", "red"],
		[-0.73, 0.57, "IRM CHANNEL E", "black"], [-0.59, 0.57, "IRM CHANNEL G", "black"],
		[0.50, 0.26, "IRM CHANNEL B", "red"], [0.63, 0.26, "IRM CHANNEL D", "red"],
		[0.55, 0.57, "IRM CHANNEL F", "black"], [0.68, 0.57, "IRM CHANNEL H", "black"],
	]
	for it: Array in irm:
		put("irm_range_switch", desk_xf(it[0], it[1], 0.0), {"tag": it[2], "knob_colour": it[3], "range_position": 6, "scale": Vector3(0.8, 0.8, 1.0)})
		plate(it[2], desk_xf(it[0], it[1] - 0.085), 0.065, 0.015)
		indicator_block(desk_xf(it[0], it[1] - 0.12), 1, 2, ["", "BYPASS"], "white")
	outline(dk, -0.70, 0.13, -0.46, 0.36)
	outline(dk, 0.44, 0.13, 0.69, 0.36)
	plate("IRM RANGE SELECT", desk_xf(-0.58, 0.14), 0.10, 0.015)
	plate("IRM RANGE SELECT", desk_xf(0.565, 0.14), 0.10, 0.015)

	# SDV system section (right).
	outline(dk, 0.62, 0.02, 0.97, 0.36)
	plate("SDV SYSTEM", desk_xf(0.78, 0.045), 0.09, 0.02)
	put("pushbutton", desk_xf(0.69, 0.10), {})
	put("pushbutton", desk_xf(0.82, 0.10), {})
	put("pilot_light", desk_xf(0.69, 0.16), {"colour": "green", "lit": true})
	put("pilot_light", desk_xf(0.73, 0.155), {"colour": "red", "lit": false})
	put("pilot_light", desk_xf(0.69, 0.205), {"colour": "green", "lit": true})
	put("pilot_light", desk_xf(0.73, 0.20), {"colour": "red", "lit": false})
	put("key_lock_switch", desk_xf(0.86, 0.18), {})
	put("guarded_pushbutton", desk_xf(0.74, 0.29), {"colour": "amber"})
	put("guarded_pushbutton", desk_xf(0.87, 0.29), {"colour": "amber"})

	# Scram reset pushbuttons (right, front).
	for k: int in range(2):
		var x: float = 0.84 + k * 0.10
		var logic: String = ["LOGIC A1/B1", "LOGIC A2/B2"][k]
		put("pushbutton", desk_xf(x, 0.56), {"tag": "REACTOR SCRAM RESET " + logic})
		plate("RESET", desk_xf(x, 0.51), 0.06, 0.017)
		plate("REACTOR SCRAM\n" + logic, desk_xf(x, 0.475), 0.065, 0.02)

	# CRD system (left end).
	put("j_handle_switch", desk_xf(-0.87, 0.05), {})
	indicator_block(desk_xf(-0.80, 0.19), 4, 6, [], "yellow")
	put("j_handle_switch", desk_xf(-0.91, 0.33), {})
	outline(dk, -1.20, 0.02, -0.76, 0.68)

	# RFW control system (right end): level control J-handles, high-level seal-in resets.
	outline(dk, 1.00, 0.02, 1.45, 0.68)
	put("j_handle_switch", desk_xf(1.08, 0.52), {"tag": "REACTOR VESSEL LEVEL CONTROL"})
	put("j_handle_switch", desk_xf(1.19, 0.52), {"tag": "REACTOR VESSEL LEVEL CONTROL"})
	for k: int in range(2):
		var x: float = 1.28 + k * 0.09
		put("square_pilot_light", desk_xf(x, 0.40), {"colour": "amber", "lit": false})
		put("pushbutton", desk_xf(x, 0.50), {})
		plate("RESET", desk_xf(x, 0.455), 0.05, 0.015)
