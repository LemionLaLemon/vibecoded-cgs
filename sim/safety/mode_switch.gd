class_name ModeSwitch
extends RefCounted
## Reactor mode switch effects on RPS trips (plan Phase 3 RPS). FSAR 7.2.
##
## FSAR statements used:
##   * With the mode switch in REFUEL or STARTUP, an IRM upscale or inoperative trip actuates a scram (FSAR 7.2).
##   * A 15 % APRM fast trip is active in STARTUP (FSAR 7.2).
##   * The SDV high-level trip bypass requires the mode switch in SHUTDOWN or REFUEL (FSAR 7.2).
## Positions: SHUTDOWN, REFUEL, STARTUP, RUN (plan Phase 3).

const SHUTDOWN: String = "SHUTDOWN"
const REFUEL: String = "REFUEL"
const STARTUP: String = "STARTUP"
const RUN: String = "RUN"
const POSITIONS: PackedStringArray = ["SHUTDOWN", "REFUEL", "STARTUP", "RUN"]


static func irm_trip_effective(mode: String) -> bool:
	return mode == REFUEL or mode == STARTUP


static func aprm_fast_trip_active(mode: String) -> bool:
	return mode == STARTUP


static func sdv_high_bypass_allowed(mode: String) -> bool:
	return mode == SHUTDOWN or mode == REFUEL
