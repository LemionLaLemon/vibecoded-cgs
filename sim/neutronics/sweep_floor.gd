class_name SweepFloor
extends RefCounted
## Ends an inner sweep loop once it has hit round-off (ndiffusion SweepFloor).
## Stops once `patience` sweeps have passed without beating the best change, counting
## only changes below 1e-6.

var _patience: int
var _stalled: int = 0
var _best: float = INF


func _init(patience: int = 1) -> void:
	_patience = patience


func reached(change: float) -> bool:
	if change < _best:
		_best = change
		_stalled = 0
	elif change < 1e-6:
		_stalled += 1
	return _stalled >= _patience
