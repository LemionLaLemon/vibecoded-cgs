class_name IndicatorSwitchLogic
extends RefCounted
## Rotary and key switch positions and indicating lamps (plan Phase 4). Pure logic.

var positions: PackedStringArray
var index: int = 0
var spring_return_to: int = -1   # index the switch springs back to on release, or -1 for none


func _init(pos: PackedStringArray, start: int = 0) -> void:
	positions = pos
	index = start


func current() -> String:
	return positions[index]


func turn_to(name: String) -> bool:
	var i: int = positions.find(name)
	if i < 0:
		return false
	index = i
	return true


func release() -> void:
	if spring_return_to >= 0:
		index = spring_return_to


## Lamp colour for a boolean indication with an alarm state.
static func lamp_colour(on: bool, alarm: bool) -> String:
	if alarm:
		return "red_flash" if on else "red_off"
	return "green" if on else "green_off"
