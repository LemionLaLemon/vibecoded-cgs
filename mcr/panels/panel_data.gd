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
		"id": "H13-P603", "title": "Reactor core (RMW, APRM, RBM, SRM, IRM, SBLC, scram)", "confidence": "confirmed",
		"source": "user-confirmed panel ID 2026-12-16; photos 2026-05-01-08-34-28-786, 08-34-31-968, 08-34-41-856, 08-56-44-150, 09-00-20-481",
		"components": [
			{"tag": "PPC-CRT-RWM", "kind": "screen", "label": "RMW operators console CRT"},
			{"tag": "APRM-MON-ODA1", "kind": "screen", "label": "APRM channels 1 and 3"},
			{"tag": "APRM-MON-ODA2", "kind": "screen", "label": "APRM channels 2 and 4"},
			{"tag": "RBM-MON-ODA/A", "kind": "screen", "label": "RBM channel A"},
			{"tag": "RBM-MON-ODA/B", "kind": "screen", "label": "RBM channel B"},
			{"tag": "SRM-LCRM-600A", "kind": "meter", "label": "SRM A level, counts per second (photo 08-56-44)"},
			{"tag": "SRM-LCRM-600B", "kind": "meter", "label": "SRM B level, counts per second (photo 08-56-44)"},
			{"tag": "SRM-LI-601A", "kind": "meter", "label": "SRM A period, seconds (photo 08-56-44)"},
			{"tag": "SRM-LI-601B", "kind": "meter", "label": "SRM B period, seconds (photo 08-56-44)"},
			{"tag": "IRM-LR-603C", "kind": "screen", "label": "IRM/RBM/APRM recorder (plate under DX1000, photo 08-34-28)"},
			{"tag": "REACTOR MODE", "kind": "key_switch", "label": "Reactor mode switch"},
			{"tag": "RWM BYPASS SWITCH", "kind": "key_switch", "label": "RWM normal/bypass"},
			{"tag": "FOUR ROD DISPLAY", "kind": "rod_matrix", "label": "Four-rod display"},
			{"tag": "ROD SELECT MATRIX", "kind": "rod_matrix", "label": "Rod select pushbuttons"},
			{"tag": "REACTOR SCRAM LOGIC A1", "kind": "pushbutton", "label": "Manual scram, collared"},
			{"tag": "REACTOR SCRAM LOGIC B1", "kind": "pushbutton", "label": "Manual scram, collared"},
			{"tag": "REACTOR SCRAM LOGIC A2", "kind": "pushbutton", "label": "Manual scram, collared"},
			{"tag": "REACTOR SCRAM LOGIC B2", "kind": "pushbutton", "label": "Manual scram, collared"},
			{"tag": "IRM CHANNEL A", "kind": "switch", "label": "IRM range switch"},
			{"tag": "IRM CHANNEL B", "kind": "switch", "label": "IRM range switch"},
			{"tag": "IRM CHANNEL C", "kind": "switch", "label": "IRM range switch"},
			{"tag": "IRM CHANNEL D", "kind": "switch", "label": "IRM range switch"},
			{"tag": "IRM CHANNEL E", "kind": "switch", "label": "IRM range switch"},
			{"tag": "IRM CHANNEL F", "kind": "switch", "label": "IRM range switch"},
			{"tag": "IRM CHANNEL G", "kind": "switch", "label": "IRM range switch"},
			{"tag": "IRM CHANNEL H", "kind": "switch", "label": "IRM range switch"},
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
	{
		"id": "UNASSIGNED-TURBINE-BOP", "title": "Turbine, condenser and BOP (panel ID not seen)", "confidence": "photo-only",
		"source": "photos 08-29-44, 08-30-27, 08-57-37, 09-09-45, 09-10-34, 09-10-36, 09-19-08/11/29/48/56, 09-21-24 (DEH-MON-2, DEH-MON-3, TURBINE STATUS DISPLAY)",
		"components": [
			{"tag": "CONDENSER VACUUM CONTROL", "kind": "screen", "label": "Condenser vacuum control mimic"},
			{"tag": "AR-EX-1A", "kind": "switch", "label": "Gland steam condenser exhauster A"},
			{"tag": "AR-EX-1B", "kind": "switch", "label": "Gland steam condenser exhauster B"},
			{"tag": "AR-V-12A", "kind": "switch", "label": "Mechanical vacuum pump A discharge"},
			{"tag": "AR-V-12B", "kind": "switch", "label": "Mechanical vacuum pump B discharge"},
			{"tag": "DEH-MON-2", "kind": "screen", "label": "Turbine digital EH control display"},
			{"tag": "DEH-MON-3", "kind": "screen", "label": "Turbine valve status display"},
			{"tag": "TURBINE STATUS DISPLAY", "kind": "screen", "label": "Plant HMI screen"},
			{"tag": "SEAL STEAM EVAP", "kind": "switch", "label": "Seal steam evaporator"},
			{"tag": "STEAM EVAPORATORS", "kind": "switch", "label": "Steam evaporators"},
			{"tag": "OFF GAS SYSTEM", "kind": "screen", "label": "Off gas mimic (yellow piping)"},
			{"tag": "GENERATOR MONITOR", "kind": "recorder", "label": "Generator monitor recorders"},
			{"tag": "CMS-TR-5", "kind": "recorder", "label": "Recorder photographed on turbine side (also on P601)"},
		],
	},
	{
		"id": "UNASSIGNED-RADIATION-MONITORS", "title": "Area and process radiation monitors (panel ID not seen)", "confidence": "photo-only",
		"source": "photos 09-28-30, 09-29-21, 09-29-42, 09-29-47, 10-01-03, 10-01-06, 10-01-15, 10-01-18",
		"components": [
			{"tag": "ARM-E/S-603A", "kind": "screen", "label": "Area radiation monitor modules, channels 1-10"},
			{"tag": "ARM-E/S-603B", "kind": "screen", "label": "Area radiation monitor modules, channels 11-20"},
			{"tag": "ARM-E/S-603C", "kind": "screen", "label": "Area radiation monitor modules, channels 21-30"},
			{"tag": "ARM-RIS-9", "kind": "screen", "label": "RHR pump A room, reactor building 422 ft"},
			{"tag": "ARM-RIS-10", "kind": "screen", "label": "RHR pump B room, reactor building 422 ft"},
			{"tag": "ARM-RIS-11", "kind": "screen", "label": "RHR pump C room, reactor building 422 ft"},
			{"tag": "ARM-RIS-12", "kind": "screen", "label": "RCIC pump room, reactor building 422 ft"},
			{"tag": "ARM-RIS-13", "kind": "screen", "label": "HPCS pump room, reactor building 422 ft"},
			{"tag": "FDR-RIS-606", "kind": "meter", "label": "Radwaste effluent radiation monitor"},
			{"tag": "D21-S004", "kind": "screen", "label": "Area radiation monitor, DIV-A, channel CH-19"},
		],
	},
	{
		"id": "UNASSIGNED-RWCU-DRAIN-LEAKAGE", "title": "RWCU, reactor building drain sump and leakage monitoring (panel ID not seen)", "confidence": "photo-only",
		"source": "photos 10-01-03, 10-01-06, 10-01-15, 10-01-18",
		"components": [
			{"tag": "RWCU", "kind": "screen", "label": "Bailey module rack, RWCU plate"},
			{"tag": "REACTOR BUILDING EQUIPMENT DRAIN SUMP FLOW", "kind": "screen", "label": "Timers (Eagle Signal, Cycl-Flex)"},
			{"tag": "LEAK DETECTION MONITOR", "kind": "screen", "label": "Leak detection monitor (photo 10-01-03)"},
		],
	},
	{
		"id": "UNASSIGNED-PPC-OPS", "title": "Operator workstations and process computer screens (panel ID not seen)", "confidence": "photo-only",
		"source": "photos 08-45-09, 08-45-13, 08-57-37, 09-00-20",
		"components": [
			{"tag": "TDASV.rdox", "kind": "screen", "label": "Rod worth workstation screen"},
			{"tag": "PPC SOFT OVERLAY", "kind": "screen", "label": "Plant overview (partial read)"},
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
