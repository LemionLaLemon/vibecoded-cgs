class_name AnnunciatorTileLogic
extends RefCounted
## ISA-18.1 style annunciator tile state machine (plan Phase 3, used by Phase 4 components).
## States: NORMAL, ALARM_FLASH (horn on), ACK_STEADY, CLEARED_SLOW_FLASH (cleared, unacknowledged),
## RETURN_TO_NORMAL. Pure logic, no scene dependencies.

enum State { NORMAL, ALARM_FLASH, ACK_STEADY, CLEARED_SLOW_FLASH, RETURN_TO_NORMAL }

var state: int = State.NORMAL
var horn_on: bool = false
var _condition_active: bool = false


func set_condition(active: bool) -> void:
	if active and not _condition_active:
		_condition_active = true
		if state == State.NORMAL or state == State.RETURN_TO_NORMAL:
			state = State.ALARM_FLASH
			horn_on = true
		elif state == State.CLEARED_SLOW_FLASH:
			state = State.ALARM_FLASH
			horn_on = true
	elif not active and _condition_active:
		_condition_active = false
		if state == State.ALARM_FLASH or state == State.ACK_STEADY:
			state = State.CLEARED_SLOW_FLASH


func acknowledge() -> void:
	horn_on = false
	if state == State.ALARM_FLASH:
		state = State.ACK_STEADY
	elif state == State.CLEARED_SLOW_FLASH:
		state = State.RETURN_TO_NORMAL


func reset() -> void:
	if not _condition_active:
		state = State.NORMAL
		horn_on = false


func silence() -> void:
	horn_on = false


func lamp_pattern() -> String:
	match state:
		State.NORMAL:
			return "off"
		State.ALARM_FLASH:
			return "flash_fast"
		State.ACK_STEADY:
			return "steady"
		State.CLEARED_SLOW_FLASH:
			return "flash_slow"
		State.RETURN_TO_NORMAL:
			return "steady"
	return "off"
