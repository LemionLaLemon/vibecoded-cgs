class_name CrdScram
extends RefCounted
## Control rod scram travel (plan Phase 2 CRD). Rods move from notch 48 (full out) to notch 00 (full in).
## Scram time is measured from scram pilot valve de-energisation.
##
## SOURCE: Columbia Technical Specifications, Table 3.1.4-1 "Control Rod Scram Times" (TS pages of Amendment 194,
## NRC ADAMS ML052730023, page 3.1.4-3). These are MAXIMUM scram times from fully withdrawn to each notch:
##   notch 45: 0.430 s, notch 39: 0.868 s, notch 25: 1.936 s, notch 5: 3.497 s  (reactor steam dome > 800 psig)
## Notch 00 is not tabulated. It is EXTRAPOLATED from the slope between notches 25 and 5 (ASSUMPTION).
## Times between table points are linear. These are limits, so the model is conservative, not a nominal rod.

const NOTCH_FULL_OUT: int = 48
const NOTCH_FULL_IN: int = 0

## (notch, time) pairs, time measured from scram start with rod at notch 48.
const PROFILE: Array = [
	[48.0, 0.0],
	[45.0, 0.430],
	[39.0, 0.868],
	[25.0, 1.936],
	[5.0, 3.497],
]
const EXTRAPOLATED_TO_00: bool = true


## Time for a rod to reach a notch from notch 48 (seconds). Linear between tabulated points.
static func time_to_notch(notch: float) -> float:
	var n: float = clampf(notch, 0.0, 48.0)
	var last: int = PROFILE.size() - 1
	# Extrapolate below notch 5 with the 25-to-5 slope (notch 00 gives time 3.497 + 5 * slope).
	var slope: float = (PROFILE[last][1] - PROFILE[last - 1][1]) / (PROFILE[last][0] - PROFILE[last - 1][0])
	if n < PROFILE[last][0]:
		return PROFILE[last][1] - (PROFILE[last][0] - n) * slope
	for i: int in range(PROFILE.size() - 1):
		var a: Array = PROFILE[i]
		var b: Array = PROFILE[i + 1]
		if n <= a[0] and n >= b[0]:
			var f: float = (a[0] - n) / (a[0] - b[0])
			return a[1] + f * (b[1] - a[1])
	return 0.0


## Notch position (float, 48 = full out, 0 = full in) at time t after scram starts, from the profile.
static func notch_at(t: float, start_notch: float) -> float:
	if t <= 0.0:
		return start_notch
	var lo: float = 0.0
	var hi: float = start_notch
	for _i: int in range(60):
		var mid: float = 0.5 * (lo + hi)
		if time_to_notch(mid) > t:
			lo = mid
		else:
			hi = mid
	return maxf(0.0, hi)


## Time for a rod starting at start_notch to reach full in (notch 00), seconds.
static func time_to_full_in(start_notch: float) -> float:
	return time_to_notch(0.0)
