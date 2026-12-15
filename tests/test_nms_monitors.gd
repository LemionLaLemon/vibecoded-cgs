extends RefCounted
## LPRM, APRM, IRM and SRM logic (sim/safety/nms_monitors.gd). FSAR 7.2 and 7.6 values.


func test_detector_counts_match_fsar(t: Object) -> void:
	t.check(NmsMonitors.LPRM_STRINGS == 43 and NmsMonitors.LPRM_LEVELS_PER_STRING == 4, "43 LPRM strings, four levels")
	t.check(NmsMonitors.LPRM_COUNT == 172, "172 LPRM detectors")
	t.check(NmsMonitors.IRM_COUNT == 8 and NmsMonitors.SRM_COUNT == 4 and NmsMonitors.APRM_COUNT == 4, "8 IRM, 4 SRM, 4 APRM channels")


func test_lprm_downscale_and_upscale_limits(t: Object) -> void:
	t.check(NmsMonitors.lprm_status(1.0) == "DOWNSCALE", "reading below 2 % is downscale")
	t.check(NmsMonitors.lprm_status(50.0) == "OK", "mid-scale reading is in range")
	t.check(NmsMonitors.lprm_status(100.0) == "UPSCALE", "reading at 100 % is upscale")


func test_aprm_averages_only_in_range_unbypassed_lprms(t: Object) -> void:
	var readings: PackedFloat64Array = PackedFloat64Array([60.0, 80.0, 1.0, 100.0, 40.0])
	var byp: Array[bool] = [false, false, false, false, true]
	var r: Dictionary = NmsMonitors.aprm_average(readings, byp)
	# Inputs used: 60 and 80. Index 2 is downscale, index 3 is upscale, index 4 is bypassed.
	t.check(int(r["count"]) == 2, "two valid inputs used")
	t.check_near(float(r["value"]), 70.0, 1e-9, "APRM averages the valid inputs")


func test_aprm_rod_block_on_too_few_inputs(t: Object) -> void:
	var readings: PackedFloat64Array = PackedFloat64Array([50.0, 50.0, 50.0, 50.0])
	var byp: Array[bool] = [true, true, false, false]
	var r: Dictionary = NmsMonitors.aprm_average(readings, byp)
	t.check(bool(r["rod_block"]), "rod block when inputs fall below the minimum")
	var none: Dictionary = NmsMonitors.aprm_average(readings, [true, true, true, true] as Array[bool])
	t.check(float(none["value"]) < 0.0 and bool(none["rod_block"]), "no inputs gives no value and a rod block")


func test_irm_scram_needs_both_groups_and_startup_mode(t: Object) -> void:
	var none: Array[bool] = [false, false, false, false, false, false, false, false]
	var grp_a: Array[bool] = [true, false, false, false, false, false, false, false]
	var both: Array[bool] = [true, true, false, false, false, false, false, false]
	var byp: Array[bool] = [false, false, false, false, false, false, false, false]
	t.check(not NmsMonitors.irm_scram(none, byp, true), "no IRM trips, no scram")
	t.check(not NmsMonitors.irm_scram(grp_a, byp, true), "one group alone does not scram")
	t.check(NmsMonitors.irm_scram(both, byp, true), "one trip in each group scrams in STARTUP")
	t.check(not NmsMonitors.irm_scram(both, byp, false), "IRM trips do not scram outside STARTUP or REFUEL")


func test_irm_bypass_of_one_channel_keeps_group(t: Object) -> void:
	var trips: Array[bool] = [true, true, false, false, false, false, false, false]
	var byp: Array[bool] = [true, false, false, false, false, false, false, false]
	# Channel 0 (group A) is bypassed, but channel 2 is not tripped, so group A does not trip.
	t.check(not NmsMonitors.irm_scram(trips, byp, true), "bypassed channel does not count toward its group")
	var trips2: Array[bool] = [true, true, true, true, false, false, false, false]
	var byp2: Array[bool] = [true, false, false, false, false, false, false, false]
	# Channel 0 bypassed, channel 2 tripped in group A, so group A still trips.
	t.check(NmsMonitors.irm_scram(trips2, byp2, true), "one bypassed IRM does not defeat its group")


func test_irm_upscale_threshold(t: Object) -> void:
	t.check(NmsMonitors.irm_upscale(110.0) and not NmsMonitors.irm_upscale(100.0), "IRM upscale at the assumed 108 % of range")


func test_srm_trip_only_without_shorting_links(t: Object) -> void:
	t.check(not NmsMonitors.srm_high_high(2.0e5, true), "shorting links installed: SRM trip bypassed")
	t.check(NmsMonitors.srm_high_high(2.0e5, false), "shorting links removed: SRM high-high trips")
