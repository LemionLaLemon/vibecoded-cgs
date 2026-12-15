class_name SolverResult
extends RefCounted
## Output of a k-eigenvalue solve. flux is row-major [cell * n_groups + g].

var flux: PackedFloat64Array = PackedFloat64Array()
var keff: float = 0.0
var iterations: int = 0
var residual: float = INF
var converged: bool = false
var n_groups: int = 0
