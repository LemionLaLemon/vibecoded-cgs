class_name TagRegistry
extends RefCounted
## Hover-inspection tag registry (plan Phase 4). Each entry names an equipment tag as printed on
## the photos or the FSAR, with a description. Values are placeholders until the plant model
## publishes them. Entries are only added where the tag is in the photos or the FSAR text.

const TAGS: Dictionary = {
	"RRC-P-1A": "Reactor recirculation pump A",
	"RRC-P-1B": "Reactor recirculation pump B",
	"RRC-V-23A": "Recirc pump A suction valve",
	"RRC-V-67A": "Recirc pump A discharge valve",
	"LPCS-P-1": "Low pressure core spray pump",
	"RHR-P-2A": "Residual heat removal pump 2A",
	"RHR-V-8": "RHR shutdown cooling suction outboard isolation",
	"MS-V-19": "Main steam line drain outboard isolation",
	"MS-V-28A": "Main steam isolation valve A outboard",
	"MS-RV-2A": "Safety relief valve 2A",
	"MS-RMS-ADS 30A": "ADS division 1 manual initiation",
	"CMS-LR-3": "Suppression pool level",
	"CMS-TR-5": "Containment temperature recorder",
	"CB-RRA": "RRC-P-1A bus tie breaker",
	"CB-RPT4A": "RRC-P-1A motor interlock breaker",
	"BUS SM-7": "4.16 kV Class 1E bus, Division 1",
	"BUS SM-8": "4.16 kV Class 1E bus, Division 2",
	"BUS SM-85": "4.16 kV feeder breaker (non-1E subbus)",
	"H13-P835": "Feedwater heater and MS preseparator drain level control board Y",
}


static func describe(tag: String) -> String:
	if TAGS.has(tag):
		return "%s: %s" % [tag, TAGS[tag]]
	return "%s: no description in registry" % tag


static func known(tag: String) -> bool:
	return TAGS.has(tag)
