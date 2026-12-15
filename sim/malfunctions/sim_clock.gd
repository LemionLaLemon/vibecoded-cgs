class_name SimClock
extends RefCounted
## Instructor time acceleration (plan Phase 6): pause, 1x, 2x, 5x, 10x. Converts real elapsed time to
## simulated time. Pure logic.

const RATES: Array = [0.0, 1.0, 2.0, 5.0, 10.0]
const RATE_NAMES: PackedStringArray = ["pause", "1x", "2x", "5x", "10x"]

var rate_index: int = 1
var sim_time: float = 0.0


func set_rate(name: String) -> bool:
	var i: int = RATE_NAMES.find(name)
	if i < 0:
		return false
	rate_index = i
	return true


func advance(real_dt: float) -> float:
	var dt_sim: float = real_dt * float(RATES[rate_index])
	sim_time += dt_sim
	return dt_sim
