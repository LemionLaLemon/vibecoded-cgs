class_name NmsLogic
extends RefCounted
## Neutron monitoring trip logic (plan Phase 2 NMS). FSAR 7.2 and 7.6 and 15.0.
##
## FSAR values used:
##   * APRM fast trip in STARTUP: 15 % power (FSAR 7.2).
##   * Turbine trip / load-rejection bypass below 29.5 % power (FSAR 7.2).
##   * APRM thermal trip analysis setpoint 121.8 % NBR at 100 % core flow (FSAR 15.0, Table 15.0-2 item 30:
##     (117 x 1.041) % NBR).
##   * Two-out-of-four voting for APRM upscale and inoperative trips (FSAR 7.2).
##
## ASSUMPTIONS (not FSAR): the flow-biased slope is 0.66 %/% core flow with an intercept chosen so that
## the trip is 121.8 % at 100 % flow. The FSAR allowable values are in the Technical Specifications, not
## in this text.

const STARTUP_FAST_TRIP_PCT: float = 15.0
const TURBINE_BYPASS_BELOW_PCT: float = 29.5
const THERMAL_TRIP_AT_FULL_FLOW_PCT: float = 121.8
const FLOW_BIAS_SLOPE: float = 0.66          # assumption
const FLOW_BIAS_INTERCEPT: float = THERMAL_TRIP_AT_FULL_FLOW_PCT - FLOW_BIAS_SLOPE * 100.0


## Flow-biased APRM thermal trip setpoint (% rated) for core flow as a fraction of rated.
static func aprm_thermal_trip_setpoint(core_flow_fraction: float) -> float:
	return minf(THERMAL_TRIP_AT_FULL_FLOW_PCT, FLOW_BIAS_SLOPE * 100.0 * core_flow_fraction + FLOW_BIAS_INTERCEPT)


static func startup_fast_trip(power_pct: float, mode_startup: bool) -> bool:
	return mode_startup and power_pct >= STARTUP_FAST_TRIP_PCT


static func turbine_trip_bypassed(power_pct: float) -> bool:
	return power_pct < TURBINE_BYPASS_BELOW_PCT


## Two-out-of-four voter: trips when at least two unbypassed channels are tripped.
static func two_of_four(channel_trips: Array[bool], bypassed: Array[bool]) -> bool:
	var n: int = 0
	for i: int in range(channel_trips.size()):
		if channel_trips[i] and not bypassed[i]:
			n += 1
	return n >= 2
