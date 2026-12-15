class_name KEigenSolver2D
extends RefCounted
## 2-D structured finite-volume k-eigenvalue solver, XY or RZ.
##
## GDScript port of ndiffusion `KEigenSolver2D` (cpp/src/solver_2d_structured.cpp, MIT,
## Copyright (c) 2026 Ben Whewell). Default inner solver is block Gauss-Seidel over groups,
## with each within-group system solved by Jacobi-preconditioned CG on the volume-scaled
## symmetric operator. use_cg = false selects line-TDMA Gauss-Seidel instead.
##
## Public flux layout: [cell * G + g] with cell = i * ny + j.

enum Coords { XY, RZ }

const _SWEEP_CHANGE_TOL_SCALE: float = 1e-3

var valid: bool = false
var error_message: String = ""

var _op: Structured2DOperator
var _mats: Materials
var _medium: PackedInt32Array
var _epsilon: float
var _max_outer: int
var _max_inner: int
var _verbose: bool
var _use_cg: bool
var _line: TridiagonalSolver
var _last_inner_ok: bool = false


func _init(mats: Materials, medium_map: PackedInt32Array, edges_x: PackedFloat64Array,
		edges_y: PackedFloat64Array, geom: int, bc_x: Array[BoundaryCondition],
		bc_y: Array[BoundaryCondition], epsilon: float = 1e-8, max_outer: int = 200,
		max_inner: int = 1000, verbose: bool = false, use_cg: bool = true,
		bc_x_left: Array[BoundaryCondition] = [],
		bc_y_bottom: Array[BoundaryCondition] = []) -> void:
	_mats = mats
	_medium = medium_map
	_epsilon = epsilon
	_max_outer = max_outer
	_max_inner = max_inner
	_verbose = verbose
	_use_cg = use_cg
	_op = Structured2DOperator.new(mats, medium_map, edges_x, edges_y, geom,
		bc_x, bc_y, bc_x_left, bc_y_bottom)
	if _op.error_message != "":
		error_message = _op.error_message
		push_error("KEigenSolver2D: " + error_message)
		return
	_line = TridiagonalSolver.new(_op.nx + 1)
	valid = true


func n_cells() -> int:
	return _op.cells


func n_groups() -> int:
	return _op.groups


func solve() -> SolverResult:
	var result: SolverResult = SolverResult.new()
	result.n_groups = _op.groups
	if not valid:
		return result
	var cells: int = _op.cells
	var G: int = _op.groups
	var total: int = G * cells
	var phi: PackedFloat64Array = PackedFloat64Array()
	phi.resize(total)
	phi.fill(1.0 / sqrt(float(total)))

	var keff: float = 1.0
	var change: float = 1.0
	var dk: float = 1.0
	var iter: int = 0
	var inner_ok: bool = true

	while (change > _epsilon or dk > _epsilon) and iter < _max_outer:
		var phi_old: PackedFloat64Array = phi.duplicate()
		var keff_old: float = keff
		var source: PackedFloat64Array = NeutronLinalg.accumulate_fission(_mats, _medium, G, cells, cells, phi_old)
		phi = _solve_A(source, phi_old)
		if not _last_inner_ok:
			inner_ok = false
		keff = NeutronLinalg.norm2(phi)
		for i: int in range(total):
			phi[i] /= keff
		change = NeutronLinalg.l2_diff(phi, phi_old)
		dk = absf(keff - keff_old)
		if _verbose:
			print("Iter: %d  keff: %.8f  change: %s  dk: %s" % [iter + 1, keff, change, dk])
		iter += 1

	var converged: bool = change <= _epsilon and dk <= _epsilon
	if not inner_ok:
		push_warning("KEigenSolver2D: inner solve did not converge within %d sweeps" % _max_inner)
	if not converged:
		push_warning("KEigenSolver2D: outer power iteration not converged after %d iterations (change %s)" % [_max_outer, change])

	result.flux.resize(cells * G)
	for g: int in range(G):
		for c: int in range(cells):
			result.flux[c * G + g] = phi[g * cells + c]
	result.keff = keff
	result.iterations = iter
	result.residual = change
	result.converged = converged and inner_ok
	return result


func _solve_A(b: PackedFloat64Array, x0: PackedFloat64Array) -> PackedFloat64Array:
	if _use_cg:
		return _solve_A_cg(b, x0)
	return _solve_A_gs(b, x0)


