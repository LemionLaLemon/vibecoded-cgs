class_name EccsLogic
extends RefCounted
## ECCS initiation and HPCS level control (plan Phase 3 ECCS). FSAR 5.3, 5.4, 7.3.
##
## FSAR values used:
##   * HPCS injection stops on high vessel level and restarts on low level (FSAR 5.4 text, no numeric values).
##   * Vessel level L2 = 477.5 in and L8 = 582.0 in (FSAR 5.3 level definitions): used for HPCS start and stop.
##   * ADS: seven relief valves, the automatic depressurization system is independent of other ECCS (FSAR 5.4).
## Assumed, not FSAR-extracted: the ADS timer value and drywell pressure initiation setpoints. Both are
## inputs here.

const HPCS_START_LEVEL_IN: float = 477.5   # L2
const HPCS_STOP_LEVEL_IN: float = 582.0    # L8
const ADS_VALVES: int = 7


## HPCS injection valve command with hysteresis: start below L2, stop above L8.
static func hpcs_injecting(level_in: float, currently_injecting: bool) -> bool:
	if level_in <= HPCS_START_LEVEL_IN:
		return true
	if level_in >= HPCS_STOP_LEVEL_IN:
		return false
	return currently_injecting


## ADS initiates when level is low and the timer has run out (timer value is an input).
static func ads_initiate(level_low: bool, timer_s: float, timer_setpoint_s: float) -> bool:
	return level_low and timer_s >= timer_setpoint_s
