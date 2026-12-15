extends RefCounted
## Initial-condition presets and time acceleration (sim/malfunctions/).


func test_all_five_presets_present(t: Object) -> void:
	t.check(IcPresets.ids().size() == 5, "five initial condition presets")
	for id: String in ["IC-01", "IC-02", "IC-03", "IC-04", "IC-05"]:
		t.check(not IcPresets.get_preset(id).is_empty(), "preset %s exists" % id)


func test_rated_preset_matches_fsar(t: Object) -> void:
	var p: Dictionary = IcPresets.get_preset("IC-05")
	t.check(p["fsar"] == true, "IC-05 marked as FSAR-sourced")
	t.check_near(p["power_pct"], 100.0, 1e-9, "IC-05 is 100 % power")
	t.check_near(p["dome_psig"], 1020.0, 1e-9, "IC-05 dome pressure 1020 psig (FSAR)")


func test_rated_preset_is_critical_in_the_core_model(t: Object) -> void:
	var p: Dictionary = IcPresets.get_preset("IC-05")
	var rod_in: float = 0.2000000   # calibrated critical insertion (docs/cgs_design_data.md 8.4)
	var core: CoreRadialXY = CoreRadialXY.new()
	var res: SolverResult = core.solve(BWRSyntheticXS.ALPHA_NOMINAL, BWRSyntheticXS.T0_K, rod_in, p["xe"], p["sm"], 0.0)
	t.check(res.converged, "IC-05 core solve converged")
	t.check_near(res.keff, 1.0, 2e-3, "IC-05 core is critical")


func test_time_acceleration(t: Object) -> void:
	var c: SimClock = SimClock.new()
	t.check_near(c.advance(1.0), 1.0, 1e-12, "1x advances one second per second")
	c.set_rate("10x")
	t.check_near(c.advance(1.0), 10.0, 1e-12, "10x advances ten seconds per second")
	c.set_rate("pause")
	t.check_near(c.advance(5.0), 0.0, 1e-12, "pause stops simulated time")
	t.check(not c.set_rate("20x"), "unknown rate rejected")
