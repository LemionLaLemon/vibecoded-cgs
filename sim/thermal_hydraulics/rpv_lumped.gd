class_name RpvLumped
extends RefCounted
## Lumped reactor pressure vessel: saturated two-phase mass and energy balance with two states,
## collapsed liquid level L (m above the vessel datum) and dome pressure P (MPa).
##   M(L, P) = rho_f A L + rho_g A (H_TOP - L)
##   U(L, P) = u_f rho_f A L + u_g rho_g A (H_TOP - L)
##   dM/dt = W_fw - W_steam
##   dU/dt = W_fw h_fw + Q - W_steam h_g
## The 2x2 linear system for (dL/dt, dP/dt) is solved from finite-difference partials.
##
## FSAR inputs: inside diameter with clad 251 in (FSAR 5.3 / 1.3), normal water level 563.55 in
## (FSAR 5.3 level definitions), rated power 3544 MWt (FSAR 4.3), feedwater 426 F (FSAR 15.0).
## ASSUMPTION (not FSAR): total vessel height above the datum H_TOP = 21.0 m, used only for the
## steam-dome volume. Saturated properties come from SteamTables (IF97).

const ID_M: float = 251.0 * 0.0254
const AREA: float = PI / 4.0 * ID_M * ID_M
const H_TOP: float = 21.0
const NORMAL_LEVEL_M: float = 563.55 * 0.0254

var level: float = NORMAL_LEVEL_M    # m
var pressure: float = 7.13           # MPa absolute (1020 psig dome plus atmosphere)


static func _sat(p: float) -> Dictionary:
	return BoilingChannel1D.saturation(p)


## Mass and energy in the vessel for a given level and pressure.
static func inventory(lvl: float, p: float) -> Vector2:
	var s: Dictionary = _sat(p)
	var vl: float = AREA * lvl
	var vv: float = AREA * (H_TOP - lvl)
	var m: float = s["rhof"] * vl + s["rhog"] * vv
	var u: float = s["hf"] * s["rhof"] * vl + s["hg"] * s["rhog"] * vv - p * 1.0e6 * (vl + vv)
	return Vector2(m, u)


## Advance by dt seconds. w_fw, w_steam in kg/s; q in W; h_fw in J/kg.
func step(dt: float, w_fw: float, w_steam: float, q: float, h_fw: float) -> void:
	var eps_l: float = 1e-4
	var eps_p: float = 1e-5
	var base: Vector2 = inventory(level, pressure)
	var dl: Vector2 = (inventory(level + eps_l, pressure) - base) / eps_l
	var dp: Vector2 = (inventory(level, pressure + eps_p) - base) / eps_p
	var rhs_m: float = w_fw - w_steam
	var hg: float = _sat(pressure)["hg"]
	var rhs_u: float = w_fw * h_fw + q - w_steam * hg
	# Solve [dl.x dp.x; dl.y dp.y] [dLdt; dPdt] = [rhs_m; rhs_u]
	var det: float = dl.x * dp.y - dp.x * dl.y
	var dl_dt: float = (rhs_m * dp.y - dp.x * rhs_u) / det
	var dp_dt: float = (dl.x * rhs_u - dl.y * rhs_m) / det
	level += dl_dt * dt
	pressure += dp_dt * dt


## Steady-state steam flow that balances energy at the given feedwater state (kg/s).
static func steady_steam_flow(q: float, h_fw: float, p: float) -> float:
	return q / (_sat(p)["hg"] - h_fw)
