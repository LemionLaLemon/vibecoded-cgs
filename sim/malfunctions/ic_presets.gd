class_name IcPresets
extends RefCounted
## Initial condition presets (plan Phase 6). IC-05 is the FSAR rated state (3544 MWt, 1020 psig,
## Table 15.0-2 and 4.3). The other states are plan descriptions with ASSUMED values where the FSAR text
## gives none. Each preset records which values are from the FSAR.

const PRESETS: Dictionary = {
	"IC-01": {
		"name": "Cold shutdown", "mode": "SHUTDOWN", "power_pct": 0.0, "dome_psig": 0.0, "temp_f": 100.0,
		"rods_notch": 0, "xe": 0.0, "sm": 0.0, "source": "plan; temperature and mode assumed", "fsar": false,
	},
	"IC-02": {
		"name": "Approach to criticality", "mode": "STARTUP", "power_pct": 0.0, "dome_psig": 0.0, "temp_f": 200.0,
		"rods_notch": 0, "xe": 0.0, "sm": 0.0, "source": "plan; values assumed", "fsar": false,
	},
	"IC-03": {
		"name": "Hot standby, heat-up and pressurisation", "mode": "STARTUP", "power_pct": 0.0,
		"dome_psig": 500.0, "temp_f": 500.0, "rods_notch": 0, "xe": 0.0, "sm": 0.0,
		"source": "plan pressure range 500-920 psig; other values assumed", "fsar": false,
	},
	"IC-04": {
		"name": "Low power, turbine rolling", "mode": "RUN", "power_pct": 15.0, "dome_psig": 1020.0,
		"temp_f": 551.0, "rods_notch": 30, "xe": 0.5, "sm": 0.3,
		"source": "plan 15 % power; pressure from FSAR dome value; rods and Xe assumed", "fsar": false,
	},
	"IC-05": {
		"name": "100 % rated equilibrium", "mode": "RUN", "power_pct": 100.0, "dome_psig": 1020.0,
		"temp_f": 551.0, "rods_notch": 48, "xe": 0.5, "sm": 0.3,
		"source": "FSAR 15.0 Table 15.0-2 (3544 MWt uprate, 1020 psig dome, 426 F feedwater); rods and Xe assumed",
		"fsar": true,
	},
}


static func get_preset(id: String) -> Dictionary:
	return PRESETS.get(id, {})


static func ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k: String in PRESETS.keys():
		out.append(k)
	out.sort()
	return out
