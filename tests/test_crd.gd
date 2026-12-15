extends RefCounted
## Control rod scram travel (sim/control/crd_scram.gd).


func test_full_insertion_within_plan_limit(t: Object) -> void:
	var tt: float = CrdScram.time_to_full_in(float(CrdScram.NOTCH_FULL_OUT))
	t.check(tt < 7.0, "full-out rod reaches full insertion in under 7 s (%s s)" % tt)


func test_tabulated_points_match_tech_spec(t: Object) -> void:
	t.check_near(CrdScram.time_to_notch(45.0), 0.430, 1e-9, "notch 45 at 0.430 s (TS 3.1.4 Table 3.1.4-1)")
	t.check_near(CrdScram.time_to_notch(39.0), 0.868, 1e-9, "notch 39 at 0.868 s")
	t.check_near(CrdScram.time_to_notch(25.0), 1.936, 1e-9, "notch 25 at 1.936 s")
	t.check_near(CrdScram.time_to_notch(5.0), 3.497, 1e-9, "notch 5 at 3.497 s")
	t.check(CrdScram.time_to_notch(0.0) > 3.497, "notch 00 is after notch 5 (extrapolated)")


func test_scram_monotone_and_ends_full_in(t: Object) -> void:
	var a: float = CrdScram.notch_at(1.0, 48.0)
	var b: float = CrdScram.notch_at(2.0, 48.0)
	t.check(b < a and a < 48.0, "rod moves inward monotonically during scram")
	t.check_near(CrdScram.notch_at(100.0, 48.0), 0.0, 1e-9, "rod ends at full in")
	t.check_near(CrdScram.notch_at(0.0, 30.0), 30.0, 1e-9, "no motion at t = 0")
