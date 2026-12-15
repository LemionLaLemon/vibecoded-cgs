class_name TimeDependentSolver1D
extends RefCounted
## 1-D multigroup time-dependent diffusion solver with delayed neutrons.
## Theta-weighted time stepping (1 = backward Euler, 0.5 = Crank-Nicolson), implicit fission,
## Gauss-Seidel over groups with Thomas solves, Aitken acceleration, and delayed-neutron
## precursors. GDScript port of ndiffusion TimeDependentSolver (cpp/src/solver_1d.cpp,
## MIT, Ben Whewell).

var valid: bool = false
var error_message: String = ""

var _mats: Materials
var _geom: int
var _medium: PackedInt32Array
var _edges: PackedFloat64Array
var _bc: Array[BoundaryCondition]
var _bc_left: Array[BoundaryCondition]
var _epsilon: float
var _max_inner: int
var _verbose: bool
var _kin: KineticsData
var _theta: float
var _cells: int
var _groups: int
var _N: int

var _lower_base: PackedFloat64Array
var _diag_base: PackedFloat64Array
var _upper_base: PackedFloat64Array
var _prompt_mats: Materials
var _chi_eff_mats: Materials
var _chi_eff_dt: float = -1.0
var _chi_eff_theta: float = -1.0

var _phi: PackedFloat64Array
var _precursors: PackedFloat64Array
var _source: PackedFloat64Array
var _time: float = 0.0
var _steps: int = 0
var _all_converged: bool = true
var _tri: TridiagonalSolver


func _init(mats: Materials, medium_map: PackedInt32Array, edges_x: PackedFloat64Array,
		geom: int, bc: Array[BoundaryCondition], initial_flux: PackedFloat64Array = PackedFloat64Array(),
		epsilon: float = 1e-8, max_inner: int = 500, verbose: bool = false,
		kin: KineticsData = null, initial_precursors: PackedFloat64Array = PackedFloat64Array(),
		theta: float = 1.0, bc_left: Array[BoundaryCondition] = [],
		source: PackedFloat64Array = PackedFloat64Array()) -> void:
	_mats = mats
	_geom = geom
	_medium = medium_map
	_edges = edges_x
	_bc = bc
	_bc_left = bc_left
	_epsilon = epsilon
	_max_inner = max_inner
	_verbose = verbose
	_kin = kin if kin != null else KineticsData.new()
	_theta = theta
	_cells = medium_map.size()
	_groups = mats.n_groups
	_N = _cells + 1

	if bc.size() != _groups:
		error_message = "bc must have one entry per energy group"
	elif mats.velocity.size() != _groups:
		error_message = "Materials.velocity must have one entry per energy group"
	elif _cells < 1 or edges_x.size() != _cells + 1:
		error_message = "edges_x must have cells + 1 entries"
	elif mats.validation_error() != "":
		error_message = mats.validation_error()
	elif _kin.validation_error(mats) != "":
		error_message = _kin.validation_error(mats)
	elif not NeutronLinalg.validate_increasing(edges_x):
		error_message = "edges_x must be strictly increasing"
	elif not (theta >= 0.5 and theta <= 1.0):
		error_message = "theta must be in [0.5, 1]"
	elif not source.is_empty() and source.size() != _cells * _groups:
		error_message = "source must have n_cells * n_groups elements"
	if error_message != "":
		push_error("TimeDependentSolver1D: " + error_message)
		return

	var on_axis: bool = geom != Discretization1D.Geometry.SLAB and edges_x[0] <= 0.0
	var left: Array[BoundaryCondition] = NeutronLinalg.low_edge_bc(_bc_left, _groups, on_axis)
	if left.is_empty():
		error_message = "bc_left must be empty (reflective) or one entry per group"
		push_error("TimeDependentSolver1D: " + error_message)
		return
	_bc_left = left
	_source = source

	var geo: Dictionary = Discretization1D.geometry(geom, edges_x)
	var b: Dictionary = Discretization1D.bands(mats, medium_map, edges_x, geo["sa"], geo["vol"], bc, _bc_left)
	_lower_base = b["lower"]
	_diag_base = b["diag"]
	_upper_base = b["upper"]
	_prompt_mats = DelayedNeutronKinetics.build_chi_effective(mats, _kin, 0.0)

	_phi = PackedFloat64Array()
	_phi.resize(_groups * _N)
	_phi.fill(0.0)
	if not initial_flux.is_empty():
		if initial_flux.size() != _cells * _groups:
			error_message = "initial_flux must have cells * n_groups elements"
			push_error("TimeDependentSolver1D: " + error_message)
			return
		for g: int in range(_groups):
			for c: int in range(_cells):
				_phi[g * _N + c] = initial_flux[c * _groups + g]
		# Make the ghost node consistent with the Robin BC at t = 0.
		for g: int in range(_groups):
			var idx_bc: int = g * _N + _cells
			var d: float = _diag_base[idx_bc]
			_phi[idx_bc] = (-_lower_base[idx_bc] * _phi[idx_bc - 1] / d) if absf(d) > 1e-30 else _phi[idx_bc - 1]

	if _kin.empty():
		_precursors = PackedFloat64Array()
	elif not initial_precursors.is_empty():
		if initial_precursors.size() != _cells * _kin.n_precursor:
			error_message = "initial_precursors must have cells * n_precursor elements"
			push_error("TimeDependentSolver1D: " + error_message)
			return
		_precursors = initial_precursors
	else:
		var production: PackedFloat64Array = DelayedNeutronKinetics.accumulate_production(
			_mats, _medium, _groups, _cells, _N, _phi)
		_precursors = DelayedNeutronKinetics.equilibrium_precursors(_kin, _medium, _cells, production)

	_tri = TridiagonalSolver.new(_N)
	valid = true


