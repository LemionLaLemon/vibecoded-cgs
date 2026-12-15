class_name InstructorState
extends RefCounted
## Instructor state save and load (plan Phase 6): snapshot of the simulation inputs and time, written as
## JSON to user:// (Godot's per-user data folder). Trend channels keep the last N samples.

const SAVE_PATH: String = "user://ic_snapshot.json"

var sim_time: float = 0.0
var preset_id: String = "IC-05"
var rod_in: float = 0.1000977
var xe: float = 0.5
var sm: float = 0.3
var trends: Dictionary = {}


func channel(name: String) -> RecorderLogic:
	if not trends.has(name):
		trends[name] = RecorderLogic.new(600)
	return trends[name]


func to_dict() -> Dictionary:
	return {"sim_time": sim_time, "preset_id": preset_id, "rod_in": rod_in, "xe": xe, "sm": sm}


func from_dict(d: Dictionary) -> bool:
	if not (d.has("sim_time") and d.has("preset_id") and d.has("rod_in") and d.has("xe") and d.has("sm")):
		return false
	sim_time = float(d["sim_time"])
	preset_id = String(d["preset_id"])
	rod_in = float(d["rod_in"])
	xe = float(d["xe"])
	sm = float(d["sm"])
	return true


func save(path: String = SAVE_PATH) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	return true


func load_from(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	return from_dict(parsed)
