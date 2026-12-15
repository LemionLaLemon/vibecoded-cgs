class_name CameraFocus
extends RefCounted
## Smooth focus and zoom toward a panel bookmark (plan Phase 4 player). Pure interpolation.

static func lerp_position(from: Vector3, to: Vector3, t: float) -> Vector3:
	return from.lerp(to, smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0)))


static func smoothstep(e0: float, e1: float, x: float) -> float:
	var t: float = clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