func n_cells() -> int:
	return _cells


func n_groups() -> int:
	return _groups


func time() -> float:
	return _time


func steps() -> int:
	return _steps


func precursors() -> PackedFloat64Array:
	return _precursors


func set_source(source: PackedFloat64Array) -> void:
	_source = source


func set_theta(theta: float) -> void:
	if not (theta >= 0.5 and theta <= 1.0):
		push_error("TimeDependentSolver1D: theta must be in [0.5, 1]")
		return
	_theta = theta


## Replaces cross sections (same n_mat and n_groups). Rebuilds bands and prompt data.
func update_materials(mats: Materials) -> void:
	if mats.n_mat != _mats.n_mat or mats.n_groups != _mats.n_groups:
		push_error("update_materials must not change n_mat or n_groups")
		return
	if mats.velocity.size() != _groups:
		push_error("Materials.velocity must have one entry per energy group")
		return
	if mats.validation_error() != "" or _kin.validation_error(mats) != "":
		push_error("update_materials: invalid materials")
		return
	_mats = mats
	var geo: Dictionary = Discretization1D.geometry(_geom, _edges)
	var b: Dictionary = Discretization1D.bands(_mats, _medium, _edges, geo["sa"], geo["vol"], _bc, _bc_left)
	_lower_base = b["lower"]
	_diag_base = b["diag"]
	_upper_base = b["upper"]
	_prompt_mats = DelayedNeutronKinetics.build_chi_effective(_mats, _kin, 0.0)
	_chi_eff_dt = -1.0


## Advance one step of length dt with the source given at construction (or set_source).
func step(dt: float) -> void:
	_advance(dt, PackedFloat64Array(), false)


## Advance one step with a new end-of-step source (public [cell * G + g]).
func step_with_source(dt: float, source_end: PackedFloat64Array) -> void:
	_advance(dt, source_end, true)


func run(dt: float, n_steps: int) -> TimeDependentResult:
	for _n: int in range(n_steps):
		step(dt)
	return result()


func result() -> TimeDependentResult:
	var r: TimeDependentResult = TimeDependentResult.new()
	r.flux.resize(_cells * _groups)
	for g: int in range(_groups):
		for c: int in range(_cells):
			r.flux[c * _groups + g] = _phi[g * _N + c]
	r.time = _time
	r.steps = _steps
	r.precursors = _precursors
	r.n_groups = _groups
	r.n_precursor = _kin.n_precursor
	r.converged = _all_converged
	return r


func _refresh_chi_effective(dt: float) -> void:
	if dt == _chi_eff_dt and _theta == _chi_eff_theta:
		return
	_chi_eff_mats = DelayedNeutronKinetics.build_chi_effective(_mats, _kin, _theta * dt)
	_chi_eff_dt = dt
	_chi_eff_theta = _theta


