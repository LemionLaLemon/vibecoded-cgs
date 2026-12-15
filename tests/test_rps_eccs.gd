extends RefCounted
## RPS scram signals and ECCS initiation logic.


func test_rps_level3_and_pressure(t: Object) -> void:
	t.check(RpsLogic.level3_trip(540.0), "level below L3 scrams")
	t.check(not RpsLogic.level3_trip(560.0), "normal level does not scram")
	t.check(RpsLogic.high_pressure_trip(1090.0), "high pressure scram at 1086+ psig")
	t.check(not RpsLogic.high_pressure_trip(1020.0), "rated dome pressure does not scram")


func test_rps_active_trip_list(t: Object) -> void:
	var none: PackedStringArray = RpsLogic.active_trips(563.0, 1020.0, false, false)
	t.check(none.size() == 0, "no trips at normal conditions")
	var some: PackedStringArray = RpsLogic.active_trips(500.0, 1100.0, true, false)
	t.check(some.has("RPV_LOW_LEVEL_3") and some.has("RPV_HIGH_PRESSURE") and some.has("MANUAL"), "multiple trips reported")


func test_hpcs_hysteresis(t: Object) -> void:
	t.check(EccsLogic.hpcs_injecting(470.0, false), "HPCS starts below L2")
	t.check(EccsLogic.hpcs_injecting(550.0, true), "HPCS keeps injecting between L2 and L8")
	t.check(not EccsLogic.hpcs_injecting(550.0, false), "HPCS does not start between L2 and L8 once stopped")
	t.check(not EccsLogic.hpcs_injecting(590.0, true), "HPCS stops above L8")


func test_ads_needs_low_level_and_timer(t: Object) -> void:
	t.check(not EccsLogic.ads_initiate(true, 50.0, 105.0), "ADS waits for the timer")
	t.check(EccsLogic.ads_initiate(true, 110.0, 105.0), "ADS initiates after the timer")
	t.check(not EccsLogic.ads_initiate(false, 200.0, 105.0), "ADS does not initiate without low level")
	t.check(EccsLogic.ADS_VALVES == 7, "seven ADS valves (FSAR 7.3)")
