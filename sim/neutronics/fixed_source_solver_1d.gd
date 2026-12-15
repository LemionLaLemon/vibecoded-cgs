class_name FixedSourceSolver1D
extends RefCounted
## 1-D multigroup fixed-source solver: A phi = q by Gauss-Seidel over groups with a Thomas
## solve per group. GDScript port of ndiffusion FixedSourceSolver (cpp/src/solver_1d.cpp,
## MIT, Ben Whewell).

var valid: bool = false
var error_message: String = ""

var _mats: Materials
var _medium: PackedInt32Array
var _edges: PackedFloat64Array
var _epsilon: float
var _max_inner: int
var _verbose: bool
var _cells: int
var _groups: int
var _N: int
var _lower: PackedFloat64Array
var _diag: PackedFloat64Array
var _upper: PackedFloat64Array
var _tri: TridiagonalSolver


func _init(mats: Materials, medium_map: PackedInt32Array, edges_x: PackedFloat64Array,
		geom: int, bc: Array[BoundaryCondition], epsilon: float = 1e-8,
		max_inner: int = 1000, verbose: bool = false,
		bc_left: Array[BoundaryCondition] = []) -> void:
	_mats = mats
	_medium = medium_map
	_edges = edges_x
	_epsilon = epsilon
	_max_inner = max_inner
	_verbose = verbose
	_cells = medium_map.size()
	_groups = mats.n_groups
	_N = _cells + 1

	if bc.size() != _groups:
		error_message = "bc must have one entry per energy group"
	elif _cells < 1 or edges_x.size() != _cells + 1:
		error_message = "edges_x must have cells + 1 entries"
	elif mats.validation_error() != "":
		error_message = mats.validation_error()
	elif not NeutronLinalg.validate_increasing(edges_x):
		error_message = "edges_x must be strictly increasing"
	if error_message != "":
		push_error("FixedSourceSolver1D: " + error_message)
		return

	var on_axis: bool = geom != Discretization1D.Geometry.SLAB and edges_x[0] <= 0.0
	var left: Array[BoundaryCondition] = NeutronLinalg.low_edge_bc(bc_left, _groups, on_axis)
	if left.is_empty():
		error_message = "bc_left must be empty (reflective) or one entry per group; reflective on the r = 0 axis"
		push_error("FixedSourceSolver1D: " + error_message)
		return
	var geo: Dictionary = Discretization1D.geometry(geom, edges_x)
	var b: Dictionary = Discretization1D.bands(mats, medium_map, edges_x, geo["sa"], geo["vol"], bc, left)
	_lower = b["lower"]
	_diag = b["diag"]
	_upper = b["upper"]
	_tri = TridiagonalSolver.new(_N)
	valid = true


## source is public [cell * G + g]. Returns FixedSourceResult.
func solve(source: PackedFloat64Array) -> FixedSourceResult:
	var result: FixedSourceResult = FixedSourceResult.new()
	result.n_groups = _groups
	if not valid:
		return result
	if source.size() != _cells * _groups:
		push_error("FixedSourceSolver1D: source must have cells * n_groups elements")
		return result

	var src: PackedFloat64Array = PackedFloat64Array()
	src.resize(_groups * _N)
	src.fill(0.0)
	for g: int in range(_groups):
		for c: int in range(_cells):
			src[g * _N + c] = source[c * _groups + g]

	var phi: PackedFloat64Array = PackedFloat64Array()
	phi.resize(_groups * _N)
	phi.fill(0.0)
	var rhs: PackedFloat64Array = PackedFloat64Array()
	rhs.resize(_N)
	var lower_g: PackedFloat64Array = PackedFloat64Array()
	var diag_g: PackedFloat64Array = PackedFloat64Array()
	var upper_g: PackedFloat64Array = PackedFloat64Array()
	lower_g.resize(_N)
	diag_g.resize(_N)
	upper_g.resize(_N)
	var residual: float = 1.0
	var iter: int = 0

	while iter < _max_inner:
		iter += 1
		var phi_prev: PackedFloat64Array = phi.duplicate()
		for g: int in range(_groups):
			for i: int in range(_cells):
				var mat: int = _medium[i]
				var r: float = src[g * _N + i]
				for gp: int in range(_groups):
					if gp != g:
						r += _mats.sig_s(mat, g, gp) * phi[gp * _N + i]
				rhs[i] = r
			rhs[_cells] = 0.0
			var base: int = g * _N
			for i: int in range(_N):
				lower_g[i] = _lower[base + i]
				diag_g[i] = _diag[base + i]
				upper_g[i] = _upper[base + i]
			_tri.solve(lower_g, diag_g, upper_g, rhs)
			for i: int in range(_N):
				phi[base + i] = _tri.x[i]
		residual = NeutronLinalg.rel_l2_diff(phi, phi_prev)
		if _verbose:
			print("Iter: %d  residual: %s" % [iter, residual])
		if residual < _epsilon:
			break

	result.flux.resize(_cells * _groups)
	for g: int in range(_groups):
		for c: int in range(_cells):
			result.flux[c * _groups + g] = phi[g * _N + c]
	result.iterations = iter
	result.residual = residual
	result.converged = residual < _epsilon
	if not result.converged:
		push_warning("FixedSourceSolver1D: not converged after %d sweeps (residual %s)" % [_max_inner, residual])
	return result
