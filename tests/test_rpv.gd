extends RefCounted
## Lumped RPV: steady-state balance, FSAR cross-check, and response signs.

const Q_RATED: float = 3544.0e6
const H_FW: float = 940.0e3    # J/kg, approx. saturated liquid at 426 F feedwater (region-1 checked below)


func test_feedwater_enthalpy_at_426f(t: Object) -> void:
	var tk: float = (426.0 - 32.0) * 5.0 / 9.0 + 273.15
	var h: float = SteamTables.region1(tk, 7.13)["h"] * 1000.0
	t.check(absf(h - H_FW) / H_FW < 0.05, "feedwater enthalpy at 426 F is near 940 kJ/kg (%s)" % h)


func test_steam_flow_matches_fsar_analysis(t: Object) -> void:
	# FSAR 15.0 analysis steam flow 15.73 Mlb/hr at 3629 MWt; scaled to 3544 MWt.
	var tk: float = (426.0 - 32.0) * 5.0 / 9.0 + 273.15
	var h_fw: float = SteamTables.region1(tk, 7.13)["h"] * 1000.0
	var w: float = RpvLumped.steady_steam_flow(Q_RATED, h_fw, 7.13)
	var w_mlb: float = w * 3600.0 / 0.45359237 / 1.0e6
	t.check_near(w_mlb, 15.73 * 3544.0 / 3629.0, 0.05 * 15.73, "heat balance steam flow near FSAR (%s Mlb/hr)" % w_mlb)


func test_steady_state_is_stationary(t: Object) -> void:
	var tk: float = (426.0 - 32.0) * 5.0 / 9.0 + 273.15
	var h_fw: float = SteamTables.region1(tk, 7.13)["h"] * 1000.0
	var w: float = RpvLumped.steady_steam_flow(Q_RATED, h_fw, 7.13)
	var r: RpvLumped = RpvLumped.new()
	var l0: float = r.level
	var p0: float = r.pressure
	for _i: int in range(20):
		r.step(1.0, w, w, Q_RATED, h_fw)
	t.check(absf(r.pressure - p0) < 1e-3, "pressure stationary at balanced rated flow (%s)" % (r.pressure - p0))
	t.check(absf(r.level - l0) < 1e-3, "level stationary at balanced rated flow (%s)" % (r.level - l0))


func test_steam_step_raises_pressure_and_level(t: Object) -> void:
	var tk: float = (426.0 - 32.0) * 5.0 / 9.0 + 273.15
	var h_fw: float = SteamTables.region1(tk, 7.13)["h"] * 1000.0
	var w: float = RpvLumped.steady_steam_flow(Q_RATED, h_fw, 7.13)
	var r: RpvLumped = RpvLumped.new()
	var p0: float = r.pressure
	var l0: float = r.level
	for _i: int in range(60):
		r.step(1.0, w, w * 0.98, Q_RATED, h_fw)
	t.check(r.pressure > p0, "less steam flow raises dome pressure")
	t.check(r.level > l0, "less steam flow raises level (inventory accumulates)")
