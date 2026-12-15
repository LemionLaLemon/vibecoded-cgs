class_name KEigenSolver2D
extends RefCounted
## 2-D structured finite-volume k-eigenvalue solver, XY or RZ.
##
## GDScript port of ndiffusion `KEigenSolver2D` (cpp/src/solver_2d_structured.cpp, MIT,
## Copyright (c) 2026 Ben Whewell). Default inner solver is block Gauss-Seidel over groups,
## with each within-group system solved by Jacobi-preconditioned CG on the volume-scaled
## symmetric operator. `use_cg = false` selects line-TDMA Gauss-Seidel instead.
##
## Layout: cell (i, j) = i-th x (or axial z) and j-th y (or radial r) index.
##   medium_map[i*ny + j], flux[g*cells + i*ny + j] internally; the public flux is
##   [cell*G + g], with cell = i*ny + j.
##   XY: x, y Cartesian.  RZ: x = z (axial), y = r (radial); the r = 0 axis is the
##   bottom y face and must stay reflective.

enum Coords { XY, RZ }

const _SWEEP_CHANGE_TOL_SCALE: float = 1e-3

var _mats: Materials
var _medium: PackedInt32Array
var _edges_x: PackedFloat64Array
var _edges_y: PackedFloat64Array
var _geom: int
var _bc_x: Array[BoundaryCondition]
var _bc_y: Array[BoundaryCondition]
var _bc_x_left: Array[BoundaryCondition]
var _bc_y_bottom: Array[BoundaryCondition]
var _epsilon: float
var _max_outer: int
var _max_inner: int
var _verbose: bool
var _use_cg: bool

var _nx: int = 0
var _ny: int = 0
var _groups: int = 0
var _cells: int = 0

var _vol: PackedFloat64Array = PackedFloat64Array()
var _a_W: PackedFloat64Array = PackedFloat64Array()
var _a_E: PackedFloat64Array = PackedFloat64Array()
var _a_S: PackedFloat64Array = PackedFloat64Array()
var _a_N: PackedFloat64Array = PackedFloat64Array()
var _diag: PackedFloat64Array = PackedFloat64Array()
var _ghost_diag: PackedFloat64Array = PackedFloat64Array()
var _ghost_lower: PackedFloat64Array = PackedFloat64Array()

# Symmetrized (volume-integrated) operator for the CG path.
var _aWs: PackedFloat64Array = PackedFloat64Array()
var _aEs: PackedFloat64Array = PackedFloat64Array()
var _aSs: PackedFloat64Array = PackedFloat64Array()
var _aNs: PackedFloat64Array = PackedFloat64Array()
var _diags: PackedFloat64Array = PackedFloat64Array()

var _line: TridiagonalSolver
var _last_inner_ok: bool = false

var valid: bool = false
var error_message: String = ""


func _init(
		mats: Materials,
		medium_map: PackedInt32Array,
		edges_x: PackedFloat64Array,
		edges_y: PackedFloat64Array,
		geom: int,
		bc_x: Array[BoundaryCondition],
		bc_y: Array[BoundaryCondition],
		epsilon: float = 1e-8,
		max_outer: int = 200,
		max_inner: int = 1000,
		verbose: bool = false,
		use_cg: bool = true,
		bc_x_left: Array[BoundaryCondition] = [],
		bc_y_bottom: Array[BoundaryCondition] = []) -> void:
	_mats = mats
	_medium = medium_map
	_edges_x = edges_x
	_edges_y = edges_y
	_geom = geom
	_bc_x = bc_x
	_bc_y = bc_y
	_bc_x_left = bc_x_left
	_bc_y_bottom = bc_y_bottom
	_epsilon = epsilon
	_max_outer = max_outer
	_max_inner = max_inner
	_verbose = verbose
	_use_cg = use_cg
	_nx = edges_x.size() - 1
	_ny = edges_y.size() - 1
	_groups = mats.n_groups
	_cells = _nx * _ny

	error_message = _validate()
	if error_message != "":
		push_error("KEigenSolver2D: " + error_message)
		return

	var on_axis_y: bool = _geom == Coords.RZ and _edges_y[0] <= 0.0
	_bc_x_left = NeutronLinalg.low_edge_bc(_bc_x_left, _groups, false)
	_bc_y_bottom = NeutronLinalg.low_edge_bc(_bc_y_bottom, _groups, on_axis_y)
	if _bc_x_left.is_empty() or _bc_y_bottom.is_empty():
		error_message = "left/bottom BC must be empty (reflective) or one entry per group; bottom must be reflective on the r = 0 axis"
		push_error("KEigenSolver2D: " + error_message)
		return

	var sa_x: PackedFloat64Array = PackedFloat64Array()
	var sa_y: PackedFloat64Array = PackedFloat64Array()
	_compute_geometry(sa_x, sa_y)
	_build_coefficients(sa_x, sa_y)
	_build_symmetric_coefficients()
	_line = TridiagonalSolver.new(_nx + 1)
	valid = true


