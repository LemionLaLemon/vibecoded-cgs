class_name TimeDependentSolver2D
extends RefCounted
## 2-D structured time-dependent solver (XY or RZ) with delayed neutrons.
## Theta-weighted stepping, implicit fission, block Gauss-Seidel over groups with CG (default)
## or line-TDMA inner sweeps, Aitken acceleration. GDScript port of ndiffusion
## TimeDependentSolver2D (cpp/src/solver_2d_structured.cpp, MIT, Ben Whewell).
## Flux and source are public [cell * G + g]; precursors are [cell * I + i].

var valid: bool = false
var error_message: String = ""

var _op: Structured2DOperator
var _mats: Materials
var _medium: PackedInt32Array
var _epsilon: float
var _max_inner: int
var _verbose: bool
var _use_cg: bool
var _kin: KineticsData
var _theta: float
var _time: float = 0.0
var _steps: int = 0
var _all_converged: bool = true

var _prompt_mats: Materials
var _chi_eff_mats: Materials
var _chi_eff_dt: float = -1.0
var _chi_eff_theta: float = -1.0

var _phi: PackedFloat64Array
var _precursors: PackedFloat64Array
var _source: PackedFloat64Array
var _line: TridiagonalSolver

# Constructor inputs kept so update_materials can rebuild the operator.
var _edges_x_store: PackedFloat64Array
var _edges_y_store: PackedFloat64Array
var _geom_store: int = 0
var _bc_x_store: Array[BoundaryCondition]
var _bc_y_store: Array[BoundaryCondition]
var _bc_xl_store: Array[BoundaryCondition]
var _bc_yb_store: Array[BoundaryCondition]



func _init(mats: Materials, medium_map: PackedInt32Array, edges_x: PackedFloat64Array,
		edges_y: PackedFloat64Array, geom: int, bc_x: Array[BoundaryCondition],
		bc_y: Array[BoundaryCondition], initial_flux: PackedFloat64Array = PackedFloat64Array(),
		epsilon: float = 1e-8, max_inner: int = 500, verbose: bool = false,
		kin: KineticsData = null, initial_precursors: PackedFloat64Array = PackedFloat64Array(),
		theta: float = 1.0, bc_x_left: Array[BoundaryCondition] = [],
		bc_y_bottom: Array[BoundaryCondition] = [], source: PackedFloat64Array = PackedFloat64Array(),
		use_cg: bool = true) -> void:
	_mats = mats
	_medium = medium_map
	_epsilon = epsilon
	_max_inner = max_inner
	_verbose = verbose
	_use_cg = use_cg
	_kin = kin if kin != null else KineticsData.new()
	_theta = theta
	_source = source
	_edges_x_store = edges_x
	_edges_y_store = edges_y
	_geom_store = geom
	_bc_x_store = bc_x
	_bc_y_store = bc_y
	_bc_xl_store = bc_x_left
	_bc_yb_store = bc_y_bottom
	_op = Structured2DOperator.new(mats, medium_map, edges_x, edges_y, geom,
		bc_x, bc_y, bc_x_left, bc_y_bottom)
	var cells: int = _op.cells
	var G: int = _op.groups
	if _op.error_message != "":
		error_message = _op.error_message
	elif mats.velocity.size() != G:
		error_message = "Materials.velocity must have one entry per energy group"
	elif _kin.validation_error(mats) != "":
		error_message = _kin.validation_error(mats)
	elif not (theta >= 0.5 and theta <= 1.0):
		error_message = "theta must be in [0.5, 1]"
	elif not source.is_empty() and source.size() != cells * G:
		error_message = "source must have nx*ny * n_groups elements"
	elif not initial_flux.is_empty() and initial_flux.size() != cells * G:
		error_message = "initial_flux must have nx*ny * n_groups elements"
	if error_message != "":
		push_error("TimeDependentSolver2D: " + error_message)
		return

	_prompt_mats = DelayedNeutronKinetics.build_chi_effective(mats, _kin, 0.0)
	_phi = PackedFloat64Array()
	_phi.resize(G * cells)
	_phi.fill(0.0)
	for g: int in range(G):
		for c: int in range(cells):
			_phi[g * cells + c] = initial_flux[c * G + g] if not initial_flux.is_empty() else 0.0

	if _kin.empty():
		_precursors = PackedFloat64Array()
	elif not initial_precursors.is_empty():
		if initial_precursors.size() != cells * _kin.n_precursor:
			error_message = "initial_precursors must have nx*ny * n_precursor elements"
			push_error("TimeDependentSolver2D: " + error_message)
			return
		_precursors = initial_precursors
	else:
		var production: PackedFloat64Array = DelayedNeutronKinetics.accumulate_production(
			mats, medium_map, G, cells, cells, _phi)
		_precursors = DelayedNeutronKinetics.equilibrium_precursors(_kin, medium_map, cells, production)
	_line = TridiagonalSolver.new(_op.nx + 1)
	valid = true


func n_cells() -> int:
	return _op.cells


