extends RefCounted
## Boiling channel and steam-table checks. FSAR inputs: Table 15.0-2 / 1.3 / 4.3.
## Core: 108.5 Mlb/hr, inlet 528.5 Btu/lb, dome 1020 psig, 150 in active height, 187.1 in equivalent diameter.

const PSIA_TO_MPA: float = 6.894757e-3


func _core_inputs() -> Dictionary:
	var de: float = 187.1 * 0.0254
	var area: float = PI / 4.0 * de * de
	return {
		"p": (1020.0 + 14.696) * PSIA_TO_MPA,
		"mflow": 108.5e6 * 0.45359237 / 3600.0,
		"h_in": 528.5 * 2.326e3,
		"length": 150.0 * 0.0254,
		"area": area,
	}


func test_saturation_properties(t: Object) -> void:
	var s: Dictionary = BoilingChannel1D.saturation(7.133977488871999)
	# Reference from the installed iapws package at the same pressure.
	t.check(absf(s["tsat"] - 560.2657936539158) < 1e-3, "Tsat at 7.134 MPa vs iapws")
	t.check(absf(s["hf"] - 1274298.5204452763) / 1274298.5 < 1e-6, "hf vs iapws")
	t.check(absf(s["hg"] - 2770807.59864584) / 2770807.6 < 1e-6, "hg vs iapws")


func test_void_at_standard_c0(t: Object) -> void:
	var c: Dictionary = _core_inputs()
	var r: Dictionary = BoilingChannel1D.solve(c["p"], 3544e6, c["mflow"], c["h_in"], c["length"], c["area"], 1.13, 4000)
	t.check_near(r["avg_void"], 0.3564581, 1e-4, "core average void at C0 = 1.13 vs reference model")
	t.check(r["exit_quality"] > 0.0 and r["exit_quality"] < 0.3, "exit quality is physical")


## FSAR 15.0 core-average rated void is 41.32 %. With the standard C0 the model gives 35.6 %; the
## target is reproduced only at C0 = 0.966. That mismatch is recorded, not hidden.
func test_fsar_void_target_requires_low_c0(t: Object) -> void:
	var c: Dictionary = _core_inputs()
	var r: Dictionary = BoilingChannel1D.solve(c["p"], 3544e6, c["mflow"], c["h_in"], c["length"], c["area"], 0.966178901679005, 4000)
	t.check_near(r["avg_void"], 0.4132, 1e-3, "C0 = 0.966 reproduces FSAR 41.32 % core average void")
