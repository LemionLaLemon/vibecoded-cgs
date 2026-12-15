class_name AnalogMeterLogic
extends RefCounted
## Edgewise meter response: linear scale mapping and a critically damped needle (plan Phase 4).
## Angles are in radians measured from the zero position; the sweep covers the scale arc.

var min_value: float
var max_value: float
var sweep: float
var needle_angle: float = 0.0
var _velocity: float = 0.0
var damping_hz: float = 2.0


func _init(lo: float, hi: float, arc_rad: float = 1.6) -> void:
	min_value = lo
	max_value = hi
	sweep = arc_rad


func value_to_angle(v: float) -> float:
	var f: float = clampf((v - min_value) / (max_value - min_value), 0.0, 1.0)
	return f * sweep


## Critically damped spring towards the target angle. Stable for dt <= 1/60 s at these gains.
func advance(target_value: float, dt: float) -> void:
	var target: float = value_to_angle(target_value)
	var w: float = TAU * damping_hz
	var acc: float = w * w * (target - needle_angle) - 2.0 * w * _velocity
	_velocity += acc * dt
	needle_angle += _velocity * dt
