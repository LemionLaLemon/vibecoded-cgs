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


## Camera bookmarks for the panels named in the plan. Positions are placeholders for layout
## (metres in room coordinates). Panel IDs follow FSAR naming.
const BOOKMARKS: Dictionary = {
	"P601": Vector3(-2.0, 1.4, 0.0),
	"P602": Vector3(0.0, 1.4, 0.0),
	"P603": Vector3(2.0, 1.4, 0.0),
	"P800": Vector3(0.0, 1.4, -4.0),
	"P835": Vector3(-5.0, 1.4, 1.5),
	"P603_WIDE": Vector3(2.0, 1.4, 0.0),
}


static func bookmark(name: String) -> Vector3:
	return BOOKMARKS.get(name, Vector3.ZERO)
