class_name RpsLogic
extends RefCounted
## Reactor protection scram signals (plan Phase 3 RPS). FSAR 7.2 Table 7.2-1 instruments and the
## setpoints FSAR 15.0 Table 15.0-2 gives (CGS column).
##
## Used FSAR values:
##   * RPV low water level 3 scram: 540.5 in above the vessel datum (FSAR 5.3, 7.2)
##   * RPV high pressure scram: 1086 psig (FSAR 15.0 Table 15.0-2 item 28, CGS column)
##   * Scram discharge volume high water level: an input (setpoint not extracted from FSAR text)
## Not implemented here: NMS trips (sim/safety/nms_logic.gd), drywell high pressure (setpoint not
## extracted), MSIV closure and turbine valve closure (sources in FSAR 7.2 with setpoints not extracted).

const LEVEL3_SCRAM_IN: float = 540.5
const HIGH_PRESSURE_SCRAM_PSIG: float = 1086.0
const PSI_TO_MPA: float = 6.894757e-3


static func level3_trip(level_in: float) -> bool:
	return level_in <= LEVEL3_SCRAM_IN


static func high_pressure_trip(dome_psig: float) -> bool:
	return dome_psig >= HIGH_PRESSURE_SCRAM_PSIG


## Scram requires at least one trip. Returns the list of active trip names.
static func active_trips(level_in: float, dome_psig: float, manual_scram: bool, sdv_high: bool) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if level3_trip(level_in):
		out.append("RPV_LOW_LEVEL_3")
	if high_pressure_trip(dome_psig):
		out.append("RPV_HIGH_PRESSURE")
	if manual_scram:
		out.append("MANUAL")
	if sdv_high:
		out.append("SDV_HIGH_LEVEL")
	return out
