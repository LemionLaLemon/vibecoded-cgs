class_name RecircModel
extends RefCounted
## Reactor recirculation: pump drive flow to core flow through the jet pumps (plan Phase 2).
##   core flow = drive flow * (1 + M) + natural circulation
## M is the jet pump ratio (suction / drive), FSAR 15.0 Table 15.0-2 item 21: 2.36, 2.41, 2.39.
## Drive flow is proportional to ASD pump speed fraction (affinity law, assumed linear at this scale).
##
## FSAR: rated core flow 108.5 Mlb/hr (Table 15.0-2 item 3; FSAR 4.3).
## ASSUMPTIONS (not FSAR): natural circulation at zero pump speed is 30 % of rated core flow;
## jet pump ratio uses 2.39 (middle of the FSAR range).
## Unit check: total drive-flow meter (photo, scale 0-110 x 1000 gpm) should read about 65 at rated.

const CORE_FLOW_RATED_MLBHR: float = 108.5
const JET_PUMP_RATIO: float = 2.39
const NATURAL_FRACTION: float = 0.30
const LB_PER_GAL_WATER: float = 6.17   # saturated liquid at about 7.1 MPa, rho about 740 kg/m3 (IF97), times 8.345 lb/gal per g/cc


static func drive_flow_rated_mlbhr() -> float:
	var natural: float = NATURAL_FRACTION * CORE_FLOW_RATED_MLBHR
	return (CORE_FLOW_RATED_MLBHR - natural) / (1.0 + JET_PUMP_RATIO)


## Core flow (Mlb/hr) for an ASD speed fraction in [0, 1].
static func core_flow_mlbhr(speed_fraction: float) -> float:
	var f: float = clampf(speed_fraction, 0.0, 1.0)
	var natural: float = NATURAL_FRACTION * CORE_FLOW_RATED_MLBHR
	return drive_flow_rated_mlbhr() * f * (1.0 + JET_PUMP_RATIO) + natural


## Total drive flow in gallons per minute for a mass flow in Mlb/hr.
static func to_gpm(mlbhr: float) -> float:
	return mlbhr * 1.0e6 / LB_PER_GAL_WATER / 60.0


static func speed_for_core_flow(target_mlbhr: float) -> float:
	var lo: float = 0.0
	var hi: float = 1.0
	for _i: int in range(60):
		var mid: float = 0.5 * (lo + hi)
		if core_flow_mlbhr(mid) < target_mlbhr:
			lo = mid
		else:
			hi = mid
	return 0.5 * (lo + hi)
