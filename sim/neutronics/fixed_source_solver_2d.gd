class_name FixedSourceSolver2D
extends RefCounted
## 2-D structured fixed-source solver, XY or RZ. Default is CG within each group with block
## Gauss-Seidel over groups; use_cg = false selects line-TDMA Gauss-Seidel.
## GDScript port of ndiffusion FixedSourceSolver2D (cpp/src/solver_2d_structured.cpp, MIT).
## Source and flux are public [cell * G + g], cell = i * ny + j.

var valid: bool = false
var error_message: String = ""

var _op: Structured2DOperator
var _mats: Materials
var _medium: PackedInt32Array
var _epsilon: float
var _max_inner: int
var _verbose: bool
var _use_cg: bool
var _line: TridiagonalSolver


func _init(mats: Materials, medium_map: PackedInt32Array, edges_x: PackedFloat64Array,
		edges_y: PackedFloat64Array, geom: int, bc_x: Array[BoundaryCondition],
		bc_y: Array[BoundaryCondition], epsilon: float = 1e-8, max_inner: int = 1000,
		verbose: bool = false, use_cg: bool = true,
		bc_x_left: Array[BoundaryCondition] = [],
		bc_y_bottom: Array[BoundaryCondition] = []) -> void:
	_mats = mats
	_medium = medium_map
	_epsilon = epsilon
	_max_inner = max_inner
	_verbose = verbose
	_use_cg = use_cg
	_op = Structured2DOperator.new(mats, medium_map, edges_x, edges_y, geom,
		bc_x, bc_y, bc_x_left, bc_y_bottom)
	if _op.error_message != "":
		error_message = _op.error_message
		push_error("FixedSourceSolver2D: " + error_message)
		return
	_line = TridiagonalSolver.new(_op.nx + 1)
	valid = true


func solve(source: PackedFloat64Array) -> FixedSourceResult:
	var result: FixedSourceResult = FixedSourceResult.new()
	result.n_groups = _op.groups
	if not valid:
		return result
	var cells: int = _op.cells
	var G: int = _op.groups
	if source.size() != cells * G:
		push_error("FixedSourceSolver2D: source must have nx*ny * n_groups elements")
		return result
	var src: PackedFloat64Array = PackedFloat64Array()
	src.resize(G * cells)
	for g: int in range(G):
		for c: int in range(cells):
			src[g * cells + c] = source[c * G + g]

	var phi: PackedFloat64Array = PackedFloat64Array()
	phi.resize(G * cells)
	phi.fill(0.0)
	var residual: float = 1.0
	var cg_ok: bool = true
	var iter: int = 0
	if _use_cg:
		var out: Dictionary = _solve_cg(src, phi)
		phi = out["phi"]
		residual = out["residual"]
		iter = out["iter"]
		cg_ok = out["cg_ok"]
	else:
		var out_gs: Dictionary = _solve_gs(src, phi)
		phi = out_gs["phi"]
		residual = out_gs["residual"]
		iter = out_gs["iter"]

	result.flux.resize(cells * G)
	for g: int in range(G):
		for c: int in range(cells):
			result.flux[c * G + g] = phi[g * cells + c]
	result.iterations = iter
	result.residual = residual
	result.converged = residual < _epsilon and cg_ok
	if not result.converged:
		push_warning("FixedSourceSolver2D: not converged after %d sweeps (residual %s)" % [_max_inner, residual])
	return result


func _solve_gs(src: PackedFloat64Array, phi0: PackedFloat64Array) -> Dictionary:
	var phi: PackedFloat64Array = phi0.duplicate()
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
	var iter: int = 0
	var residual: float = 1.0
	while iter < _max_inner:
		iter += 1
		var phi_prev: PackedFloat64Array = phi.duplicate()
		for g: int in range(_op.groups):
			for j: int in range(ny):
				for i: int in range(nx):
					var flat: int = g * cells + i * ny + j
					var mat: int = _medium[i * ny + j]
					diag_g[i] = _op.diag[flat]
					lower[i] = -_op.a_W[flat] if i > 0 else 0.0
					upper_g[i] = -_op.a_E[flat]
					var r: float = src[flat]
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
		residual = NeutronLinalg.rel_l2_diff(phi, phi_prev)
		if _verbose:
			print("Iter: %d  residual: %s" % [iter, residual])
		if residual < _epsilon:
			break
	return {"phi": phi, "residual": residual, "iter": iter}


func _solve_cg(src: PackedFloat64Array, phi0: PackedFloat64Array) -> Dictionary:
	var phi: PackedFloat64Array = phi0.duplicate()
	var cells: int = _op.cells
	var G: int = _op.groups
	var cg_tol: float = Structured2DOperator.cg_tolerance(_epsilon)
	var max_cg: int = 2 * cells + 50
	var floor_: SweepFloor = SweepFloor.new(1)
	var iter: int = 0
	var residual: float = 1.0
	var cg_ok: bool = true
	while iter < _max_inner:
		iter += 1
		var phi_prev: PackedFloat64Array = phi.duplicate()
		cg_ok = true
		for g: int in range(G):
			var base: int = g * cells
			var rhs_g: PackedFloat64Array = PackedFloat64Array()
			rhs_g.resize(cells)
			for ij: int in range(cells):
				var mat: int = _medium[ij]
				var r: float = src[base + ij]
				for gp: int in range(G):
					if gp != g:
						r += _mats.sig_s(mat, g, gp) * phi[gp * cells + ij]
				rhs_g[ij] = r * _op.vol[ij]
			var x0_g: PackedFloat64Array = phi.slice(base, base + cells)
			var slice: PackedFloat64Array = _op.diags.slice(base, base + cells)
			var res: Dictionary = _op.cg_solve(base, rhs_g, x0_g, slice, cg_tol, max_cg)
			if not res["converged"]:
				cg_ok = false
			var x_g: PackedFloat64Array = res["x"]
			for ij: int in range(cells):
				phi[base + ij] = x_g[ij]
		residual = NeutronLinalg.rel_l2_diff(phi, phi_prev)
		if _verbose:
			print("Sweep: %d  residual: %s" % [iter, residual])
		if residual < _epsilon or floor_.reached(residual):
			break
	return {"phi": phi, "residual": residual, "iter": iter, "cg_ok": cg_ok}
