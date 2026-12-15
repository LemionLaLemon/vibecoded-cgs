class_name PanelData
extends RefCounted
## Panel population data (plan Phase 5). Each panel lists the components seen in the reference photos
## (docs/reference_index.md) or the FSAR text. Tags are as printed. "confidence" is for the panel ID:
##   confirmed = user confirmed or FSAR names the panel with this content
##   candidate = content from photos, panel ID inferred
## Component kinds: meter, switch, lamp, pushbutton, annunciator, recorder, rod_matrix, screen, key_switch.

const PANELS: Array = [
	{
		"id": "H13-P601", "title": "ECCS, ADS, MSIV and containment", "confidence": "confirmed",
		"source": "user-confirmed photos 2026-05-01-08-38-43-926, 08-40-31-658, 08-44-41-880",
		"components": [
			{"tag": "MSIV ISOLATION LOGIC A", "kind": "key_switch", "label": "DISARMED/ARMED"},
			{"tag": "MSIV ISOLATION LOGIC B", "kind": "key_switch", "label": "DISARMED/ARMED"},
			{"tag": "RHR-RMS-V/75A", "kind": "key_switch", "label": "DEACTIVATED"},
			{"tag": "RHR-RMS-V/75B", "kind": "key_switch", "label": "DEACTIVATED"},
			{"tag": "MS-RMS-ADS 30A", "kind": "pushbutton", "label": "ADS DIVISION 1 MANUAL INITIATION"},
			{"tag": "MS-RV-4C/5C", "kind": "lamp", "label": "ADS valves"},
			{"tag": "MS-RV-4D/4B", "kind": "lamp", "label": "ADS valves"},
			{"tag": "MS-RV-4A/5B/3D", "kind": "lamp", "label": "ADS valves"},
			{"tag": "MS-V-28A", "kind": "switch", "label": "MSIV A outboard"},
			{"tag": "MS-V-19", "kind": "switch", "label": "Main steam line drain outboard isolation"},
			{"tag": "RHR-V-8", "kind": "switch", "label": "RHR shutdown cooling suction outboard isolation"},
			{"tag": "MS-V-67A", "kind": "switch", "label": "Main steam line A drain"},
			{"tag": "MS-RV-2A", "kind": "switch", "label": "Safety relief valve, OFF/AUTO/OPEN"},
			{"tag": "MS-RV-1B", "kind": "switch", "label": "Safety relief valve, OFF/AUTO/OPEN"},
			{"tag": "MS-RV-1A", "kind": "switch", "label": "Safety relief valve, OFF/AUTO/OPEN"},
			{"tag": "MS-RV-5B", "kind": "switch", "label": "Safety relief valve, OFF/AUTO/OPEN"},
			{"tag": "CMS-LR-3", "kind": "meter", "label": "Suppression pool level"},
			{"tag": "CMS-TR-5", "kind": "recorder", "label": "Containment temperature recorder"},
			{"tag": "LPCS-P-1", "kind": "lamp", "label": "Pump plate"},
			{"tag": "RHR-P-2A", "kind": "lamp", "label": "Pump plate"},
		],
	},
	{
		"id": "H13-P602", "title": "Reactor recirculation and feedwater", "confidence": "confirmed",
		"source": "FSAR 7.7 (ASD setpoint station and VDT on H13-P602); photos 2026-05-01 recirc set (1.jpg, 2.jpg, 3.jpg)",
		"components": [
			{"tag": "RRC-P-1A", "kind": "switch", "label": "Motor interlock CB-RPT4A, pump control CB-RPT3A"},
			{"tag": "RRC-P-1B", "kind": "switch", "label": "Motor interlock CB-RPT4B, pump control CB-RPT3B"},
			{"tag": "CB-RRA", "kind": "switch", "label": "RRC-P-1A bus tie (SH-5)"},
			{"tag": "CB-RRB", "kind": "switch", "label": "RRC-P-1B bus tie"},
			{"tag": "RRC-V-23A", "kind": "switch", "label": "Pump suction"},
			{"tag": "RRC-V-67A", "kind": "switch", "label": "Pump discharge"},
			{"tag": "RRC-V-23B", "kind": "switch", "label": "Pump suction"},
			{"tag": "RRC-V-67B", "kind": "switch", "label": "Pump discharge"},
			{"tag": "RRC-M/A-MSTR/ASD", "kind": "meter", "label": "ASD master control station, total drive flow x1000 gpm"},
			{"tag": "RRC-M/A-ASDA", "kind": "meter", "label": "ASD A control station, loop drive flow x1000 gpm"},
			{"tag": "RRC-M/A-ASDB", "kind": "meter", "label": "ASD B control station, loop drive flow x1000 gpm"},
			{"tag": "RRC-TI-650", "kind": "screen", "label": "Pump suction temperature (recorder group)"},
			{"tag": "RRC-LS-1A", "kind": "screen", "label": "Recirc level switch readings"},
			{"tag": "RRC-LI-1", "kind": "meter", "label": "Oil level"},
			{"tag": "RRC-HMI-ASD/R", "kind": "screen", "label": "ASD remote HMI"},
		],
	},
	{
		"id": "H13-P800", "title": "Electrical benchboard (Board C)", "confidence": "confirmed",
		"source": "FSAR 8.3 ('Main control room - Board C (Panel P800)'); photos 1-8 with BUS, DIESEL and ANN PANEL labels",
		"components": [
			{"tag": "BUS SM-7", "kind": "meter", "label": "4.16 kV Division 1 normal and backup supply, kA and kV"},
			{"tag": "BUS SM-8", "kind": "meter", "label": "4.16 kV Division 2"},
			{"tag": "BUS SM-85", "kind": "meter", "label": "4.16 kV subbus"},
			{"tag": "BUS SM-75", "kind": "meter", "label": "4.16 kV subbus (partial read)"},
			{"tag": "BUS SM-1", "kind": "meter", "label": "4.16 kV feeders, normal and startup"},
			{"tag": "BUS SM-2", "kind": "meter", "label": "4.16 kV feeders, normal and startup"},
			{"tag": "BUS SM-3", "kind": "meter", "label": "4.16 kV feeders, normal and startup"},
			{"tag": "BUS SH-5", "kind": "meter", "label": "6.9 kV feeders"},
			{"tag": "BUS SH-6", "kind": "meter", "label": "6.9 kV feeders"},
			{"tag": "BUS 71 480 V", "kind": "meter", "label": "480 V distribution"},
			{"tag": "VITAL BUS US-PP", "kind": "meter", "label": "Vital bus voltage"},
			{"tag": "DIESEL GENERATOR 1", "kind": "meter", "label": "MW, Mvar, Hz, kA, kV, synchroscope"},
			{"tag": "DIESEL GENERATOR 2", "kind": "meter", "label": "Start/stop pushbuttons, synchroscope"},
			{"tag": "BUS 2 AND 4 TIE CB-2/4", "kind": "meter", "label": "Tie breaker amps"},
			{"tag": "NORMAL XFMR TR-N1 POWER", "kind": "meter", "label": "Normal transformer power, MW"},
			{"tag": "500 KV", "kind": "meter", "label": "500 kV area"},
			{"tag": "ANN PANEL P800-C2", "kind": "annunciator", "label": "Annunciator block"},
			{"tag": "ANN PANEL P800-C3", "kind": "annunciator", "label": "Annunciator block"},
			{"tag": "ANN PANEL P800-C4", "kind": "annunciator", "label": "Annunciator block"},
			{"tag": "ANN PANEL P800-C5", "kind": "annunciator", "label": "Annunciator block"},
		],
	},
	{
		"id": "H13-P603", "title": "Reactor core (RMW, APRM, RBM, SRM, IRM, SBLC, scram)", "confidence": "candidate",
		"source": "photos 2026-05-01-08-34-28-786, 08-34-31-968, 08-34-41-856, 08-56-44-150, 09-00-20-481; panel ID not seen on a plate",
		"components": [
			{"tag": "PPC-CRT-RWM", "kind": "screen", "label": "RMW operators console CRT"},
			{"tag": "APRM-MON-ODA1", "kind": "screen", "label": "APRM channels 1 and 3"},
			{"tag": "APRM-MON-ODA2", "kind": "screen", "label": "APRM channels 2 and 4"},
			{"tag": "RBM-MON-ODA/A", "kind": "screen", "label": "RBM channel A"},
			{"tag": "RBM-MON-ODA/B", "kind": "screen", "label": "RBM channel B"},
			{"tag": "SRM-LI-601A", "kind": "meter", "label": "SRM level/period (photo tag)"},
			{"tag": "SRM-LI-601B", "kind": "meter", "label": "SRM level/period (photo tag)"},
			{"tag": "SDV SYSTEM", "kind": "switch", "label": "SDV vent and drain test"},
			{"tag": "STANDBY LIQUID CONTROL", "kind": "key_switch", "label": "SBLC keyswitches and lamps"},
			{"tag": "REACTOR MODE", "kind": "switch", "label": "Reactor mode switch"},
			{"tag": "BYPASS SWITCH", "kind": "key_switch", "label": "RMW bypass"},
			{"tag": "FOUR ROD DISPLAY", "kind": "rod_matrix", "label": "Four-rod display"},
			{"tag": "ROD SELECT MATRIX", "kind": "rod_matrix", "label": "Rod select pushbuttons"},
			{"tag": "RFW CONTROL SYSTEM", "kind": "screen", "label": "Feedwater control"},
			{"tag": "CRD SYSTEM", "kind": "screen", "label": "Control rod drive system"},
		],
	},
	{
		"id": "H13-P835", "title": "Feedwater heater and MS preseparator drain level control (Board Y)", "confidence": "confirmed",
		"source": "photos 2026-05-01 1.jpg-9.jpg set (8.jpg, 9.jpg show the H13-P835 plate)",
		"components": [
			{"tag": "HD-LIC-9A", "kind": "screen", "label": "Level controller, MSR A drain tank"},
			{"tag": "HD-LIC-6A", "kind": "screen", "label": "Level controller"},
			{"tag": "HD-LIC-5A", "kind": "screen", "label": "Level controller, FW heater 5A"},
			{"tag": "HD-LIC-7A", "kind": "screen", "label": "Level controller, MSR A drain tank 3A"},
			{"tag": "HD-LIC-8A", "kind": "screen", "label": "Level controller"},
			{"tag": "HD-LIC-1A", "kind": "screen", "label": "Level controller"},
			{"tag": "HD-LIC-2A", "kind": "screen", "label": "Level controller"},
		],
	},
]


static func find(panel_id: String) -> Dictionary:
	for p: Dictionary in PANELS:
		if p["id"] == panel_id:
			return p
	return {}


static func component_count() -> int:
	var n: int = 0
	for p: Dictionary in PANELS:
		n += p["components"].size()
	return n