## Line-TDMA block Gauss-Seidel over groups (ndiffusion solve_A_gs).
func _solve_A_gs(b: PackedFloat64Array, x0: PackedFloat64Array) -> PackedFloat64Array:
	var phi: PackedFloat64Array = x0.duplicate()
	var nx: int = _op.nx
	var ny: int = _op.ny
	var cells: int = _op.cells
	var n_x: int = nx + 1
	var lower: PackedFloat64Array = PackedFloat64Array()
	var diag_g: PackedFloat64Array = PackedFloat64Array()
	var upper_g: PackedFloat64Array = PackedFloat64Array()
	var rhs: PackedFloat64Array = PackedFloat64Array()
	lower.resize(n_x)
	diag_g.resize(n_x)
	upper_g.resize(n_x)
	rhs.resize(n_x)
	var floor_: SweepFloor = SweepFloor.new(3)
	_last_inner_ok = false
	for _inner: int in range(_max_inner):
		var phi_prev: PackedFloat64Array = phi.duplicate()
		for g: int in range(_op.groups):
			for j: int in range(ny):
				for i: int in range(nx):
					var flat: int = g * cells + i * ny + j
					var mat: int = _medium[i * ny + j]
					diag_g[i] = _op.diag[flat]
					lower[i] = -_op.a_W[flat] if i > 0 else 0.0
					upper_g[i] = -_op.a_E[flat]
					var r: float = b[flat]
					for gp: int in range(_op.groups):
						if gp != g:
							r += _mats.sig_s(mat, g, gp) * phi[gp * cells + i * ny + j]
					if j > 0:
						r += _op.a_S[flat] * phi[g * cells + i * ny + (j - 1)]
					if j < ny - 1:
						r += _op.a_N[flat] * phi[g * cells + i * ny + (j + 1)]
					rhs[i] = r
				lower[nx] = _op.ghost_lower[g]
				diag_g[nx] = _op.ghost_diag[g]
				upper_g[nx] = 0.0
				rhs[nx] = 0.0
				_line.solve(lower, diag_g, upper_g, rhs)
				for i: int in range(nx):
					phi[g * cells + i * ny + j] = _line.x[i]
		var change: float = NeutronLinalg.rel_l2_diff(phi, phi_prev)
		if change < _epsilon * _SWEEP_CHANGE_TOL_SCALE or floor_.reached(change):
			_last_inner_ok = true
			return phi
	return phi


## Block Gauss-Seidel over groups; each within-group SPD system solved with CG (ndiffusion solve_A_cg).
func _solve_A_cg(b: PackedFloat64Array, x0: PackedFloat64Array) -> PackedFloat64Array:
	var phi: PackedFloat64Array = x0.duplicate()
	var cells: int = _op.cells
	var G: int = _op.groups
	var floor_: SweepFloor = SweepFloor.new(1)
	var cg_tol: float = Structured2DOperator.cg_tolerance(_epsilon)
	var max_cg: int = 2 * cells + 50
	_last_inner_ok = false
	for _sweep: int in range(_max_inner):
		var phi_prev: PackedFloat64Array = phi.duplicate()
		var cg_all_ok: bool = true
		for g: int in range(G):
			var base: int = g * cells
			var rhs_g: PackedFloat64Array = PackedFloat64Array()
			rhs_g.resize(cells)
			for ij: int in range(cells):
				var mat: int = _medium[ij]
				var r: float = b[base + ij]
				for gp: int in range(G):
					if gp != g:
						r += _mats.sig_s(mat, g, gp) * phi[gp * cells + ij]
				rhs_g[ij] = r * _op.vol[ij]
			var x0_g: PackedFloat64Array = phi.slice(base, base + cells)
			var slice: PackedFloat64Array = _op.diags.slice(base, base + cells)
			var res: Dictionary = _op.cg_solve(base, rhs_g, x0_g, slice, cg_tol, max_cg)
			if not res["converged"]:
				cg_all_ok = false
			var x_g: PackedFloat64Array = res["x"]
			for ij: int in range(cells):
				phi[base + ij] = x_g[ij]
		var change: float = NeutronLinalg.rel_l2_diff(phi, phi_prev)
		if G == 1 or change < _epsilon * _SWEEP_CHANGE_TOL_SCALE or floor_.reached(change):
			_last_inner_ok = cg_all_ok
			return phi
	return phi