func n_cells() -> int:
	return _cells


func n_groups() -> int:
	return _groups


func solve() -> SolverResult:
	var result: SolverResult = SolverResult.new()
	result.n_groups = _groups
	if not valid:
		return result

	var total: int = _groups * _cells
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
		var source: PackedFloat64Array = _apply_B(phi_old)
		phi = _solve_A(source, phi_old)
		if not _last_inner_ok:
			inner_ok = false
		keff = NeutronLinalg.norm2(phi)
		for i: int in range(total):
			phi[i] /= keff
		change = NeutronLinalg.l2_diff(phi, phi_old)
		dk = absf(keff - keff_old)
		if _verbose:
			print("Iter: %3d  keff: %.8f  change: %.2e  dk: %.2e" % [iter + 1, keff, change, dk])
		iter += 1

	var converged: bool = change <= _epsilon and dk <= _epsilon
	if not inner_ok:
		push_warning("KEigenSolver2D: inner solve did not converge within %d sweeps" % _max_inner)
	if not converged:
		push_warning("KEigenSolver2D: outer power iteration not converged after %d iterations (change %.2e)" % [_max_outer, change])

	result.flux.resize(_cells * _groups)
	for g: int in range(_groups):
		for c: int in range(_cells):
			result.flux[c * _groups + g] = phi[g * _cells + c]
	result.keff = keff
	result.iterations = iter
	result.residual = change
	result.converged = converged and inner_ok
	return result


# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

func _validate() -> String:
	if _bc_x.size() != _groups:
		return "bc_x must have one entry per energy group"
	if _bc_y.size() != _groups:
		return "bc_y must have one entry per energy group"
	if _medium.size() != _cells:
		return "medium_map size must equal nx * ny"
	if _edges_x.size() < 2 or _edges_y.size() < 2:
		return "edges_x and edges_y must each have at least 2 entries"
	var mat_err: String = _mats.validation_error()
	if mat_err != "":
		return mat_err
	if not NeutronLinalg.validate_increasing(_edges_x):
		return "edges_x must be strictly increasing"
	if not NeutronLinalg.validate_increasing(_edges_y):
		return "edges_y must be strictly increasing"
	for m: int in _medium:
		if m < 0 or m >= _mats.n_mat:
			return "medium_map contains a material index out of range"
	return ""


## Geometry: sa_x[(nx+1)*ny] face areas on x faces, sa_y[nx*(ny+1)] on y faces, vol[nx*ny].
func _compute_geometry(sa_x: PackedFloat64Array, sa_y: PackedFloat64Array) -> void:
	_vol.resize(_cells)
	sa_x.resize((_nx + 1) * _ny)
	sa_y.resize(_nx * (_ny + 1))
	if _geom == Coords.XY:
		for i: int in range(_nx + 1):
			for j: int in range(_ny):
				sa_x[i * _ny + j] = _edges_y[j + 1] - _edges_y[j]
		for i: int in range(_nx):
			for j: int in range(_ny + 1):
				sa_y[i * (_ny + 1) + j] = _edges_x[i + 1] - _edges_x[i]
		for i: int in range(_nx):
			for j: int in range(_ny):
				_vol[i * _ny + j] = (_edges_x[i + 1] - _edges_x[i]) * (_edges_y[j + 1] - _edges_y[j])
	else:
		for i: int in range(_nx + 1):
			for j: int in range(_ny):
				sa_x[i * _ny + j] = PI * (_edges_y[j + 1] * _edges_y[j + 1] - _edges_y[j] * _edges_y[j])
		for i: int in range(_nx):
			for j: int in range(_ny + 1):
				sa_y[i * (_ny + 1) + j] = 2.0 * PI * _edges_y[j] * (_edges_x[i + 1] - _edges_x[i])
		for i: int in range(_nx):
			for j: int in range(_ny):
				_vol[i * _ny + j] = PI * (_edges_y[j + 1] * _edges_y[j + 1] - _edges_y[j] * _edges_y[j]) \
					* (_edges_x[i + 1] - _edges_x[i])


static func _d_harm(a: float, b: float) -> float:
	return 2.0 * a * b / (a + b)