func n_groups() -> int:
	return _op.groups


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
		push_error("TimeDependentSolver2D: theta must be in [0.5, 1]")
		return
	_theta = theta


## Replaces cross sections (same n_mat and n_groups). Rebuilds the operator.
func update_materials(mats: Materials) -> void:
	if not valid:
		return
	if mats.n_mat != _mats.n_mat or mats.n_groups != _mats.n_groups:
		push_error("update_materials must not change n_mat or n_groups")
		return
	if mats.velocity.size() != _op.groups or mats.validation_error() != "" or _kin.validation_error(mats) != "":
		push_error("update_materials: invalid materials")
		return
	_mats = mats
	_op = Structured2DOperator.new(mats, _medium, _ex(), _ey(), _geom(), _bcx(), _bcy(), _bcxl(), _bcyb())
	_prompt_mats = DelayedNeutronKinetics.build_chi_effective(_mats, _kin, 0.0)
	_chi_eff_dt = -1.0


func step(dt: float) -> void:
	_advance(dt, PackedFloat64Array(), false)


func step_with_source(dt: float, source_end: PackedFloat64Array) -> void:
	_advance(dt, source_end, true)


func run(dt: float, n_steps: int) -> TimeDependentResult:
	for _n: int in range(n_steps):
		step(dt)
	return result()


func result() -> TimeDependentResult:
	var r: TimeDependentResult = TimeDependentResult.new()
	var cells: int = _op.cells
	var G: int = _op.groups
	r.flux.resize(cells * G)
	for g: int in range(G):
		for c: int in range(cells):
			r.flux[c * G + g] = _phi[g * cells + c]
	r.time = _time
	r.steps = _steps
	r.precursors = _precursors
	r.n_groups = G
	r.n_precursor = _kin.n_precursor
	r.converged = _all_converged
	return r


func _ex() -> PackedFloat64Array:
	return _edges_x_store


func _ey() -> PackedFloat64Array:
	return _edges_y_store


func _geom() -> int:
	return _geom_store


func _bcx() -> Array[BoundaryCondition]:
	return _bc_x_store


func _bcy() -> Array[BoundaryCondition]:
	return _bc_y_store


func _bcxl() -> Array[BoundaryCondition]:
	return _bc_xl_store


func _bcyb() -> Array[BoundaryCondition]:
	return _bc_yb_store


func _refresh_chi_effective(dt: float) -> void:
	if dt == _chi_eff_dt and _theta == _chi_eff_theta:
		return
	_chi_eff_mats = DelayedNeutronKinetics.build_chi_effective(_mats, _kin, _theta * dt)
	_chi_eff_dt = dt
	_chi_eff_theta = _theta


## Explicit residual for the theta method (interior rows), per ndiffusion explicit_residual.
func _explicit_residual(phi_old: PackedFloat64Array) -> PackedFloat64Array:
	var nx: int = _op.nx
	var ny: int = _op.ny
	var cells: int = _op.cells
	var G: int = _op.groups
	var fis_prompt: PackedFloat64Array = NeutronLinalg.accumulate_fission(_prompt_mats, _medium, G, cells, cells, phi_old)
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(G * cells)
	out.fill(0.0)
	for g: int in range(G):
		var denom_r: float = _op.ghost_diag[g]
		var alpha_right: float = (-_op.ghost_lower[g] / denom_r) if absf(denom_r) > 1e-30 else 1.0
		for i: int in range(nx):
			for j: int in range(ny):
				var flat: int = g * cells + i * ny + j
				var mat: int = _medium[i * ny + j]
				var e: float = -_op.diag[flat] * phi_old[flat]
				if i > 0:
					e += _op.a_W[flat] * phi_old[g * cells + (i - 1) * ny + j]
				e += _op.a_E[flat] * ((phi_old[g * cells + (i + 1) * ny + j]) if i < nx - 1 else alpha_right * phi_old[flat])
				if j > 0:
					e += _op.a_S[flat] * phi_old[g * cells + i * ny + (j - 1)]
				if j < ny - 1:
					e += _op.a_N[flat] * phi_old[g * cells + i * ny + (j + 1)]
				e += fis_prompt[flat]
				for gp: int in range(G):
					if gp != g:
						e += _mats.sig_s(mat, g, gp) * phi_old[gp * cells + i * ny + j]
				out[flat] = e
	return out


