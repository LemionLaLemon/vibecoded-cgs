class_name TransientCatalog
extends RefCounted
## FSAR Chapter 15 transient and malfunction catalogue (plan Phase 6). Definitions only: each entry names
## the FSAR section that analyses the event, so the simulator can be checked against it later. No event is
## simulated yet. Section file names are in /home/lemion/Nuclear_Docs/CGS_FSAR/chapters/.
## NOTE: the event-to-section mapping was assigned from the chapter titles and has not been checked against
## each section's text. Verify before using a mapping.

const EVENTS: Array = [
	{"id": "TT-BYPASS", "name": "Turbine trip with bypass", "fsar": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "TT-NOBYPASS", "name": "Turbine trip without bypass", "fsar": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "MSIV", "name": "MSIV closure", "fsar": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "LOFW", "name": "Loss of feedwater", "fsar": "15.1_DECREASE_IN_REACTOR_COOLANT_TEMPERATURE.md"},
	{"id": "RPT", "name": "Recirculation pump trip", "fsar": "15.3_DECREASE_IN_REACTOR_COOLANT_SYSTEM_FLOW_RATE.md"},
	{"id": "RPS-SEIZURE", "name": "Recirculation pump seizure", "fsar": "15.3_DECREASE_IN_REACTOR_COOLANT_SYSTEM_FLOW_RATE.md"},
	{"id": "CRD-DROP", "name": "Control rod drop", "fsar": "15.4_REACTIVITY_AND_POWER_DISTRIBUTION_ANOMALIES.md"},
	{"id": "CRD-WITHDRAW", "name": "Continuous control rod withdrawal", "fsar": "15.4_REACTIVITY_AND_POWER_DISTRIBUTION_ANOMALIES.md"},
	{"id": "SBLOCA", "name": "Small break LOCA", "fsar": "15.6_DECREASE_IN_REACTOR_COOLANT_INVENTORY.md"},
	{"id": "LBLOCA", "name": "Large break LOCA", "fsar": "15.6_DECREASE_IN_REACTOR_COOLANT_INVENTORY.md"},
	{"id": "LOOP", "name": "Loss of offsite power", "fsar": "15.2_INCREASE_IN_REACTOR_PRESSURE.md"},
	{"id": "SBO", "name": "Station blackout", "fsar": "15.6_DECREASE_IN_REACTOR_COOLANT_INVENTORY.md"},
	{"id": "ATWS", "name": "Anticipated transient without scram", "fsar": "15.8_ANTICIPATED_TRANSIENTS_WITHOUT_SCRAM.md"},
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