## Stencil coefficients (per unit volume), matching build_coefficients_2d.
func _build_coefficients(sa_x: PackedFloat64Array, sa_y: PackedFloat64Array) -> void:
	_a_W.resize(_groups * _cells)
	_a_E.resize(_groups * _cells)
	_a_S.resize(_groups * _cells)
	_a_N.resize(_groups * _cells)
	_diag.resize(_groups * _cells)
	_a_W.fill(0.0)
	_a_E.fill(0.0)
	_a_S.fill(0.0)
	_a_N.fill(0.0)
	_diag.fill(0.0)
	_ghost_diag.resize(_groups)
	_ghost_lower.resize(_groups)

	var dx_last: float = _edges_x[_nx] - _edges_x[_nx - 1]
	var dy_last: float = _edges_y[_ny] - _edges_y[_ny - 1]

	for g: int in range(_groups):
		_ghost_diag[g] = 0.5 * _bc_x[g].A + _bc_x[g].B / dx_last
		_ghost_lower[g] = 0.5 * _bc_x[g].A - _bc_x[g].B / dx_last

		# Top-face absorption factor for j = ny-1.
		var num_top: float = 0.5 * _bc_y[g].A - _bc_y[g].B / dy_last
		var denom_top: float = 0.5 * _bc_y[g].A + _bc_y[g].B / dy_last
		var alpha_top: float = (-num_top / denom_top) if absf(denom_top) > 1e-30 else 1.0

		for i: int in range(_nx):
			var dx: float = _edges_x[i + 1] - _edges_x[i]
			for j: int in range(_ny):
				var flat: int = g * _cells + i * _ny + j
				var mat: int = _medium[i * _ny + j]
				var dy: float = _edges_y[j + 1] - _edges_y[j]
				var V: float = _vol[i * _ny + j]
				var D_ij: float = _mats.d(mat, g)

				# East x-coupling
				var mat_e: int = _medium[(i + 1) * _ny + j] if i < _nx - 1 else mat
				var dx_e: float = (_edges_x[i + 2] - _edges_x[i + 1]) if i < _nx - 1 else dx
				var D_e: float = _d_harm(D_ij, _mats.d(mat_e, g))
				var coef_e: float = D_e * sa_x[(i + 1) * _ny + j] / (0.5 * (dx + dx_e) * V)
				_diag[flat] += coef_e
				_a_E[flat] = coef_e

				# West x-coupling
				if i > 0:
					var mat_w: int = _medium[(i - 1) * _ny + j]
					var dx_w: float = _edges_x[i] - _edges_x[i - 1]
					var D_w: float = _d_harm(D_ij, _mats.d(mat_w, g))
					var coef_w: float = D_w * sa_x[i * _ny + j] / (0.5 * (dx_w + dx) * V)
					_diag[flat] += coef_w
					_a_W[flat] = coef_w
				else:
					var alpha: float = NeutronLinalg.robin_ghost_ratio(_bc_x_left[g], dx)
					_diag[flat] += D_ij * sa_x[j] / (dx * V) * (1.0 - alpha)

				# North y-coupling
				var mat_n: int = _medium[i * _ny + (j + 1)] if j < _ny - 1 else mat
				var dy_n: float = (_edges_y[j + 2] - _edges_y[j + 1]) if j < _ny - 1 else dy
				var D_n: float = _d_harm(D_ij, _mats.d(mat_n, g))
				var coef_n: float = D_n * sa_y[i * (_ny + 1) + (j + 1)] / (0.5 * (dy + dy_n) * V)
				if j < _ny - 1:
					_diag[flat] += coef_n
					_a_N[flat] = coef_n
				else:
					_diag[flat] += coef_n * (1.0 - alpha_top)

				# South y-coupling
				if j > 0:
					var mat_s: int = _medium[i * _ny + (j - 1)]
					var dy_s: float = _edges_y[j] - _edges_y[j - 1]
					var D_s: float = _d_harm(D_ij, _mats.d(mat_s, g))
					var coef_s: float = D_s * sa_y[i * (_ny + 1) + j] / (0.5 * (dy_s + dy) * V)
					_diag[flat] += coef_s
					_a_S[flat] = coef_s
				else:
					var alpha_b: float = NeutronLinalg.robin_ghost_ratio(_bc_y_bottom[g], dy)
					_diag[flat] += D_ij * sa_y[i * (_ny + 1)] / (dy * V) * (1.0 - alpha_b)

				# Removal
				_diag[flat] += _mats.sig_r(mat, g)


