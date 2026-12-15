class_name TransientCatalog
extends RefCounted
## FSAR Chapter 15 transient and malfunction catalogue (plan Phase 6). Definitions only. Each entry names the
## FSAR section number whose heading was checked against the section file (tests/test_transients.gd). No event
## is simulated yet. Files are in /home/lemion/Nuclear_Docs/CGS_FSAR/chapters/.
## Mapping notes: SBO uses §15.2.6 (loss of AC power); the ATWS version is §15.8.3 and is catalogued separately.

const EVENTS: Array = [
	{"id": "TT-BYPASS", "name": "Turbine trip with bypass", "section": "15.2.3", "file": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "TT-NOBYPASS", "name": "Turbine trip without bypass", "section": "15.2.3", "file": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "MSIV", "name": "MSIV closure", "section": "15.2.4", "file": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "LOFW", "name": "Loss of feedwater flow", "section": "15.2.7", "file": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "RPT", "name": "Recirculation pump trip", "section": "15.3.1", "file": "15.3_DECREASE_IN_REACTOR_COOLANT_SYSTEM_FLOW_RATE.md"},
	{"id": "RPS-SEIZURE", "name": "Recirculation pump seizure", "section": "15.3.3", "file": "15.3_DECREASE_IN_REACTOR_COOLANT_SYSTEM_FLOW_RATE.md"},
	{"id": "CRD-DROP", "name": "Control rod drop accident", "section": "15.4.9", "file": "15.4_REACTIVITY_AND_POWER_DISTRIBUTION_ANOMALIES.md"},
	{"id": "CRD-WITHDRAW", "name": "Rod withdrawal error, at power", "section": "15.4.2", "file": "15.4_REACTIVITY_AND_POWER_DISTRIBUTION_ANOMALIES.md"},
	{"id": "SBLOCA", "name": "Small break LOCA (spectrum)", "section": "15.6.5", "file": "15.6_DECREASE_IN_REACTOR_COOLANT_INVENTORY.md"},
	{"id": "LBLOCA", "name": "Large break LOCA (spectrum)", "section": "15.6.5", "file": "15.6_DECREASE_IN_REACTOR_COOLANT_INVENTORY.md"},
	{"id": "LOOP", "name": "Loss of offsite power (loss of AC power)", "section": "15.2.6", "file": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "SBO", "name": "Station blackout", "section": "15.2.6", "file": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "ATWS", "name": "Anticipated transient without scram (general)", "section": "15.8.0", "file": "15.8_ANTICIPATED_TRANSIENTS_WITHOUT_SCRAM.md"},
]


static func ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for e: Dictionary in EVENTS:
		out.append(e["id"])
	return out


static func find(id: String) -> Dictionary:
	for e: Dictionary in EVENTS:
		if e["id"] == id:
			return e
	return {}