## Explicit residual for the theta method at the old time level (interior rows only).
func _explicit_residual(phi_old: PackedFloat64Array) -> PackedFloat64Array:
	var fis_prompt: PackedFloat64Array = NeutronLinalg.accumulate_fission(
		_prompt_mats, _medium, _groups, _cells, _N, phi_old)
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(_groups * _N)
	out.fill(0.0)
	for g: int in range(_groups):
		for i: int in range(_cells):
			var idx: int = g * _N + i
			var mat: int = _medium[i]
			var e: float = -(_diag_base[idx] * phi_old[idx] + _upper_base[idx] * phi_old[idx + 1])
			if i > 0:
				e -= _lower_base[idx] * phi_old[idx - 1]
			e += fis_prompt[idx]
			for gp: int in range(_groups):
				if gp != g:
					e += _mats.sig_s(mat, g, gp) * phi_old[gp * _N + i]
			out[idx] = e
	return out


func _advance(dt: float, source_end: PackedFloat64Array, has_end: bool) -> void:
	if not valid:
		return
	if not (dt > 0.0 and is_finite(dt)):
		push_error("dt must be a positive, finite time step")
		return
	var phi_old: PackedFloat64Array = _phi.duplicate()
	_refresh_chi_effective(dt)

	var production_old: PackedFloat64Array = PackedFloat64Array()
	if _theta < 1.0 and not _kin.empty():
		production_old = DelayedNeutronKinetics.accumulate_production(
			_mats, _medium, _groups, _cells, _N, phi_old)

	var qd: PackedFloat64Array = DelayedNeutronKinetics.accumulate_delayed_source(
		_kin, _medium, _groups, _cells, _N, dt, _theta, _precursors, production_old)
	var q_new: PackedFloat64Array = source_end if has_end else _source
	qd = DelayedNeutronKinetics.add_step_source(q_new, _source, _groups, _cells, _N, _theta, qd)

	var expl: PackedFloat64Array = PackedFloat64Array()
	var ex_weight: float = (1.0 - _theta) / _theta
	if _theta < 1.0:
		expl = _explicit_residual(phi_old)

	var lower_g: PackedFloat64Array = PackedFloat64Array()
	var diag_g: PackedFloat64Array = PackedFloat64Array()
	var upper_g: PackedFloat64Array = PackedFloat64Array()
	var rhs: PackedFloat64Array = PackedFloat64Array()
	lower_g.resize(_N)
	diag_g.resize(_N)
	upper_g.resize(_N)
	rhs.resize(_N)

	var residual: float = 0.0
	var converged: bool = false
	var accel: FissionAccelerator = FissionAccelerator.new(true)

	for _inner: int in range(_max_inner):
		var phi_iter: PackedFloat64Array = _phi.duplicate()
		var fis: PackedFloat64Array = NeutronLinalg.accumulate_fission(
			_chi_eff_mats, _medium, _groups, _cells, _N, _phi)
		for g: int in range(_groups):
			var inv_v_dt: float = 1.0 / (_mats.v(g) * _theta * dt)
			for i: int in range(_cells):
				var mat: int = _medium[i]
				var r: float = inv_v_dt * phi_old[g * _N + i] + fis[g * _N + i] + qd[g * _N + i]
				if _theta < 1.0:
					r += ex_weight * expl[g * _N + i]
				for gp: int in range(_groups):
					if gp != g:
						r += _mats.sig_s(mat, g, gp) * _phi[gp * _N + i]
				rhs[i] = r
			rhs[_cells] = 0.0
			var base: int = g * _N
			for i: int in range(_N):
				lower_g[i] = _lower_base[base + i]
				diag_g[i] = _diag_base[base + i]
				upper_g[i] = _upper_base[base + i]
			for i: int in range(_cells):
				diag_g[i] += inv_v_dt
			_tri.solve(lower_g, diag_g, upper_g, rhs)
			for i: int in range(_N):
				_phi[base + i] = _tri.x[i]

		residual = NeutronLinalg.rel_l2_diff(_phi, phi_iter)
		if residual < _epsilon:
			converged = true
			break
		_phi = accel.accelerate(_phi, phi_iter)

	if not _kin.empty():
		var production: PackedFloat64Array = DelayedNeutronKinetics.accumulate_production(
			_mats, _medium, _groups, _cells, _N, _phi)
		_precursors = DelayedNeutronKinetics.update_precursors(
			_kin, _medium, _cells, dt, _theta, production, production_old, _precursors)

	if has_end:
		_source = source_end
	_time += dt
	_steps += 1
	if not converged and _all_converged:
		_all_converged = false
		push_warning("TimeDependentSolver1D: step %d not converged (residual %s)" % [_steps, residual])
	if _verbose:
		print("t = %.6e s  step %d" % [_time, _steps])
