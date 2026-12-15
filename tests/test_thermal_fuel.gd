extends RefCounted
## Fuel rod radial conduction (FuelRodThermal). Checks energy balance and plausibility, not a
## plant-measured centreline temperature (none is in the FSAR).

const H_OUTER: float = 40000.0   # assumed film coefficient
const H_GAP: float = 5000.0      # assumed gap conductance


func test_energy_balance_and_ordering(t: Object) -> void:
	var r: Dictionary = FuelRodThermal.solve(13.7e3, 560.0, H_OUTER, H_GAP)
	t.check(r["tcl"] > r["tps"] and r["tps"] > r["tci"] and r["tci"] > r["tco"], "temperatures decrease outward")
	t.check(r["tco"] > 560.0, "outer clad above coolant")
	# Pellet energy check: integral of k dT over the pellet equals q'/(4 pi) (Kirchhoff transform).
	var dphi: float = FuelRodThermal.kirchhoff(r["tcl"]) - FuelRodThermal.kirchhoff(r["tps"])
	t.check_near(dphi, 13.7e3 / (4.0 * PI), 1e-3, "pellet Kirchhoff balance equals q'/(4 pi)")


func test_centreline_increases_with_power(t: Object) -> void:
	var a: float = FuelRodThermal.solve(10e3, 560.0, H_OUTER, H_GAP)["tcl"]
	var b: float = FuelRodThermal.solve(20e3, 560.0, H_OUTER, H_GAP)["tcl"]
	t.check(b > a, "centreline temperature rises with linear heat rate")


func test_plausible_centreline_at_fsar_average_lhgr(t: Object) -> void:
	# FSAR 4.4 Table: average LHGR 4.18 kW/ft = 13.71 kW/m. Centreline should be near 1000-1400 K.
	var tcl: float = FuelRodThermal.solve(4.18e3 / 0.3048, 560.0, H_OUTER, H_GAP)["tcl"]
	t.check(tcl > 900.0 and tcl < 1400.0, "centreline at 13.7 kW/m is plausible (%s K)" % tcl)
