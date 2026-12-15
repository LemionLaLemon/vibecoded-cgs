class_name RodMatrixLogic
extends RefCounted
## Full Core Display logic for the 185 control rods (plan Phase 4). Notches 00 (full in) to 48
## (full out), FSAR 4.6 rod count. Indications: FULL IN, FULL OUT, ACCUM, SCRAM, DRIFT.

const NOTCH_MIN: int = 0
const NOTCH_MAX: int = 48

var positions: PackedInt32Array = PackedInt32Array()
var drift: PackedByteArray = PackedByteArray()
var accum_trouble: PackedByteArray = PackedByteArray()


func _init(rod_count: int = CGSConstants.CONTROL_ROD_COUNT) -> void:
	positions.resize(rod_count)
	positions.fill(NOTCH_MIN)
	drift.resize(rod_count)
	drift.fill(0)
	accum_trouble.resize(rod_count)
	accum_trouble.fill(0)


func set_position(rod: int, notch: int) -> bool:
	if rod < 0 or rod >= positions.size() or notch < NOTCH_MIN or notch > NOTCH_MAX:
		return false
	positions[rod] = notch
	return true


func count_full_in() -> int:
	var n: int = 0
	for p: int in positions:
		if p == NOTCH_MIN:
			n += 1
	return n


func count_full_out() -> int:
	var n: int = 0
	for p: int in positions:
		if p == NOTCH_MAX:
			n += 1
	return n


func count_drift() -> int:
	var n: int = 0
	for d: int in drift:
		n += d
	return n


func count_accum_trouble() -> int:
	var n: int = 0
	for a: int in accum_trouble:
		n += a
	return n
