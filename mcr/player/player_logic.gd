class_name PlayerLogic
extends RefCounted
## Walk and look logic for the first-person player (plan Phase 4). Pure math, testable headless.

const MAX_PITCH_DEG: float = 85.0
const WALK_SPEED: float = 2.0   # m/s


## World-space horizontal move vector from input axes and the yaw angle (radians).
static func move_vector(forward: float, strafe: float, yaw: float) -> Vector3:
	var f: Vector3 = Vector3(-sin(yaw), 0.0, -cos(yaw))
	var r: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw))
	var v: Vector3 = f * forward + r * strafe
	if v.length() > 1.0:
		v = v.normalized()
	return v * WALK_SPEED


## Apply mouse delta to yaw and pitch, clamping pitch.
static func look(yaw: float, pitch: float, dx: float, dy: float, sens: float = 0.002) -> Vector2:
	var y: float = yaw - dx * sens
	var p: float = clampf(pitch - dy * sens, deg_to_rad(-MAX_PITCH_DEG), deg_to_rad(MAX_PITCH_DEG))
	return Vector2(y, p)


## Camera bookmarks: view name -> layout element (horseshoe segment or mount) in mcr/room/layout.json.
## ControlRoomShell.view_pose() turns the element into a standing position and a look target.
const BOOKMARKS: Dictionary = {
	"P601": "P601",
	"P602": "P602",
	"P603": "P603",
	"P603_WIDE": "P603_WIDE",
	"P840": "P840",
	"P820": "P820",
	"P800": "P800",
	"P835": "H13-P835",
	"RAD": "UNASSIGNED-RADIATION-MONITORS",
	"RWCU": "UNASSIGNED-RWCU-DRAIN-LEAKAGE",
	"PPC": "UNASSIGNED-PPC-OPS",
}


static func bookmark(name: String) -> String:
	return BOOKMARKS.get(name, name)
