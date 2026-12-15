class_name ContainmentLumped
extends RefCounted
## Lumped Mark II suppression pool heat-up and drywell pressure (plan Phase 3 containment). FSAR 6.2.
##
## FSAR 6.2 containment table (first column = drywell, second = suppression chamber, from the design-temperature row):
##   drywell net free volume 200,540 ft3 (with vents); suppression chamber free volume 144,184 ft3.
##   Suppression pool cross-section area 5,770 ft2.
## ASSUMPTIONS (not in FSAR text): pool water depth 6.5 m; all steam released to the pool is condensed
## there; drywell pressure equals pool saturation pressure (steam-dominated atmosphere, no air term).

const FT3_TO_M3: float = 0.0283168
const FT2_TO_M2: float = 0.092903
const DRYWELL_VOLUME_M3: float = 200540.0 * FT3_TO_M3
const POOL_AREA_M2: float = 5770.0 * FT2_TO_M2
const POOL_DEPTH_M: float = 6.5          # ASSUMPTION
const CP_WATER: float = 4.18             # kJ/(kg K), approximate for the pool range


static func pool_mass_kg() -> float:
	return POOL_AREA_M2 * POOL_DEPTH_M * 1000.0


## Advance pool temperature (K) by dt seconds for steam mass flow m_steam (kg/s) at enthalpy h_steam (J/kg).
## Condensed steam heats the pool; energy is conserved (pool gains m_steam * (h_steam - h_f(T))).
static func step_pool(t_pool_k: float, m_steam: float, h_steam: float, dt: float) -> float:
	var hf: float = SteamTables.region1(t_pool_k, 0.101325)["h"] * 1000.0
	var dq: float = m_steam * (h_steam - hf)
	var m: float = pool_mass_kg()
	return t_pool_k + dq * dt / (m * CP_WATER * 1000.0)


## Drywell pressure (MPa absolute) from the pool saturation pressure.
static func drywell_pressure_mpa(t_pool_k: float) -> float:
	return SteamTables.psat_mpa(t_pool_k)
