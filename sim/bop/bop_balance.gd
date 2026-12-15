class_name BopBalance
extends RefCounted
## Balance-of-plant checks (plan Phase 3 steam, power conversion and feedwater). FSAR 10.x and 8.2.
##
## FSAR values used:
##   * Generator 1,230 MVA at 0.975 power factor (FSAR 8.2 rating; FSAR 10.2 text gives "1,230,000" next to
##     "Gross output (MWe)", which is taken as the kVA rating, so 1230 MVA x 0.975 = 1199 MW electrical).
##   * Three condensate pumps and three condensate booster pumps, one-third capacity each (FSAR 10.4).
##   * Turbine speed 1800 rpm (FSAR 10.2).
## Assumed: feedwater pumps are two turbine-driven reactor feed pumps (plan, not confirmed in text read here).

const GENERATOR_MVA: float = 1230.0
const POWER_FACTOR: float = 0.975
const RATED_THERMAL_MWT: float = 3544.0
const CONDENSATE_PUMPS: int = 3
const BOOSTER_PUMPS: int = 3


static func gross_mw_electric() -> float:
	return GENERATOR_MVA * POWER_FACTOR


## Gross cycle efficiency implied by the generator rating at rated thermal power.
static func gross_efficiency() -> float:
	return gross_mw_electric() / RATED_THERMAL_MWT


## Fraction of design condensate flow carried by n of the pumps (one-third each).
static func pump_flow_fraction(running: int, total: int) -> float:
	return float(clampi(running, 0, total)) / float(total)