## Volume-integrated symmetric operator for the CG path. The right x-face ghost is folded
## into the diagonal (alpha_right), and a_E is dropped on the last column.
func _build_symmetric_coefficients() -> void:
	_aWs.resize(_groups * _cells)
	_aEs.resize(_groups * _cells)
	_aSs.resize(_groups * _cells)
	_aNs.resize(_groups * _cells)
	_diags.resize(_groups * _cells)
	_aWs.fill(0.0)
	_aEs.fill(0.0)
	_aSs.fill(0.0)
	_aNs.fill(0.0)
	_diags.fill(0.0)
	for g: int in range(_groups):
		var alpha_right: float = (-_ghost_lower[g] / _ghost_diag[g]) if absf(_ghost_diag[g]) > 1e-30 else 1.0
		for i: int in range(_nx):
			for j: int in range(_ny):
				var flat: int = g * _cells + i * _ny + j
				var V: float = _vol[i * _ny + j]
				var d: float = _diag[flat]
				if i == _nx - 1:
					d -= _a_E[flat] * alpha_right
				else:
					_aEs[flat] = _a_E[flat] * V
				_aWs[flat] = _a_W[flat] * V
				_aSs[flat] = _a_S[flat] * V
				_aNs[flat] = _a_N[flat] * V
				_diags[flat] = d * V


# ---------------------------------------------------------------------------
# Operators
# ---------------------------------------------------------------------------

