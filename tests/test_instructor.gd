extends RefCounted
## Instructor state save and load, and trend channels (ui/instructor_state.gd).


func test_snapshot_round_trip(t: Object) -> void:
	var a: InstructorState = InstructorState.new()
	a.sim_time = 1234.5
	a.preset_id = "IC-04"
	a.rod_in = 0.3
	a.xe = 0.7
	a.sm = 0.2
	var path: String = "user://test_snapshot.json"
	t.check(a.save(path), "snapshot saved")
	var b: InstructorState = InstructorState.new()
	t.check(b.load_from(path), "snapshot loaded")
	t.check_near(b.sim_time, 1234.5, 1e-6, "sim time round-trips")
	t.check(b.preset_id == "IC-04", "preset id round-trips")
	t.check_near(b.rod_in, 0.3, 1e-6, "rod insertion round-trips")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_load_rejects_bad_file(t: Object) -> void:
	var s: InstructorState = InstructorState.new()
	t.check(not s.load_from("user://does_not_exist.json"), "missing file rejected")
	t.check(not s.from_dict({"sim_time": 1.0}), "incomplete dictionary rejected")


func test_trend_channels(t: Object) -> void:
	var s: InstructorState = InstructorState.new()
	s.channel("RPV_LEVEL").push(540.0)
	s.channel("RPV_LEVEL").push(541.0)
	t.check(s.channel("RPV_LEVEL").length() == 2, "channel keeps samples")
	t.check_near(s.channel("RPV_LEVEL").latest(), 541.0, 1e-6, "channel latest value")
