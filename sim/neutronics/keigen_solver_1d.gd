class_name KEigenSolver1D
extends RefCounted
## 1-D multigroup finite-volume k-eigenvalue solver.
##
## GDScript port of ndiffusion `KEigenSolver` (cpp/src/solver_1d.cpp, MIT,
## Copyright (c) 2026 Ben Whewell). Solves A phi = (1/k) B phi by power iteration.
## Each outer step: fission source B*phi, then an inner Gauss-Seidel sweep over
## energy groups, each group solved exactly by a Thomas (TDMA) tridiagonal solve.
##
## Geometries: SLAB (x), CYLINDER (r), SPHERE (r). A cylinder or sphere starting at
## r = 0 must use the default reflective left BC.

enum Geometry { SLAB, CYLINDER, SPHERE }

const _SWEEP_CHANGE_TOL_SCALE: float = 1e-3

var _mats: Materials
var _medium: PackedInt32Array
var _edges: PackedFloat64Array
var _geom: int
var _bc: Array[BoundaryCondition]
var _bc_left: Array[BoundaryCondition]
var _epsilon: float
var _max_outer: int
var _max_inner: int
var _verbose: bool

var _cells: int = 0
var _groups: int = 0
var _N: int = 0          # cells + 1 (ghost BC row per group)

var _sa: PackedFloat64Array = PackedFloat64Array()   # surface areas [cells+1]
var _vol: PackedFloat64Array = PackedFloat64Array()  # cell volumes [cells]
var _lower: PackedFloat64Array = PackedFloat64Array()  # [groups * N]
var _diag: PackedFloat64Array = PackedFloat64Array()
var _upper: PackedFloat64Array = PackedFloat64Array()

# Scratch buffers reused across calls (no per-iteration allocation).
var _lower_g: PackedFloat64Array = PackedFloat64Array()
var _diag_g: PackedFloat64Array = PackedFloat64Array()
var _upper_g: PackedFloat64Array = PackedFloat64Array()
var _rhs: PackedFloat64Array = PackedFloat64Array()
var _phi_g: PackedFloat64Array = PackedFloat64Array()
var _tc: PackedFloat64Array = PackedFloat64Array()
var _td: PackedFloat64Array = PackedFloat64Array()

var valid: bool = false
var error_message: String = ""
var _last_inner_ok: bool = false


func _init(
		mats: Materials,
		medium_map: PackedInt32Array,
		edges_x: PackedFloat64Array,
		geom: int,
		bc: Array[BoundaryCondition],
		epsilon: float = 1e-8,
		max_outer: int = 200,
		max_inner: int = 1000,
		verbose: bool = false,
		bc_left: Array[BoundaryCondition] = []) -> void:
	_mats = mats
	_medium = medium_map
	_edges = edges_x
	_geom = geom
	_bc = bc
	_bc_left = bc_left
	_epsilon = epsilon
	_max_outer = max_outer
	_max_inner = max_inner
	_verbose = verbose
	_cells = medium_map.size()
	_groups = mats.n_groups
	_N = _cells + 1

	error_message = _validate()
	if error_message != "":
		push_error("KEigenSolver1D: " + error_message)
		return

	_bc_left = _resolve_left_bc(_bc_left)
	_compute_geometry()
	_build_tridiagonals()
	_lower_g.resize(_N)
	_diag_g.resize(_N)
	_upper_g.resize(_N)
	_rhs.resize(_N)
	_phi_g.resize(_N)
	_tc.resize(_N)
	_td.resize(_N)
	valid = true


func n_cells() -> int:
	return _cells


func n_groups() -> int:
	return _groups


## Run power iteration and return the converged solution.
func solve() -> SolverResult:
	var result: SolverResult = SolverResult.new()
	result.n_groups = _groups
	if not valid:
		return result

	var total: int = _groups * _N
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
		keff = _norm2(phi)
		for i: int in range(total):
			phi[i] /= keff
		change = _l2_diff(phi, phi_old)
		dk = absf(keff - keff_old)
		if _verbose:
			print("Iter: %3d  keff: %.8f  change: %.2e  dk: %.2e" % [iter + 1, keff, change, dk])
		iter += 1

	var converged: bool = change <= _epsilon and dk <= _epsilon
	if not inner_ok:
		push_warning("KEigenSolver1D: inner Gauss-Seidel did not converge within %d sweeps" % _max_inner)
	if not converged:
		push_warning("KEigenSolver1D: outer power iteration not converged after %d iterations (change %.2e)" % [_max_outer, change])

	# Pack internal [g*N + cell] into public [cell*G + g], dropping the ghost row.
	result.flux.resize(_cells * _groups)
	for g: int in range(_groups):
		for c: int in range(_cells):
			result.flux[c * _groups + g] = phi[g * _N + c]
	result.keff = keff
	result.iterations = iter
	result.residual = change
	result.converged = converged and inner_ok
	return result


# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

func _validate() -> String:
	if _bc.size() != _groups:
		return "bc must have one entry per energy group"
	if _cells < 1:
		return "medium_map must have at least one cell"
	if _edges.size() != _cells + 1:
		return "edges_x must have cells + 1 entries"
	var mat_err: String = _mats.validation_error()
	if mat_err != "":
		return mat_err
	for i: int in range(1, _edges.size()):
		if _edges[i] <= _edges[i - 1]:
			return "edges_x must be strictly increasing"
	for m: int in _medium:
		if m < 0 or m >= _mats.n_mat:
			return "medium_map contains a material index out of range"
	return ""


## Empty bc_left means reflective. Otherwise one entry per group. On the r = 0 axis of
## a cylinder/sphere the face area is zero, so only reflective (A = 0) is allowed.
func _resolve_left_bc(bc_left: Array[BoundaryCondition]) -> Array[BoundaryCondition]:
	var out: Array[BoundaryCondition] = []
	if bc_left.is_empty():
		for g: int in range(_groups):
			out.append(BoundaryCondition.new(0.0, 1.0))
		return out
	out = bc_left
	var on_axis: bool = _geom != Geometry.SLAB and _edges[0] <= 0.0
	if on_axis:
		for b: BoundaryCondition in out:
			if b.A != 0.0:
				push_error("KEigenSolver1D: left BC must be reflective (A = 0) on the r = 0 axis")
	return out


func _compute_geometry() -> void:
	_sa.resize(_cells + 1)
	_vol.resize(_cells)
	if _geom == Geometry.SLAB:
		_sa.fill(1.0)
		for i: int in range(_cells):
			_vol[i] = _edges[i + 1] - _edges[i]
	elif _geom == Geometry.CYLINDER:
		for i: int in range(_cells + 1):
			_sa[i] = 2.0 * PI * _edges[i]
		for i: int in range(_cells):
			_vol[i] = PI * (_edges[i + 1] * _edges[i + 1] - _edges[i] * _edges[i])
	else:
		for i: int in range(_cells + 1):
			_sa[i] = 4.0 * PI * _edges[i] * _edges[i]
		for i: int in range(_cells):
			_vol[i] = (4.0 / 3.0) * PI * (pow(_edges[i + 1], 3.0) - pow(_edges[i], 3.0))


## Per-group tridiagonal bands. Matches ndiffusion build_tridiagonals:
##   interface D is the harmonic mean; distance is the centre-to-centre spacing.
func _build_tridiagonals() -> void:
	_lower.resize(_groups * _N)
	_diag.resize(_groups * _N)
	_upper.resize(_groups * _N)
	_lower.fill(0.0)
	_diag.fill(0.0)
	_upper.fill(0.0)

	for g: int in range(_groups):
		for i: int in range(_cells):
			var idx: int = g * _N + i
			var dx: float = _edges[i + 1] - _edges[i]
			var mat: int = _medium[i]

			# Right interface
			var mat_r: int = _medium[i + 1] if i < _cells - 1 else mat
			var dx_r: float = (_edges[i + 2] - _edges[i + 1]) if i < _cells - 1 else dx
			var D_i: float = _mats.d(mat, g)
			var D_r: float = _mats.d(mat_r, g)
			var D_right: float = 2.0 * D_i * D_r / (D_i + D_r)
			var coef_r: float = D_right * _sa[i + 1] / (0.5 * (dx + dx_r) * _vol[i])

			_diag[idx] = coef_r + _mats.sig_r(mat, g)
			_upper[idx] = -coef_r

			# Left interface
			if i > 0:
				var mat_l: int = _medium[i - 1]
				var dx_l: float = _edges[i] - _edges[i - 1]
				var D_l: float = _mats.d(mat_l, g)
				var D_left: float = 2.0 * D_i * D_l / (D_i + D_l)
				var coef_l: float = D_left * _sa[i] / (0.5 * (dx_l + dx) * _vol[i])
				_diag[idx] += coef_l
				_lower[idx] = -coef_l
			else:
				var alpha: float = _robin_ghost_ratio(_bc_left[g], dx)
				_diag[idx] += D_i * _sa[0] / (dx * _vol[0]) * (1.0 - alpha)

		# Outer Robin BC ghost row
		var idx_bc: int = g * _N + _cells
		var dx_last: float = _edges[_cells] - _edges[_cells - 1]
		_diag[idx_bc] = 0.5 * _bc[g].A + _bc[g].B / dx_last
		_lower[idx_bc] = 0.5 * _bc[g].A - _bc[g].B / dx_last
		_upper[idx_bc] = 0.0


