class_name BoilingChannel1D
extends RefCounted
## Steady-state 1-D axial boiling channel with a Zuber-Findlay drift-flux void model.
## Homogeneous energy balance along the active length, sine axial power shape, subcooled inlet,
## saturated properties from IF97 (SteamTables).
##   alpha = j_g / (C0 * j + V_gj)
##   V_gj  = 1.41 * (sigma g (rho_f - rho_g) / rho_f^2)^(1/4)   (Zuber-Findlay bubble-rise velocity)
##   sigma from the IAPWS 1994 surface-tension correlation (fitted; not from IF97).
## Units: P MPa, flow kg/s, power W, enthalpy J/kg, lengths m, velocities m/s.
##
## C0 (distribution parameter) is an input. Literature range for BWR channels is about 1.0-1.2.
## The FSAR core-average void target is reproduced only with C0 = 0.966 (see test_thermal.gd).

const G_ACC: float = 9.81
const TC_K: float = 647.096


static func surface_tension(t_k: float) -> float:
	var tau: float = 1.0 - t_k / TC_K
	return 235.8e-3 * pow(tau, 1.256) * (1.0 - 0.625 * tau)


## Saturated properties at pressure p (MPa): {tsat, hf, hg (J/kg), rhof, rhog (kg/m^3)}.
static func saturation(p_mpa: float) -> Dictionary:
	var tsat: float = SteamTables.tsat_k(p_mpa)
	var l: Dictionary = SteamTables.region1(tsat, p_mpa)
	var v: Dictionary = SteamTables.region2(tsat, p_mpa)
	return {"tsat": tsat, "hf": l["h"] * 1000.0, "hg": v["h"] * 1000.0,
		"rhof": 1.0 / l["v"], "rhog": 1.0 / v["v"], "vf": l["v"], "vg": v["v"]}


## Returns {avg_void, exit_quality, exit_h, z_onset, alpha: PackedFloat64Array (per node)}.
## q_total: W, mflow: kg/s, h_in: J/kg, length: m, area: m^2, nodes: axial nodes.
static func solve(p_mpa: float, q_total: float, mflow: float, h_in: float,
		length: float, area: float, c0: float, nodes: int = 2000) -> Dictionary:
	var s: Dictionary = saturation(p_mpa)
	var hf: float = s["hf"]
	var hfg: float = s["hg"] - hf
	var vf: float = s["vf"]
	var vg: float = s["vg"]
	var rhof: float = s["rhof"]
	var rhog: float = s["rhog"]
	var sigma: float = surface_tension(s["tsat"])
	var vgj: float = 1.41 * pow(sigma * G_ACC * (rhof - rhog) / (rhof * rhof), 0.25)
	var g_mass: float = mflow / area
	var dz: float = length / float(nodes)
	var h: float = h_in
	var sum_alpha: float = 0.0
	var z_onset: float = -1.0
	var alpha: PackedFloat64Array = PackedFloat64Array()
	alpha.resize(nodes)
	for k: int in range(nodes):
		var zc: float = (k + 0.5) * dz
		# Sine shape with integral equal to q_total over the length.
		var qp: float = q_total * (PI / (2.0 * length)) * sin(PI * zc / length)
		h += qp * dz / mflow
		var a: float = 0.0
		if h > hf:
			if z_onset < 0.0:
				z_onset = zc
			var x: float = minf((h - hf) / hfg, 1.0)
			var jg: float = g_mass * x * vg
			var j: float = g_mass * (x * vg + (1.0 - x) * vf)
			a = jg / (c0 * j + vgj)
		alpha[k] = a
		sum_alpha += a
	return {"avg_void": sum_alpha / float(nodes), "exit_h": h,
		"exit_quality": (h - hf) / hfg, "z_onset": z_onset, "alpha": alpha,
		"v_gj": vgj, "tsat": s["tsat"]}
