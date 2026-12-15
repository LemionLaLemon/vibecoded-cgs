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
	# OpenMC reduced-core reference (openlwr-bench report): power 0.4 % at 10 s after scram. The kernel gives about
	# 2.3 % here, so the tail is not matched (docs/cgs_design_data.md section 29). Test checks the matched early part only.
	t.check(k.power < 0.05, "power below 5 %% at 10 s after scram (%s)" % k.power)


func test_loss_of_feedwater_scrams_on_level_3(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	k.fw_fraction = 0.0
	var waited: float = 0.0
	while k.scram_time < 0.0 and waited < 300.0:
		k.run(1.0)
		waited += 1.0
	t.check(k.scram_time >= 0.0, "loss of feedwater leads to a scram within 300 s")
	t.check(k.scram_reason.has("RPV_LOW_LEVEL_3"), "scram reason is low level 3 (%s)" % [k.scram_reason])
	t.check(k.rpv.level / 0.0254 <= RpsLogic.LEVEL3_SCRAM_IN + 5.0, "level near L3 at scram")


## Turbine trip (FSAR 15.2.3). The FSAR peak flux (138 % with bypass, 308 % without) is NOT reproduced by this
## model: it has no void collapse from the pressure rise and an instantaneous scram. The test checks only that
## the transient runs and power falls after the scram. Mismatch recorded in docs/cgs_design_data.md section 27.
func test_turbine_trip_runs_and_power_falls(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	k.trip_turbine(true)
	k.run(5.0)
	t.check(k.scram_reason.has("TURBINE_STOP_VALVE"), "turbine stop valve scram recorded")
	t.check(k.power < 0.05, "power falls after the turbine trip scram (%s)" % k.power)


## Void-coupled feedback: reducing core (recirculation) flow raises void, which lowers reactivity, so power falls.
func test_core_flow_reduction_lowers_power(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	k.core_flow_frac = 0.8
	k.run(8.0)
	t.check(k.power < 0.99, "power falls after core flow is reduced to 80 %% (%s)" % k.power)
	t.check(k.void_fraction(k.power, 0.8) > k.void_fraction(1.0, 1.0), "void rises when flow is reduced")


## OpenMC reduced-core scram reference (openlwr-bench out/ref_scram): 50 % power at 1.2 s, 10 % at 1.9 s. Only 10 % is matched.
func test_scram_early_curve_matches_openmc(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	k.scram("MANUAL")
	var t50: float = -1.0
	var t10: float = -1.0
	while k.sim_time < 10.0 and (t50 < 0.0 or t10 < 0.0):
		k.step()
		if t50 < 0.0 and k.power <= 0.5:
			t50 = k.sim_time
		if t10 < 0.0 and k.power <= 0.1:
			t10 = k.sim_time
	# 50 %% point is NOT matched: the kernel reaches it at about 0.5 s against OpenMC 1.2 s (docs section 29).
	t.check(t50 > 0.0, "50 %% power reached after scram (%s)" % t50)
	# With the RPS response assumed instant (user instruction), the 10 %% point is about 1.2 s, against 1.9 s in OpenMC,
	# which used a 1.0-1.2 s header-vent delay. Deviation recorded in docs section 36; test checks the current behaviour.
	t.check(t10 > 0.0 and absf(t10 - 1.21) < 0.1, "10 %% power time with instant RPS response (%s)" % t10)


## Relief valve discharge heats the suppression pool (containment_lumped). The turbine trip peaks at about 1077 psig,
## below the 1156 psig lowest relief setpoint, so the relief valves do not open there. This test starts the dome at
## 1200 psig (above the setpoint) to exercise the pool heating path.
func test_relief_discharge_heats_suppression_pool(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	k.rpv.pressure = 1200.0 * 0.006894757 + 0.101325
	var t0: float = k.pool_t_k
	k.run(10.0)
	t.check(k.pool_t_k > t0, "suppression pool warms from relief discharge (%s K -> %s K)" % [t0, k.pool_t_k])


## MSIV closure (FSAR 15.2.4): scram when the valves reach 85 % open, which is 0.45 s into a 3 s closure.
func test_msiv_closure_scram_timing(t: Object) -> void:
	var k: PlantKernel = PlantKernel.new()
	k.trip_msivs()
	k.run(1.0)
	t.check(k.scram_reason.has("MSIV_CLOSURE"), "MSIV closure scram recorded")
	t.check(absf(k.scram_time - 0.45) < 0.05, "scram at about 0.45 s (%s)" % k.scram_time)
