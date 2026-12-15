class_name TimeDependentResult
extends RefCounted
## Snapshot of a time-dependent run. flux is [cell * n_groups + g]; precursors [cell * I + i].

var flux: PackedFloat64Array = PackedFloat64Array()
var time: float = 0.0
var steps: int = 0
var precursors: PackedFloat64Array = PackedFloat64Array()
var n_groups: int = 0
var n_precursor: int = 0
var converged: bool = true
