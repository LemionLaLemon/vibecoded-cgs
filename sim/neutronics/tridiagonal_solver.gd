class_name TridiagonalSolver
extends RefCounted
## Thomas (TDMA) solver with preallocated scratch buffers.
## Port of ndiffusion solver_detail.hpp `thomas`. Result is written to `x` (own buffer).
## lower[0] and upper[n-1] are not referenced.

var x: PackedFloat64Array = PackedFloat64Array()
var _c: PackedFloat64Array = PackedFloat64Array()
var _d: PackedFloat64Array = PackedFloat64Array()
var _n: int = 0


func _init(n: int) -> void:
	_n = n
	x.resize(n)
	_c.resize(n)
	_d.resize(n)


func solve(lower: PackedFloat64Array, diag: PackedFloat64Array,
		upper: PackedFloat64Array, rhs: PackedFloat64Array) -> void:
	_c[0] = upper[0] / diag[0]
	_d[0] = rhs[0] / diag[0]
	for i: int in range(1, _n):
		var denom: float = diag[i] - lower[i] * _c[i - 1]
		_c[i] = upper[i] / denom
		_d[i] = (rhs[i] - lower[i] * _d[i - 1]) / denom
	x[_n - 1] = _d[_n - 1]
	for i: int in range(_n - 2, -1, -1):
		x[i] = _d[i] - _c[i] * x[i + 1]
