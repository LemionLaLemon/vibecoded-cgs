class_name MalfunctionTrigger
extends RefCounted
## Instructor malfunction scheduler (plan Phase 6). Events from TransientCatalog are queued at a simulated time
## and fire in time order when advance() passes their time. Firing only records the event; the plant response
## is not simulated yet.

var _queue: Array = []   # entries: {"time": float, "id": String}
var fired: Array = []


func schedule(event_id: String, at_time: float) -> bool:
	if TransientCatalog.find(event_id).is_empty():
		return false
	_queue.append({"time": at_time, "id": event_id})
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] < b["time"])
	return true


func cancel_all() -> void:
	_queue.clear()


func pending() -> int:
	return _queue.size()


## Returns the ids fired in (sim_time_prev, sim_time_now].
func advance(sim_time_now: float) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	while not _queue.is_empty() and _queue[0]["time"] <= sim_time_now:
		var e: Dictionary = _queue.pop_front()
		out.append(e["id"])
		fired.append(e)
	return out