static func _robin_ghost_ratio(bc: BoundaryCondition, h: float) -> float:
	var num: float = 0.5 * bc.A - bc.B / h
	var denom: float = 0.5 * bc.A + bc.B / h
	return (-num / denom) if absf(denom) > 1e-30 else 1.0


# ---------------------------------------------------------------------------
# Operators
# ---------------------------------------------------------------------------

## Fission source b = B * phi. The ghost BC row stays zero.
func _apply_B(phi: PackedFloat64Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(_groups * _N)
	out.fill(0.0)
	var fis_mat: bool = _mats.use_fission_matrix()
	for g: int in range(_groups):
		for c: int in range(_cells):
			var mat: int = _medium[c]
			var src: float = 0.0
			for gp: int in range(_groups):
				if fis_mat:
					src += _mats.nu_sigf_mat(mat, g, gp) * phi[gp * _N + c]
				else:
					src += _mats.chi_g(mat, g) * _mats.nu_sigf(mat, gp) * phi[gp * _N + c]
			out[g * _N + c] = src
	return out


## Inner solve A x = b by Gauss-Seidel over groups with a Thomas solve per group.
## Warm-started from x0. Returns the updated flux; _last_inner_ok reports whether the
## sweep change met tolerance (or the round-off floor was reached).
func _solve_A(b: PackedFloat64Array, x0: PackedFloat64Array) -> PackedFloat64Array:
	var phi: PackedFloat64Array = x0.duplicate()
	var floor_best: float = INF
	var floor_stalled: int = 0
	_last_inner_ok = false
	for _inner: int in range(_max_inner):
		var phi_prev: PackedFloat64Array = phi.duplicate()

		for g: int in range(_groups):
			for i: int in range(_cells):
				var mat: int = _medium[i]
				var r: float = b[g * _N + i]
				for gp: int in range(_groups):
					if gp != g:
						r += _mats.sig_s(mat, g, gp) * phi[gp * _N + i]
				_rhs[i] = r
			_rhs[_cells] = 0.0

			var base: int = g * _N
			for i: int in range(_N):
				_lower_g[i] = _lower[base + i]
				_diag_g[i] = _diag[base + i]
				_upper_g[i] = _upper[base + i]

			_thomas()

			for i: int in range(_N):
				phi[base + i] = _phi_g[i]

		var change: float = _rel_l2_diff(phi, phi_prev)
		if change < _epsilon * _SWEEP_CHANGE_TOL_SCALE:
			_last_inner_ok = true
			return phi
		# Sweep floor (ndiffusion SweepFloor, patience 1): stop once round-off stalls.
		if change < floor_best:
			floor_best = change
			floor_stalled = 0
		elif change < 1e-6:
			floor_stalled += 1
		if floor_stalled >= 1:
			_last_inner_ok = true
			return phi
	return phi


## Thomas tridiagonal solve of (_lower_g, _diag_g, _upper_g) x = _rhs into _phi_g.
func _thomas() -> void:
	var n: int = _N
	_tc[0] = _upper_g[0] / _diag_g[0]
	_td[0] = _rhs[0] / _diag_g[0]
	for i: int in range(1, n):
		var denom: float = _diag_g[i] - _lower_g[i] * _tc[i - 1]
		_tc[i] = _upper_g[i] / denom
		_td[i] = (_rhs[i] - _lower_g[i] * _td[i - 1]) / denom
	_phi_g[n - 1] = _td[n - 1]
	for i: int in range(n - 2, -1, -1):
		_phi_g[i] = _td[i] - _tc[i] * _phi_g[i + 1]


# ---------------------------------------------------------------------------
# Norms
# ---------------------------------------------------------------------------

static func _norm2(v: PackedFloat64Array) -> float:
	var s: float = 0.0
	for x: float in v:
		s += x * x
	return sqrt(s)


static func _l2_diff(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var s: float = 0.0
	for i: int in range(a.size()):
		var d: float = a[i] - b[i]
		s += d * d
	return sqrt(s)


## Relative change ||a-b|| / ||a||; NaN if the iterate overflowed (never reads as converged).
static func _rel_l2_diff(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var na: float = _norm2(a)
	if not is_finite(na):
		return NAN
	return _l2_diff(a, b) / (na if na > 0.0 else 1.0)
