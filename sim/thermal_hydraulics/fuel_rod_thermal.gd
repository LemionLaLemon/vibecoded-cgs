class_name FuelRodThermal
extends RefCounted
## Steady-state radial heat conduction in one fuel rod: UO2 pellet, gap, Zircaloy cladding, coolant film.
## Units: m, K, W, W/(m K), W/(m^2 K). Per unit rod length, q' in W/m.
##
## GEOMETRY: the only rod dimensions in the FSAR text belong to the LEGACY 8x8 design in the
## comparison table (1.3_COMPARISON_TABLES.md, first column = CGS): pellet 0.410 in, clad OD 0.483 in,
## clad wall 0.032 in, radial gap 0.0045 in. The current GNF2 10 x 10 rod (92 rods, FSAR 4.1) has no
## dimensions in the FSAR text. The legacy values are used until GNF2 data is supplied.
##
## ASSUMPTIONS (not FSAR): UO2 conductivity is the Martin (1988) correlation scaled to 95 % TD;
## Zircaloy conductivity 13 W/(m K); gap conductance and coolant film are inputs.

const IN_TO_M: float = 0.0254
const R_PELLET: float = 0.410 * 0.5 * IN_TO_M
const R_CLAD_IN: float = (0.483 * 0.5 - 0.032) * IN_TO_M
const R_CLAD_OUT: float = 0.483 * 0.5 * IN_TO_M
const K_ZR: float = 13.0
const DENSITY_FRAC: float = 0.95
const T_REF: float = 300.0


## UO2 thermal conductivity, W/(m K), T in K. Martin (1988), 95 % TD (assumption).
static func k_uo2(t: float) -> float:
	var k_theo: float = 1.0 / (0.0375 + 2.165e-4 * t) + 4.715e9 / (t * t) * exp(-16361.0 / t)
	return DENSITY_FRAC * k_theo


## Kirchhoff integral Phi(T) = int_{T_REF}^{T} k dT, by Simpson quadrature on [T_REF, T].
static func kirchhoff(t: float) -> float:
	var n: int = 40
	var h: float = (t - T_REF) / float(n)
	var s: float = k_uo2(T_REF) + k_uo2(t)
	for i: int in range(1, n):
		var w: float = 4.0 if i % 2 == 1 else 2.0
		s += w * k_uo2(T_REF + i * h)
	return s * h / 3.0


## Inverse of kirchhoff by bisection.
static func _t_from_kirchhoff(phi: float) -> float:
	var lo: float = T_REF
	var hi: float = 6000.0
	for _i: int in range(80):
		var mid: float = 0.5 * (lo + hi)
		if kirchhoff(mid) < phi:
			lo = mid
		else:
			hi = mid
	return 0.5 * (lo + hi)


## Solve the rod temperatures at linear heat rate q' (W/m).
## Returns {tco, tci, tps, tcl} (outer clad, inner clad, pellet surface, centreline), all in K.
static func solve(q_lin: float, t_coolant: float, h_outer: float, h_gap: float) -> Dictionary:
	var q_s: float = q_lin / (2.0 * PI * R_PELLET)     # heat flux at the pellet surface
	var t_co: float = t_coolant + q_lin / (2.0 * PI * R_CLAD_OUT * h_outer)
	var t_ci: float = t_co + q_lin * log(R_CLAD_OUT / R_CLAD_IN) / (2.0 * PI * K_ZR)
	var t_ps: float = t_ci + q_s / h_gap
	# Pellet: Phi(Tc) - Phi(Tps) = q' / (4 pi k-integral), with volumetric source q'/(pi r_p^2).
	var phi_ps: float = kirchhoff(t_ps)
	var phi_c: float = phi_ps + q_lin / (4.0 * PI)
	var t_cl: float = _t_from_kirchhoff(phi_c)
	return {"tco": t_co, "tci": t_ci, "tps": t_ps, "tcl": t_cl}