## One theta-weighted sweep loop for the step. Returns true when converged.
func _solve_step(phi_old: PackedFloat64Array, qd: PackedFloat64Array, expl: PackedFloat64Array,
		dt: float) -> Dictionary:
	var nx: int = _op.nx
	var ny: int = _op.ny
	var cells: int = _op.cells
	var G: int = _op.groups
	var ex_weight: float = (1.0 - _theta) / _theta
	var cg_tol: float = Structured2DOperator.cg_tolerance(_epsilon)
	var max_cg: int = 2 * cells + 50
	var inv_v: PackedFloat64Array = PackedFloat64Array()
	inv_v.resize(G)
	for g: int in range(G):
		inv_v[g] = 1.0 / (_mats.v(g) * _theta * dt)

	# Per-group diagonal with the time-absorption term (CG path, volume-integrated).
	var diag_t: PackedFloat64Array = PackedFloat64Array()
	diag_t.resize(G * cells)
	for g: int in range(G):
		for ij: int in range(cells):
			diag_t[g * cells + ij] = _op.diags[g * cells + ij] + inv_v[g] * _op.vol[ij]

	var residual: float = 0.0
	var converged: bool = false
	var accel: FissionAccelerator = FissionAccelerator.new(true)
	var phi: PackedFloat64Array = _phi

	for _inner: int in range(_max_inner):
		var phi_iter: PackedFloat64Array = phi.duplicate()
		var cg_ok: bool = true
		var fis: PackedFloat64Array = NeutronLinalg.accumulate_fission(_chi_eff_mats, _medium, G, cells, cells, phi)
		for g: int in range(G):
			var base: int = g * cells
			if _use_cg:
				var rhs_g: PackedFloat64Array = PackedFloat64Array()
				rhs_g.resize(cells)
				for ij: int in range(cells):
					var mat: int = _medium[ij]
					var r: float = inv_v[g] * phi_old[base + ij] + fis[base + ij] + qd[base + ij]
					if _theta < 1.0:
						r += ex_weight * expl[base + ij]
					for gp: int in range(G):
						if gp != g:
							r += _mats.sig_s(mat, g, gp) * phi[gp * cells + ij]
					rhs_g[ij] = r * _op.vol[ij]
				var x0_g: PackedFloat64Array = phi.slice(base, base + cells)
				var slice: PackedFloat64Array = diag_t.slice(base, base + cells)
				var res: Dictionary = _op.cg_solve(base, rhs_g, x0_g, slice, cg_tol, max_cg)
				if not res["converged"]:
					cg_ok = false
				var x_g: PackedFloat64Array = res["x"]
				for ij: int in range(cells):
					phi[base + ij] = x_g[ij]
				continue

			var lower: PackedFloat64Array = PackedFloat64Array()
			var diag_g: PackedFloat64Array = PackedFloat64Array()
			var upper_g: PackedFloat64Array = PackedFloat64Array()
			var rhs: PackedFloat64Array = PackedFloat64Array()
			lower.resize(nx + 1)
			diag_g.resize(nx + 1)
			upper_g.resize(nx + 1)
			rhs.resize(nx + 1)
			for j: int in range(ny):
				for i: int in range(nx):
					var flat: int = g * cells + i * ny + j
					var mat: int = _medium[i * ny + j]
					diag_g[i] = _op.diag[flat] + inv_v[g]
					lower[i] = -_op.a_W[flat] if i > 0 else 0.0
					upper_g[i] = -_op.a_E[flat]
					var r: float = inv_v[g] * phi_old[flat] + fis[flat] + qd[flat]
					if _theta < 1.0:
						r += ex_weight * expl[flat]
					for gp: int in range(G):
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

		residual = NeutronLinalg.rel_l2_diff(phi, phi_iter)
		if residual < _epsilon:
			converged = cg_ok
			break
		phi = accel.accelerate(phi, phi_iter)

	_phi = phi
	return {"converged": converged, "residual": residual}


func _advance(dt: float, source_end: PackedFloat64Array, has_end: bool) -> void:
	if not valid:
		return
	if not (dt > 0.0 and is_finite(dt)):
		push_error("dt must be a positive, finite time step")
		return
	var cells: int = _op.cells
	var G: int = _op.groups
	var phi_old: PackedFloat64Array = _phi.duplicate()
	_refresh_chi_effective(dt)

	var production_old: PackedFloat64Array = PackedFloat64Array()
	if _theta < 1.0 and not _kin.empty():
		production_old = DelayedNeutronKinetics.accumulate_production(_mats, _medium, G, cells, cells, phi_old)
	var qd: PackedFloat64Array = DelayedNeutronKinetics.accumulate_delayed_source(
		_kin, _medium, G, cells, cells, dt, _theta, _precursors, production_old)
	var q_new: PackedFloat64Array = source_end if has_end else _source
	qd = DelayedNeutronKinetics.add_step_source(q_new, _source, G, cells, cells, _theta, qd)

	var expl: PackedFloat64Array = PackedFloat64Array()
	if _theta < 1.0:
		expl = _explicit_residual(phi_old)

	var res: Dictionary = _solve_step(phi_old, qd, expl, dt)
	if not _kin.empty():
		var production: PackedFloat64Array = DelayedNeutronKinetics.accumulate_production(_mats, _medium, G, cells, cells, _phi)
		_precursors = DelayedNeutronKinetics.update_precursors(
			_kin, _medium, cells, dt, _theta, production, production_old, _precursors)
	if has_end:
		_source = source_end
	_time += dt
	_steps += 1
	if not res["converged"] and _all_converged:
		_all_converged = false
		push_warning("TimeDependentSolver2D: step %d not converged (residual %s)" % [_steps, res["residual"]])
	if _verbose:
		print("t = %s s  step %d" % [_time, _steps])
