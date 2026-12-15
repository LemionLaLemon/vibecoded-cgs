extends SceneTree
## Headless test runner for the CGS simulator.
##
## Run with:
##   godot --headless --path /home/lemion/Documents/egs --script res://tests/run_tests.gd
##
## Exit code 0 = all tests passed, 1 = at least one failure.
## Test files are discovered by name: any res://tests/test_*.gd that
## extends RefCounted and exposes methods prefixed with "test_".

var _passed: int = 0
var _failed: int = 0
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	print("== CGS headless test runner ==")
	_run_all()
	print("")
	print("Passed: %d  Failed: %d" % [_passed, _failed])
	for msg: String in _failures:
		print("  FAIL: %s" % msg)
	quit(1 if _failed > 0 else 0)


func _run_all() -> void:
	_run_self_check()

	var dir: DirAccess = DirAccess.open("res://tests")
	if dir == null:
		_record_fail("could not open res://tests")
		return
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for file_name: String in files:
		if not file_name.begins_with("test_") or not file_name.ends_with(".gd"):
			continue
		var script: GDScript = load("res://tests/" + file_name) as GDScript
		if script == null or not script.can_instantiate():
			_record_fail("%s failed to load (parse error?)" % file_name)
			continue
		# Suites extend RefCounted, so they are freed when this scope ends.
		var suite: RefCounted = script.new()
		for method: Dictionary in script.get_script_method_list():
			var mname: String = method["name"]
			if not mname.begins_with("test_"):
				continue
			print("[%s] %s" % [file_name, mname])
			suite.call(mname, self)


## Assertion helpers. Test suites receive this runner as an argument.
func check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_record_fail(message)


func check_near(actual: float, expected: float, tol: float, message: String) -> void:
	var ok: bool = absf(actual - expected) <= tol
	check(ok, "%s (expected %s +/- %s, got %s)" % [message, expected, tol, actual])


func _record_fail(message: String) -> void:
	_failed += 1
	_failures.append(message)
	printerr("FAIL: " + message)


func _run_self_check() -> void:
	# Confirms the runner itself works before any simulation tests exist.
	check(1 + 1 == 2, "runner arithmetic self-check")
	check_near(0.1 + 0.2, 0.3, 1e-12, "runner float tolerance self-check")
