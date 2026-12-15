extends RefCounted
## Plant kernel: steady state and scram response (sim/plant_kernel.gd). Short runs keep the suite fast.


func test_steady_state_holds_at_rated(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	var p0: float = k.power
	k.run(3.0)
	t.check(absf(k.power - p0) / p0 < 0.01, "power holds within 1 %% at rated for 3 s (%s)" % k.power)


func test_scram_drives_power_down(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	k.scram("MANUAL")
	k.run(6.0)
	t.check(k.power < 0.1, "power falls below 10 %% within 6 s after scram (%s)" % k.power)
	t.check(k.power >= 0.0, "power stays non-negative")


func test_decay_heat_keeps_thermal_power_up_after_scram(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	k.scram("MANUAL")
	k.run(10.0)
	t.check(k.decay_heat_fraction() > 0.02, "decay heat still above 2 %% at 10 s (%s)" % k.decay_heat_fraction())
	t.check(k.power < 0.01, "neutron power small after scram (%s)" % k.power)
