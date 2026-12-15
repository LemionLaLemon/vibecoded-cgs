class_name RecorderLogic
extends RefCounted
## Digital/chart recorder channel buffer (plan Phase 4 recorders). Fixed-length ring buffer per channel.

var capacity: int
var _samples: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _count: int = 0


func _init(n: int = 600) -> void:
	capacity = n
	_samples.resize(n)


func push(v: float) -> void:
	_samples[_next] = v
	_next = (_next + 1) % capacity
	_count = mini(_count + 1, capacity)


func latest() -> float:
	if _count == 0:
		return 0.0
	return _samples[(_next - 1 + capacity) % capacity]


func length() -> int:
	return _count
