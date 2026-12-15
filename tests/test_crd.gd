extends RefCounted
## Control rod scram travel (sim/control/crd_scram.gd).


func test_full_insertion_within_plan_limit(t: Object) -> void:
	var tt: float = CrdScram.time_to_full_in(float(CrdScram.NOTCH_FULL_OUT))
	t.check(tt < 7.0, "full-out rod reaches full insertion in under 7 s (%s s)" % tt)


func test_scram_monotone_and_ends_full_in(t: Object) -> void:
	var a: float = CrdScram.notch_at(1.0, 48.0)
	var b: float = CrdScram.notch_at(2.0, 48.0)
	t.check(b < a and a < 48.0, "rod moves inward monotonically during scram")
	t.check_near(CrdScram.notch_at(100.0, 48.0), 0.0, 1e-9, "rod ends at full in")
	t.check_near(CrdScram.notch_at(0.0, 30.0), 30.0, 1e-9, "no motion at t = 0")
