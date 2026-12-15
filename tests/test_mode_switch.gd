extends RefCounted
## Reactor mode switch effects (sim/safety/mode_switch.gd).


func test_irm_trip_only_in_refuel_or_startup(t: Object) -> void:
	t.check(ModeSwitch.irm_trip_effective(ModeSwitch.REFUEL), "IRM trip effective in REFUEL")
	t.check(ModeSwitch.irm_trip_effective(ModeSwitch.STARTUP), "IRM trip effective in STARTUP")
	t.check(not ModeSwitch.irm_trip_effective(ModeSwitch.RUN), "IRM trip not effective in RUN")


func test_aprm_fast_trip_only_startup(t: Object) -> void:
	t.check(ModeSwitch.aprm_fast_trip_active(ModeSwitch.STARTUP), "APRM fast trip in STARTUP")
	t.check(not ModeSwitch.aprm_fast_trip_active(ModeSwitch.RUN), "no APRM fast trip in RUN")


func test_sdv_bypass_modes(t: Object) -> void:
	t.check(ModeSwitch.sdv_high_bypass_allowed(ModeSwitch.SHUTDOWN), "SDV bypass allowed in SHUTDOWN")
	t.check(not ModeSwitch.sdv_high_bypass_allowed(ModeSwitch.RUN), "SDV bypass not allowed in RUN")
	t.check(ModeSwitch.POSITIONS.size() == 4, "four mode switch positions")
