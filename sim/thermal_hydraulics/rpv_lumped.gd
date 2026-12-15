class_name RpvLumped
extends RefCounted
## Lumped reactor pressure vessel: saturated two-phase mass and energy balance with two states,
## collapsed liquid level L (m above the vessel datum) and dome pressure P (MPa).
##   M(L, P) = rho_f A L + rho_g V_steam(L)
##   U(L, P) = u_f rho_f A L + u_g rho_g V_steam(L)
##   dM/dt = W_fw - W_steam
##   dU/dt = W_fw h_fw + Q - W_steam h_g
## The 2x2 linear system for (dL/dt, dP/dt) is solved from finite-difference partials.
##
## FSAR inputs: normal water level 563.55 in (FSAR 5.3), coolant volumes (FSAR Figure 5.1-2), rated power
## 3544 MWt (FSAR 4.3), feedwater 426 F (FSAR 15.0). Saturated properties come from SteamTables (IF97).

const ID_M: float = 251.0 * 0.0254
const NORMAL_LEVEL_M: float = 563.55 * 0.0254
## FSAR Figure 5.1-2 (Coolant Volumes of the BWR, Amendment 54): volumes in ft3.
## Liquid below normal level: lower plenum 4010 + core 1990 + upper plenum and separators 2290 + downcomer 5210
## + recirculating loops and jet pumps 1010 = 14510 ft3. Dome above normal level: 7160 ft3.
const FT3_TO_M3: float = 0.0283168
const LIQUID_BELOW_NORMAL_M3: float = 14510.0 * FT3_TO_M3
const DOME_ABOVE_NORMAL_M3: float = 7160.0 * FT3_TO_M3
## Effective area from the liquid volume below normal level (lumps plenum and downcomer into one column).
const AREA: float = LIQUID_BELOW_NORMAL_M3 / NORMAL_LEVEL_M

var level: float = NORMAL_LEVEL_M    # m
var pressure: float = 7.13           # MPa absolute (1020 psig dome plus atmosphere)


static func _sat(p: float) -> Dictionary:
	return BoilingChannel1D.saturation(p)


## Mass and energy in the vessel for a given level and pressure.
static func inventory(lvl: float, p: float) -> Vector2:
	var s: Dictionary = _sat(p)
	var vl: float = AREA * lvl
	var vv: float = DOME_ABOVE_NORMAL_M3 + AREA * (NORMAL_LEVEL_M - lvl)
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
