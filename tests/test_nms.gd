extends RefCounted
## NMS trip logic (sim/safety/nms_logic.gd).


func test_thermal_trip_setpoint_at_full_flow(t: Object) -> void:
	t.check_near(NmsLogic.aprm_thermal_trip_setpoint(1.0), 121.8, 1e-9, "APRM thermal trip 121.8 % at 100 % flow")


func test_thermal_trip_lower_at_low_flow(t: Object) -> void:
	t.check(NmsLogic.aprm_thermal_trip_setpoint(0.4) < 121.8, "trip setpoint drops at lower core flow")
	t.check(NmsLogic.aprm_thermal_trip_setpoint(2.0) <= 121.8, "trip setpoint clamped at analysis limit")


func test_startup_and_turbine_thresholds(t: Object) -> void:
	t.check(NmsLogic.startup_fast_trip(15.0, true), "startup fast trip at 15 %")
	t.check(not NmsLogic.startup_fast_trip(15.0, false), "no fast trip outside startup mode")
	t.check(NmsLogic.turbine_trip_bypassed(10.0) and not NmsLogic.turbine_trip_bypassed(40.0), "turbine trip bypassed below 29.5 %")


func test_two_of_four_voting(t: Object) -> void:
	var none: Array[bool] = [false, false, false, false]
	var one: Array[bool] = [true, false, false, false]
	var two: Array[bool] = [true, true, false, false]
	var byp: Array[bool] = [false, false, false, false]
	t.check(not NmsLogic.two_of_four(none, byp), "no trips, no scram")
	t.check(not NmsLogic.two_of_four(one, byp), "one trip is not enough")
	t.check(NmsLogic.two_of_four(two, byp), "two trips scram")
	var byp1: Array[bool] = [false, true, false, false]
	t.check(not NmsLogic.two_of_four(two, byp1), "a bypassed channel does not count")
