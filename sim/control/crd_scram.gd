class_name CrdScram
extends RefCounted
## Control rod scram travel (plan Phase 2 CRD). Rods move from notch 48 (full out) to notch 00
## (full in). Scram insertion time is measured from scram pilot valve de-energization.
##
## FSAR 4.6 (Tech Spec scram insertion): positions 45, 39, 25, 5 with times 0.528, 0.866, 1.917,
## 3.437 s. The FSAR table does not state unambiguously which time pairs with which position
## (larger position number has the smaller time), so this model does not interpolate the table.
## Instead it uses a constant-speed scram to full insertion equal to the largest tabulated time
## (3.437 s), which is conservative for the plan's "< 7 s" requirement. Replace with the table
## once the pairing is confirmed.

const FULL_INSERTION_TIME_S: float = 3.437
const NOTCH_FULL_OUT: int = 48
const NOTCH_FULL_IN: int = 0


## Notch position (float, 48 = full out, 0 = full in) at time t after scram starts.
static func notch_at(t: float, start_notch: float) -> float:
	if t <= 0.0:
		return start_notch
	var frac: float = clampf(t / FULL_INSERTION_TIME_S, 0.0, 1.0)
	return start_notch - frac * (start_notch - float(NOTCH_FULL_IN))


static func time_to_full_in(start_notch: float) -> float:
	return FULL_INSERTION_TIME_S * (start_notch - float(NOTCH_FULL_IN)) / float(NOTCH_FULL_OUT - NOTCH_FULL_IN)
