extends RefCounted
## Guards the FSAR-sourced constants against accidental edits and ordering mistakes.

const CGSConstants: GDScript = preload("res://sim/data/cgs_constants.gd")


func test_core_counts(t: Object) -> void:
	t.check(CGSConstants.FUEL_ASSEMBLY_COUNT == 764, "764 fuel assemblies (FSAR 4.3)")
	t.check(CGSConstants.CONTROL_ROD_COUNT == 185, "185 control rods (FSAR 4.6)")
	t.check(CGSConstants.RECIRC_LOOP_COUNT == 2, "2 recirculation loops (FSAR 1.2)")


func test_rated_power(t: Object) -> void:
	t.check_near(CGSConstants.RATED_THERMAL_POWER_MWT, 3544.0, 0.0, "rated thermal power 3544 MWt")
	t.check(CGSConstants.TURBINE_SPEED_RPM == 1800, "turbine speed 1800 rpm")


func test_level_ordering(t: Object) -> void:
	# Trip/alarm levels must be strictly ordered by elevation (FSAR 5.3).
	var levels: Array[float] = [
		CGSConstants.LEVEL_L8_HIGH_TRIP_IN,
		CGSConstants.LEVEL_L7_HIGH_ALARM_IN,
		CGSConstants.LEVEL_NORMAL_IN,
		CGSConstants.LEVEL_L4_FW_LOW_ALARM_IN,
		CGSConstants.LEVEL_L3_LOW_SCRAM_IN,
		CGSConstants.LEVEL_L2_LOW_IN,
		CGSConstants.LEVEL_L1_TOP_ACTIVE_FUEL_IN,
	]
	for i: int in range(levels.size() - 1):
		t.check(levels[i] > levels[i + 1],
			"level ordering violated at index %d (%s vs %s)" % [i, levels[i], levels[i + 1]])
	t.check(CGSConstants.ACTIVE_FUEL_TOP_IN > CGSConstants.ACTIVE_FUEL_BOTTOM_IN,
		"active fuel top above bottom")