## Fission source b = B * phi, cell-sized per group.
func _apply_B(phi: PackedFloat64Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(_groups * _cells)
	out.fill(0.0)
	var fis_mat: bool = _mats.use_fission_matrix()
	for g: int in range(_groups):
		for c: int in range(_cells):
			var mat: int = _medium[c]
			var src: float = 0.0
			for gp: int in range(_groups):
				if fis_mat:
					src += _mats.nu_sigf_mat(mat, g, gp) * phi[gp * _cells + c]
				else:
					src += _mats.chi_g(mat, g) * _mats.nu_sigf(mat, gp) * phi[gp * _cells + c]
			out[g * _cells + c] = src
	return out


## Inner solve dispatch. Sets _last_inner_ok.
func _solve_A(b: PackedFloat64Array, x0: PackedFloat64Array) -> PackedFloat64Array:
	if _use_cg:
		return _solve_A_cg(b, x0)
	return _solve_A_gs(b, x0)


## Line-TDMA block Gauss-Seidel: for each group, sweep columns j, solving each x-line
## (plus the right-BC ghost row) with a Thomas solve.
func _solve_A_gs(b: PackedFloat64Array, x0: PackedFloat64Array) -> PackedFloat64Array:
	var phi: PackedFloat64Array = x0.duplicate()
	var n_x: int = _nx + 1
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
		for g: int in range(_groups):
			for j: int in range(_ny):
				for i: int in range(_nx):
					var flat: int = g * _cells + i * _ny + j
					var mat: int = _medium[i * _ny + j]
					diag_g[i] = _diag[flat]
					lower[i] = -_a_W[flat] if i > 0 else 0.0
					upper_g[i] = -_a_E[flat]
					var r: float = b[flat]
					for gp: int in range(_groups):
						if gp != g:
							r += _mats.sig_s(mat, g, gp) * phi[gp * _cells + i * _ny + j]
					if j > 0:
						r += _a_S[flat] * phi[g * _cells + i * _ny + (j - 1)]
					if j < _ny - 1:
						r += _a_N[flat] * phi[g * _cells + i * _ny + (j + 1)]
					rhs[i] = r
				# Ghost right-BC row.
				lower[_nx] = _ghost_lower[g]
				diag_g[_nx] = _ghost_diag[g]
				upper_g[_nx] = 0.0
				rhs[_nx] = 0.0
				_line.solve(lower, diag_g, upper_g, rhs)
				for i: int in range(_nx):
					phi[g * _cells + i * _ny + j] = _line.x[i]

		var change: float = NeutronLinalg.rel_l2_diff(phi, phi_prev)
		if change < _epsilon * _SWEEP_CHANGE_TOL_SCALE or floor_.reached(change):
			_last_inner_ok = true
			return phi
	return phi


## Block Gauss-Seidel over groups; each within-group SPD system solved with CG.
func _solve_A_cg(b: PackedFloat64Array, x0: PackedFloat64Array) -> PackedFloat64Array:
	var phi: PackedFloat64Array = x0.duplicate()
	var floor_: SweepFloor = SweepFloor.new(1)
	_last_inner_ok = false
	var cg_tol: float = _cg_tolerance(_epsilon)
	var max_cg: int = 2 * _cells + 50

	for _sweep: int in range(_max_inner):
		var phi_prev: PackedFloat64Array = phi.duplicate()
		var cg_all_ok: bool = true
		for g: int in range(_groups):
			var base: int = g * _cells
			var rhs_g: PackedFloat64Array = PackedFloat64Array()
			rhs_g.resize(_cells)
			for i: int in range(_nx):
				for j: int in range(_ny):
					var ij: int = i * _ny + j
					var mat: int = _medium[ij]
					var r: float = b[base + ij]
					for gp: int in range(_groups):
						if gp != g:
							r += _mats.sig_s(mat, g, gp) * phi[gp * _cells + ij]
					rhs_g[ij] = r * _vol[ij]
			var x_g: PackedFloat64Array = PackedFloat64Array()
			x_g.resize(_cells)
			for ij: int in range(_cells):
				x_g[ij] = phi[base + ij]
			var cg_res: Dictionary = _cg_solve(base, rhs_g, x_g, cg_tol, max_cg)
			if not cg_res["converged"]:
				cg_all_ok = false
			x_g = cg_res["x"]
			for ij: int in range(_cells):
				phi[base + ij] = x_g[ij]

		# Single-group problems converge in one sweep (no scatter coupling).
		var change: float = NeutronLinalg.rel_l2_diff(phi, phi_prev)
		if _groups == 1 or change < _epsilon * _SWEEP_CHANGE_TOL_SCALE or floor_.reached(change):
			_last_inner_ok = cg_all_ok
			return phi
	return phi


static func _cg_tolerance(epsilon: float) -> float:
	var t: float = epsilon * 1e-2
	return t if t < 1e-9 else 1e-9


## Matrix-free symmetric mat-vec for one group. Returns out = A_g v.
func _apply_sym(base: int, v: PackedFloat64Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(_cells)
	for i: int in range(_nx):
		for j: int in range(_ny):
			var ij: int = i * _ny + j
			var flat: int = base + ij
			var s: float = _diags[flat] * v[ij]
			if i < _nx - 1:
				s -= _aEs[flat] * v[(i + 1) * _ny + j]
			if i > 0:
				s -= _aWs[flat] * v[(i - 1) * _ny + j]
			if j < _ny - 1:
				s -= _aNs[flat] * v[i * _ny + (j + 1)]
			if j > 0:
				s -= _aSs[flat] * v[i * _ny + (j - 1)]
			out[ij] = s
	return out


## Jacobi-preconditioned CG on the symmetric within-group operator for group base offset.
## Returns {x: PackedFloat64Array, converged: bool, iterations: int}.
func _cg_solve(base: int, rhs: PackedFloat64Array, x0: PackedFloat64Array, tol: float, max_it: int) -> Dictionary:
	var n: int = _cells
	var bnorm: float = NeutronLinalg.norm2(rhs)
	if bnorm == 0.0:
		var zero: PackedFloat64Array = PackedFloat64Array()
		zero.resize(n)
		zero.fill(0.0)
		return {"x": zero, "converged": true, "iterations": 0}

	var x: PackedFloat64Array = x0.duplicate()
	var Ax: PackedFloat64Array = _apply_sym(base, x)
	var r: PackedFloat64Array = PackedFloat64Array()
	r.resize(n)
	for i: int in range(n):
		r[i] = rhs[i] - Ax[i]
	var z: PackedFloat64Array = PackedFloat64Array()
	z.resize(n)
	for i: int in range(n):
		z[i] = r[i] / _diags[base + i]
	var p: PackedFloat64Array = z.duplicate()
	var rz: float = 0.0
	for i: int in range(n):
		rz += r[i] * z[i]
	var converged: bool = NeutronLinalg.norm2(r) / bnorm <= tol
	var it: int = 0
	while it < max_it and not converged:
		var Ap: PackedFloat64Array = _apply_sym(base, p)
		var pAp: float = 0.0
		for i: int in range(n):
			pAp += p[i] * Ap[i]
		if pAp <= 0.0:
			break  # breakdown / loss of positive definiteness
		var alpha: float = rz / pAp
		for i: int in range(n):
			x[i] += alpha * p[i]
			r[i] -= alpha * Ap[i]
		it += 1
		if NeutronLinalg.norm2(r) / bnorm <= tol:
			converged = true
			break
		for i: int in range(n):
			z[i] = r[i] / _diags[base + i]
		var rz_new: float = 0.0
		for i: int in range(n):
			rz_new += r[i] * z[i]
		var beta: float = rz_new / rz
		for i: int in range(n):
			p[i] = z[i] + beta * p[i]
		rz = rz_new
	return {"x": x, "converged": converged, "iterations": it}
