class_name FixedSourceResult
extends RefCounted
## Output of a fixed-source solve. flux is row-major [cell * n_groups + g].

var flux: PackedFloat64Array = PackedFloat64Array()
var iterations: int = 0
var residual: float = INF
var converged: bool = false
var n_groups: int = 0
