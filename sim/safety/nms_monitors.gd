class_name NmsMonitors
extends RefCounted
## In-core and out-of-core neutron monitors (plan Phase 2 NMS): LPRM strings, APRM averaging, IRM and SRM
## trip logic, and the rod-block response. FSAR 7.2.1.1.1 and 7.6.1.4.
##
## FSAR values used:
##   * 4 SRM channels; the SRM trip is removed by "shorting links" in normal operation (FSAR 7.2).
##   * 8 IRM channels in two groups of four (A,C,E,G and B,D,F,H); each RPS trip logic channel gets two IRMs.
##     Bypassing one channel in a group does not defeat the group (FSAR 7.2).
##   * IRM upscale and inoperative trips scram only with the mode switch in STARTUP or REFUEL (FSAR 7.2).
##   * 43 LPRM detector strings, four fission chambers each (FSAR 7.6.1.4.2.2).
##   * LPRM downscale trip at 2 % and upscale trip at 100 % full scale, both annunciated (FSAR Table 7.6-3).
##   * Each APRM averages the unbypassed LPRM inputs and bypassed readings are excluded (FSAR 7.6.1.4.3.2).
##   * An APRM rod block is asserted when the number of LPRM inputs falls below the minimum (FSAR 7.6.1.4.3.2).
##
## ASSUMPTIONS (not FSAR; the numbers are in the Technical Specifications, which are not in the FSAR text):
##   * IRM upscale trip at 108 % of range; SRM high-high trip at 1e5 cps.
##   * APRM minimum LPRM inputs for rod block: 3.
##   * Interpretation: a group trips when at least one unbypassed IRM in it trips, and the IRM scram needs
##     both groups to trip.

const SRM_COUNT: int = 4
const IRM_COUNT: int = 8
const IRM_GROUP_SIZE: int = 4
const APRM_COUNT: int = 4
const LPRM_STRINGS: int = 43
const LPRM_LEVELS_PER_STRING: int = 4
const LPRM_COUNT: int = LPRM_STRINGS * LPRM_LEVELS_PER_STRING

const LPRM_DOWNSCALE_PCT: float = 2.0
const LPRM_UPSCALE_PCT: float = 100.0
const IRM_UPSCALE_PCT: float = 108.0            # ASSUMPTION
const SRM_HIGH_HIGH_CPS: float = 1.0e5          # ASSUMPTION
const APRM_MIN_LPRM_INPUTS: int = 3             # ASSUMPTION


## Classify one LPRM reading (% full scale) as OK, DOWNSCALE, or UPSCALE.
static func lprm_status(reading_pct: float) -> String:
	if reading_pct <= LPRM_DOWNSCALE_PCT:
		return "DOWNSCALE"
	if reading_pct >= LPRM_UPSCALE_PCT:
		return "UPSCALE"
	return "OK"


## Average the unbypassed, in-range LPRM readings for one APRM. Returns a dictionary with
## "value" (% full scale, or -1 when there are no inputs), "count" (inputs used), and "rod_block".
static func aprm_average(readings_pct: PackedFloat64Array, bypassed: Array[bool]) -> Dictionary:
	var sum: float = 0.0
	var count: int = 0
	for i: int in range(readings_pct.size()):
		if bypassed[i]:
			continue
		if lprm_status(readings_pct[i]) != "OK":
			continue
		sum += readings_pct[i]
		count += 1
	var value: float = sum / float(count) if count > 0 else -1.0
	return {"value": value, "count": count, "rod_block": count < APRM_MIN_LPRM_INPUTS}


## IRM upscale trip for one channel (reading in % of range).
static func irm_upscale(reading_pct: float) -> bool:
	return reading_pct >= IRM_UPSCALE_PCT


## IRM scram requirement: each of the two IRM groups needs at least one unbypassed upscale trip.
## Only effective with the mode switch in STARTUP or REFUEL (FSAR 7.2).
static func irm_scram(channel_trips: Array[bool], bypassed: Array[bool], mode_startup_or_refuel: bool) -> bool:
	if not mode_startup_or_refuel:
		return false
	for group: int in range(2):
		var tripped: bool = false
		for k: int in range(IRM_GROUP_SIZE):
			var i: int = group + 2 * k
			if channel_trips[i] and not bypassed[i]:
				tripped = true
		if not tripped:
			return false
	return true


static func srm_high_high(cps: float, shorting_links_installed: bool) -> bool:
	return not shorting_links_installed and cps >= SRM_HIGH_HIGH_CPS
