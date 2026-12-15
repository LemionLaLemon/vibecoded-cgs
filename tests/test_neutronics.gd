extends RefCounted
## Verification of the 1-D k-eigenvalue port against ndiffusion reference values.
## Reference: upstream tests/test_1d_k_eigenvalue.py and cpp/src/main.cpp (1-group, 1 material,
## D=3.850204978408833, removal=0.1532, nusigf=0.1570, zero-flux BC, 20 cells).
## Sphere note: the upstream C++ main.cpp lists 1.00001243892 for the R=100 cm sphere, which is
## identical to the slab value and is NOT reproduced by the same finite-volume scheme. An
## independent dense solve of the scheme (scratch check) gives 1.00002954977 at 20 cells, and
## that is what this port matches. The continuous sphere has exact keff = 1 by construction
## (B^2 = (pi/R)^2), and the error converges O(h^2): 3.0e-5 @20, 7.4e-6 @40 cells.


func _one_group_materials() -> Materials:
	var m: Materials = Materials.new()
	m.n_mat = 1
	m.n_groups = 1
	m.D = PackedFloat64Array([3.850204978408833])
	m.removal = PackedFloat64Array([0.1532])
	m.scatter = PackedFloat64Array([0.0])
	m.chi = PackedFloat64Array([1.0])
	m.nusigf = PackedFloat64Array([0.1570])
	m.velocity = PackedFloat64Array([2.2e5])
	return m


func _linspace(start: float, stop: float, n: int) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	for i: int in range(n):
		out.append(start + (stop - start) * float(i) / float(n - 1))
	return out


func _uniform_map(cells: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(cells)
	out.fill(0)
	return out


func _zero_flux_bc() -> Array[BoundaryCondition]:
	return [BoundaryCondition.new(1.0, 0.0)] as Array[BoundaryCondition]


func test_one_group_sphere_matches_ndiffusion(t: Object) -> void:
	var cells: int = 20
	var solver: KEigenSolver1D = KEigenSolver1D.new(
		_one_group_materials(), _uniform_map(cells), _linspace(0.0, 100.0, cells + 1),
		KEigenSolver1D.Geometry.SPHERE, _zero_flux_bc(), 1e-8, 1000)
	t.check(solver.valid, "sphere solver construction: " + solver.error_message)
	var res: SolverResult = solver.solve()
	t.check(res.converged, "sphere k-eigen solve converged")
	t.check_near(res.keff, 1.00002954977, 1e-7, "1-group sphere keff vs dense FV reference (20 cells)")
	t.check(res.flux.size() == cells, "flux has one value per cell (1 group)")


func test_one_group_slab_matches_ndiffusion(t: Object) -> void:
	var cells: int = 20
	var solver: KEigenSolver1D = KEigenSolver1D.new(
		_one_group_materials(), _uniform_map(cells), _linspace(0.0, 50.0, cells + 1),
		KEigenSolver1D.Geometry.SLAB, _zero_flux_bc(), 1e-8, 200)
	var res: SolverResult = solver.solve()
	t.check(res.converged, "slab k-eigen solve converged")
	t.check_near(res.keff, 1.00001243938, 1e-7, "1-group slab keff vs dense FV reference (20 cells)")


func test_sphere_mesh_convergence_meets_plan_target(t: Object) -> void:
	# Plan acceptance: keff = 1 within 1e-5 for the bare sphere. Analytic keff is exactly 1.
	var cells: int = 40
	var solver: KEigenSolver1D = KEigenSolver1D.new(
		_one_group_materials(), _uniform_map(cells), _linspace(0.0, 100.0, cells + 1),
		KEigenSolver1D.Geometry.SPHERE, _zero_flux_bc(), 1e-8, 1000)
	var res: SolverResult = solver.solve()
	t.check(res.converged, "40-cell sphere solve converged")
	t.check_near(res.keff, 1.0, 1e-5, "bare sphere keff within 1e-5 of analytic 1.0 at 40 cells")


func test_flux_positive_and_symmetric(t: Object) -> void:
	var cells: int = 20
	var solver: KEigenSolver1D = KEigenSolver1D.new(
		_one_group_materials(), _uniform_map(cells), _linspace(0.0, 100.0, cells + 1),
		KEigenSolver1D.Geometry.SPHERE, _zero_flux_bc(), 1e-8, 1000)
	var res: SolverResult = solver.solve()
	var all_pos: bool = true
	for v: float in res.flux:
		if v <= 0.0:
			all_pos = false
	t.check(all_pos, "fundamental-mode flux is strictly positive")
	# Spherically symmetric single-material problem: flux peaks at the centre.
	t.check(res.flux[0] > res.flux[cells - 1], "flux peaks at the sphere centre")


func test_rejects_bad_bc_count(t: Object) -> void:
	var solver: KEigenSolver1D = KEigenSolver1D.new(
		_one_group_materials(), _uniform_map(4), _linspace(0.0, 10.0, 5),
		KEigenSolver1D.Geometry.SLAB, [] as Array[BoundaryCondition])
	t.check(not solver.valid, "solver rejects a BC list that does not match n_groups")


## Cross-check against the ndiffusion driver's *computed* keff values (cpp/src/main.cpp run,
## MIT, Ben Whewell). Its printed "Reference" column is stale for several cases, so the
## computed values are the reference here.
func _mats(nm: int, ng: int, D: Array, rem: Array, sc: Array, chi: Array, nsf: Array) -> Materials:
	var m: Materials = Materials.new()
	m.n_mat = nm
	m.n_groups = ng
	m.D = PackedFloat64Array(D)
	m.removal = PackedFloat64Array(rem)
	m.scatter = PackedFloat64Array(sc)
	m.chi = PackedFloat64Array(chi)
	m.nusigf = PackedFloat64Array(nsf)
	return m


func _bcs(b: BoundaryCondition, n: int) -> Array[BoundaryCondition]:
	var out: Array[BoundaryCondition] = []
	for i: int in range(n):
		out.append(b)
	return out


func _two_mat_map(cells: int, iface: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in range(cells):
		out.append(0 if i < iface else 1)
	return out


func test_upstream_driver_cases(t: Object) -> void:
	var slab: int = KEigenSolver1D.Geometry.SLAB
	var cyl: int = KEigenSolver1D.Geometry.CYLINDER
	var sph: int = KEigenSolver1D.Geometry.SPHERE
	var zf: BoundaryCondition = BoundaryCondition.new(1.0, 0.0)
	var refl: BoundaryCondition = BoundaryCondition.new(0.0, 1.0)
	var mv: BoundaryCondition = BoundaryCondition.new(0.25, 0.5)
	var one_g: Materials = _mats(1, 1, [3.850204978408833], [0.1532], [0.0], [1.0], [0.1570])
	var two_m: Materials = _mats(2, 1, [5.0, 1.0], [0.5, 0.01], [0.0, 0.0], [1.0, 1.0], [0.7, 0.0])
	var cases: Array = [
		["1g slab 1mat", one_g, _zero(20), _lin(0, 50, 21), slab, _bcs(zf, 1), 1.00001243938],
		["1g slab 2mat", two_m, _two_mat_map(100, 50), _lin(0, 10, 101), slab, _bcs(zf, 1), 1.29550639],
		["1g cyl 1mat", one_g, _zero(20), _lin(0, 76.5535, 21), cyl, _bcs(zf, 1), 1.00002257],
		["1g cyl 2mat", two_m, _two_mat_map(100, 50), _lin(0, 10, 101), cyl, _bcs(zf, 1), 1.14148685],
		["1g sphere 1mat", one_g, _zero(20), _lin(0, 100, 21), sph, _bcs(zf, 1), 1.00002959],
		["1g sphere 2mat", two_m, _two_mat_map(150, 75), _lin(0, 10, 151), sph, _bcs(zf, 1), 0.95890326],
		["2g sphere no-scatter", _mats(1, 2, [3.850204978408833, 3.850204978408833], [0.1532, 0.1532], [0, 0, 0, 0], [1.0, 0.0], [0.1570, 0.1570]), _zero(20), _lin(0, 100, 21), sph, _bcs(zf, 2), 1.00002959],
		["2g sphere downscatter", _mats(1, 2, [0.1, 0.1], [0.0362, 0.121], [0, 0, 0.0241, 0], [1.0, 0.0], [0.0085, 0.185]), _zero(50), _lin(0, 5, 51), sph, _bcs(refl, 2), 1.25268253],
		["2g sphere 2mat", _mats(2, 2, [1, 1, 1, 1], [0.01, 0.01, 0.01, 0.00049], [0, 0, 0.001, 0, 0, 0, 0.009, 0], [1, 0, 1, 0], [0.00085, 0.057, 0, 0]), _two_mat_map(100, 50), _lin(0, 100, 101), sph, _bcs(mv, 2), 1.06508509],
		["2g sphere subcritical", _mats(1, 2, [1, 1], [0.01, 0.01], [0, 0, 0.001, 0], [1.0, 0.0], [0.00085, 0.057]), _zero(100), _lin(0, 50, 101), sph, _bcs(mv, 2), 0.36870269],
	]
	for c: Array in cases:
		var solver: KEigenSolver1D = KEigenSolver1D.new(c[1], c[2], c[3], c[4], c[5], 1e-8, 1000, 1000)
		var res: SolverResult = solver.solve()
		t.check(res.converged, "%s converged" % c[0])
		t.check_near(res.keff, c[6], 1e-7, "%s keff vs ndiffusion computed value" % c[0])


func _zero(cells: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(cells)
	out.fill(0)
	return out


func _lin(a: float, b: float, n: int) -> PackedFloat64Array:
	return _linspace(a, b, n)


## 2-D structured solver cross-check against the compiled upstream KEigenSolver2D
## (scratch driver, both CG and GS inner solvers agree to 10 digits).
func test_2d_structured_matches_upstream(t: Object) -> void:
	var zf: BoundaryCondition = BoundaryCondition.new(1.0, 0.0)
	var refl: BoundaryCondition = BoundaryCondition.new(0.0, 1.0)
	var m1: Materials = _mats(1, 1, [1.0], [0.1], [0.0], [1.0], [0.11])
	var m2: Materials = _mats(2, 2, [1.0, 0.4, 1.5, 0.5], [0.05, 0.1, 0.03, 0.08],
		[0, 0, 0.02, 0, 0, 0, 0.01, 0], [1, 0, 1, 0], [0.012, 0.10, 0, 0])
	var xy: int = KEigenSolver2D.Coords.XY
	var rz: int = KEigenSolver2D.Coords.RZ

	var split_x: PackedInt32Array = PackedInt32Array()
	split_x.resize(30)
	for i: int in range(6):
		for j: int in range(5):
			split_x[i * 5 + j] = 0 if i < 3 else 1
	var split_r: PackedInt32Array = PackedInt32Array()
	split_r.resize(30)
	for i: int in range(6):
		for j: int in range(5):
			split_r[i * 5 + j] = 0 if j < 3 else 1
	var uniform_100: PackedInt32Array = _zero(100)
	var uniform_30: PackedInt32Array = _zero(30)

	var cases: Array = [
		["A xy 1g", m1, uniform_100, _linspace(0, 20, 11), _linspace(0, 20, 11), xy, zf, zf, 0.9794174584],
		["B xy 2g2m", m2, split_x, _linspace(0, 12, 7), _linspace(0, 10, 6), xy, zf, refl, 0.3727902444],
		["C rz 1g", m1, uniform_30, _linspace(0, 10, 7), _linspace(0, 5, 6), rz, zf, zf, 0.3116587078],
		["D rz 2g2m", m2, split_r, _linspace(0, 12, 7), _linspace(0, 10, 6), rz, zf, zf, 0.1675544787],
	]
	for c: Array in cases:
		for use_cg: bool in [true, false]:
			var bcx: Array[BoundaryCondition] = _bcs(c[6], c[1].n_groups)
			var bcy: Array[BoundaryCondition] = _bcs(c[7], c[1].n_groups)
			var solver: KEigenSolver2D = KEigenSolver2D.new(c[1], c[2], c[3], c[4], c[5], bcx, bcy, 1e-8, 1000, 1000, false, use_cg)
			var res: SolverResult = solver.solve()
			var tag: String = "%s (%s)" % [c[0], "CG" if use_cg else "GS"]
			t.check(res.converged, "%s converged" % tag)
			t.check_near(res.keff, c[8], 1e-8, "%s keff vs upstream" % tag)


## Fixed-source and time-dependent 1-D solvers, checked against the compiled upstream
## (scratch driver, cpp FixedSourceSolver / TimeDependentSolver).
func _kinetics_6g() -> KineticsData:
	var k: KineticsData = KineticsData.new()
	k.n_precursor = 6
	k.lambda = PackedFloat64Array([0.0124, 0.0305, 0.111, 0.301, 1.14, 3.01])
	k.beta = PackedFloat64Array([0.000215, 0.001424, 0.001274, 0.002568, 0.000748, 0.000273])
	k.chi_delayed = PackedFloat64Array([1, 1, 1, 1, 1, 1])
	return k


func _medium_rho(rho: float) -> Materials:
	var m: Materials = Materials.new()
	m.n_mat = 1
	m.n_groups = 1
	m.D = PackedFloat64Array([1.0])
	m.removal = PackedFloat64Array([0.1570 * (1.0 - rho)])
	m.scatter = PackedFloat64Array([0.0])
	m.chi = PackedFloat64Array([1.0])
	m.nusigf = PackedFloat64Array([0.1570])
	m.velocity = PackedFloat64Array([2.2e5])
	return m


func test_fixed_source_1g_slab_matches_upstream(t: Object) -> void:
	var m: Materials = _one_group_materials()
	m.velocity = PackedFloat64Array([2.2e5])
	var fs: FixedSourceSolver1D = FixedSourceSolver1D.new(
		m, _uniform_map(20), _linspace(0.0, 50.0, 21), Discretization1D.Geometry.SLAB,
		_zero_flux_bc(), 1e-10, 2000)
	t.check(fs.valid, "fixed-source solver constructs: " + fs.error_message)
	var q: PackedFloat64Array = PackedFloat64Array()
	q.resize(20)
	q.fill(1.0)
	var res: FixedSourceResult = fs.solve(q)
	t.check(res.converged, "1-group fixed-source converged")
	t.check_near(res.flux[0], 6.5267423079, 1e-7, "fixed-source flux at cell 0 vs upstream")
	t.check_near(res.flux[10], 6.4692151523, 1e-7, "fixed-source flux at cell 10 vs upstream")
	t.check_near(res.flux[19], 1.5792150532, 1e-7, "fixed-source flux at last cell vs upstream")


func test_fixed_source_2g_sphere_downscatter_matches_upstream(t: Object) -> void:
	var m: Materials = _mats(1, 2, [0.1, 0.1], [0.0362, 0.121], [0, 0, 0.0241, 0], [1.0, 0.0], [0.0085, 0.185])
	m.velocity = PackedFloat64Array([1e7, 2e5])
	var refl: BoundaryCondition = BoundaryCondition.new(0.0, 1.0)
	var fs: FixedSourceSolver1D = FixedSourceSolver1D.new(
		m, _zero(50), _linspace(0.0, 5.0, 51), Discretization1D.Geometry.SPHERE,
		_bcs(refl, 2), 1e-10, 2000)
	var q: PackedFloat64Array = PackedFloat64Array()
	q.resize(100)
	q.fill(0.0)
	for c: int in range(50):
		q[c * 2 + 0] = 1.0
	var res: FixedSourceResult = fs.solve(q)
	t.check(res.converged, "2-group fixed-source converged")
	t.check_near(res.flux[0], 27.6243093923, 1e-6, "2g fixed-source g0 cell0 vs upstream")
	t.check_near(res.flux[1], 5.5020318707, 1e-6, "2g fixed-source g1 cell0 vs upstream")
	t.check_near(res.flux[99], 5.5020318707, 1e-6, "2g fixed-source g1 cell49 vs upstream")


func test_kinetics_critical_stays_critical(t: Object) -> void:
	var td: TimeDependentSolver1D = TimeDependentSolver1D.new(
		_medium_rho(0.0), _zero(8), _linspace(0.0, 10.0, 9), Discretization1D.Geometry.SLAB,
		_bcs(BoundaryCondition.new(0.0, 1.0), 1), _ones(8), 1e-10, 500, false, _kinetics_6g())
	t.check(td.valid, "time-dependent solver constructs: " + td.error_message)
	var r: TimeDependentResult = td.run(1.0, 10)
	t.check(r.converged, "critical kinetics converged")
	t.check_near(r.flux[0], 1.0, 1e-9, "critical infinite medium stays at amplitude 1")


func test_kinetics_dollar_step_matches_upstream(t: Object) -> void:
	var beta_total: float = 0.0
	for b: float in _kinetics_6g().beta:
		beta_total += b
	var rho: float = 0.5 * beta_total
	var td: TimeDependentSolver1D = TimeDependentSolver1D.new(
		_medium_rho(0.0), _zero(8), _linspace(0.0, 10.0, 9), Discretization1D.Geometry.SLAB,
		_bcs(BoundaryCondition.new(0.0, 1.0), 1), _ones(8), 1e-10, 500, false, _kinetics_6g())
	td.update_materials(_medium_rho(rho))
	var r: TimeDependentResult = td.run(1e-5, 2000)
	t.check(r.converged, "dollar-step kinetics converged")
	t.check_near(r.flux[0], 1.8990090076, 1e-7, "$0.50 step amplitude at 0.02 s vs upstream (BE)")

	var cn: TimeDependentSolver1D = TimeDependentSolver1D.new(
		_medium_rho(0.0), _zero(8), _linspace(0.0, 10.0, 9), Discretization1D.Geometry.SLAB,
		_bcs(BoundaryCondition.new(0.0, 1.0), 1), _ones(8), 1e-10, 500, false, _kinetics_6g(),
		PackedFloat64Array(), 0.5)
	cn.update_materials(_medium_rho(rho))
	var rc: TimeDependentResult = cn.run(1e-5, 2000)
	t.check_near(rc.flux[0], 1.8991403596, 1e-7, "$0.50 step amplitude, Crank-Nicolson vs upstream")


func _ones(n: int) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(n)
	out.fill(1.0)
	return out


## 2-D fixed-source and time-dependent solvers vs compiled upstream (scratch driver).
func _split_map_rz(nx: int, ny: int, split: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(nx * ny)
	for i: int in range(nx):
		for j: int in range(ny):
			out[i * ny + j] = 0 if j < split else 1
	return out


func test_2d_fixed_source_matches_upstream(t: Object) -> void:
	var zf: BoundaryCondition = BoundaryCondition.new(1.0, 0.0)
	var m1: Materials = _mats(1, 1, [1.0], [0.1], [0.0], [1.0], [0.11])
	m1.velocity = PackedFloat64Array([2e5])
	var q_a: PackedFloat64Array = PackedFloat64Array()
	q_a.resize(100)
	q_a.fill(1.0)
	for use_cg: bool in [true, false]:
		var tag: String = "FS2A %s" % ("CG" if use_cg else "GS")
		var fs: FixedSourceSolver2D = FixedSourceSolver2D.new(m1, _zero(100), _linspace(0, 20, 11), _linspace(0, 20, 11),
			KEigenSolver2D.Coords.XY, _bcs(zf, 1), _bcs(zf, 1), 1e-10, 2000, false, use_cg)
		var res: FixedSourceResult = fs.solve(q_a)
		t.check(res.converged, "%s converged" % tag)
		t.check_near(res.flux[0], 9.9232111744, 1e-7, "%s flux cell 0" % tag)
		t.check_near(res.flux[55], 8.9419272207, 1e-7, "%s flux mid" % tag)
		t.check_near(res.flux[99], 1.3437990957, 1e-7, "%s flux last" % tag)

	var refl: BoundaryCondition = BoundaryCondition.new(0.0, 1.0)
	var mrz: Materials = _mats(2, 2, [1.0, 0.4, 1.5, 0.5], [0.05, 0.1, 0.03, 0.08],
		[0, 0, 0.02, 0, 0, 0, 0.01, 0], [1, 0, 1, 0], [0.012, 0.10, 0, 0])
	mrz.velocity = PackedFloat64Array([1e7, 2e5, 1e7, 2e5])
	var q_b: PackedFloat64Array = PackedFloat64Array()
	q_b.resize(60)
	q_b.fill(0.0)
	for c: int in range(30):
		q_b[c * 2] = 1.0
	for use_cg: bool in [true, false]:
		var tag2: String = "FSB rz 2g2m %s" % ("CG" if use_cg else "GS")
		var fs2: FixedSourceSolver2D = FixedSourceSolver2D.new(mrz, _split_map_rz(6, 5, 3), _linspace(0, 12, 7), _linspace(0, 10, 6),
			KEigenSolver2D.Coords.RZ, _bcs(zf, 2), _bcs(zf, 2), 1e-10, 2000, false, use_cg)
		var res2: FixedSourceResult = fs2.solve(q_b)
		t.check(res2.converged, "%s converged" % tag2)
		t.check_near(res2.flux[0], 10.8410715822, 1e-7, "%s g0 cell0" % tag2)
		t.check_near(res2.flux[1], 1.7528642793, 1e-7, "%s g1 cell0" % tag2)
		t.check_near(res2.flux[59], 0.0472330235, 1e-7, "%s g1 last cell" % tag2)


func test_2d_kinetics_matches_upstream(t: Object) -> void:
	var refl: BoundaryCondition = BoundaryCondition.new(0.0, 1.0)
	var init: PackedFloat64Array = PackedFloat64Array([1.0, 1.0, 1.0, 1.0])
	var map: PackedInt32Array = _zero(4)
	var crit: TimeDependentSolver2D = TimeDependentSolver2D.new(_medium_rho(0.0), map, _linspace(0, 10, 3), _linspace(0, 10, 3),
		KEigenSolver2D.Coords.XY, _bcs(refl, 1), _bcs(refl, 1), init, 1e-10, 500, false, _kinetics_6g())
	t.check(crit.valid, "2-D time solver constructs: " + crit.error_message)
	var rc: TimeDependentResult = crit.run(1.0, 10)
	t.check_near(rc.flux[0], 1.0, 1e-9, "2-D critical kinetics stays at amplitude 1")

	var bt: float = 0.0
	for b: float in _kinetics_6g().beta:
		bt += b
	var be: TimeDependentSolver2D = TimeDependentSolver2D.new(_medium_rho(0.0), map, _linspace(0, 10, 3), _linspace(0, 10, 3),
		KEigenSolver2D.Coords.XY, _bcs(refl, 1), _bcs(refl, 1), init, 1e-10, 500, false, _kinetics_6g())
	be.update_materials(_medium_rho(0.5 * bt))
	var rb: TimeDependentResult = be.run(1e-5, 2000)
	t.check_near(rb.flux[0], 1.8990090076, 1e-7, "2-D $0.50 step amplitude (BE) vs upstream")

	var cn: TimeDependentSolver2D = TimeDependentSolver2D.new(_medium_rho(0.0), map, _linspace(0, 10, 3), _linspace(0, 10, 3),
		KEigenSolver2D.Coords.XY, _bcs(refl, 1), _bcs(refl, 1), init, 1e-10, 500, false, _kinetics_6g(),
		PackedFloat64Array(), 0.5)
	cn.update_materials(_medium_rho(0.5 * bt))
	var rcn: TimeDependentResult = cn.run(1e-5, 2000)
	t.check_near(rcn.flux[0], 1.8991403596, 1e-7, "2-D $0.50 step amplitude (CN) vs upstream")


## Synthetic BWR library (see bwr_synthetic_xs.gd): calibration to FSAR 15.0 nominal targets.
func test_synthetic_bwr_xs_calibration(t: Object) -> void:
	var k0: float = BWRSyntheticXS.k_inf(BWRSyntheticXS.ALPHA_NOMINAL, BWRSyntheticXS.T0_K)
	t.check_near(k0, BWRSyntheticXS.K_REF, 1e-9, "synthetic k_inf at reference equals K_REF")
	var h: float = 0.5
	var dka: float = (BWRSyntheticXS.k_inf(BWRSyntheticXS.ALPHA_NOMINAL + h * 0.01, BWRSyntheticXS.T0_K)
		- BWRSyntheticXS.k_inf(BWRSyntheticXS.ALPHA_NOMINAL - h * 0.01, BWRSyntheticXS.T0_K)) / (2.0 * h * 0.01)
	t.check_near(dka / BWRSyntheticXS.target_dk_dalpha(), 1.0, 1e-6, "void coefficient matches FSAR 15.0 (-7.48 cents/%)")
	var dkt: float = (BWRSyntheticXS.k_inf(BWRSyntheticXS.ALPHA_NOMINAL, BWRSyntheticXS.T0_K + 0.5)
		- BWRSyntheticXS.k_inf(BWRSyntheticXS.ALPHA_NOMINAL, BWRSyntheticXS.T0_K - 0.5)) / 1.0
	t.check_near(dkt / BWRSyntheticXS.target_dk_dT(), 1.0, 1e-6, "Doppler coefficient matches FSAR 15.0 (-0.311 cents/F)")
	# A reflective slab is an infinite medium, so the 1-D solver must return k_inf exactly.
	var m: Materials = BWRSyntheticXS.materials(BWRSyntheticXS.ALPHA_NOMINAL, BWRSyntheticXS.T0_K)
	var n: int = 40
	var solver: KEigenSolver1D = KEigenSolver1D.new(m, _zero(n), _linspace(0.0, 100.0, n + 1),
		KEigenSolver1D.Geometry.SLAB, _bcs(BoundaryCondition.new(0.0, 1.0), 2), 1e-10, 2000, 1000)
	var res: SolverResult = solver.solve()
	t.check(res.converged, "reflective slab k-eigen converged")
	t.check_near(res.keff, k0, 1e-7, "reflective slab solver recovers analytic k_inf")


## Absorber/poison terms: defaults are neutral, and each term reduces k_inf as expected.
func test_synthetic_absorbers_monotone(t: Object) -> void:
	var a: float = BWRSyntheticXS.ALPHA_NOMINAL
	var T: float = BWRSyntheticXS.T0_K
	var k0: float = BWRSyntheticXS.k_inf_full(a, T)
	t.check_near(k0, BWRSyntheticXS.k_inf(a, T), 1e-12, "full-state k equals base k with no absorbers")
	t.check(BWRSyntheticXS.k_inf_full(a, T, 0.5) < k0, "control rod insertion reduces k")
	t.check(BWRSyntheticXS.k_inf_full(a, T, 1.0) < BWRSyntheticXS.k_inf_full(a, T, 0.5), "deeper insertion reduces k further")
	t.check(BWRSyntheticXS.k_inf_full(a, T, 0.0, 1.0) < k0, "xenon reduces k")
	t.check(BWRSyntheticXS.k_inf_full(a, T, 0.0, 0.0, 1.0) < k0, "samarium reduces k")
	t.check(BWRSyntheticXS.k_inf_full(a, T, 0.0, 0.0, 0.0, 100.0) < k0, "soluble boron reduces k")
	# The solver must agree with the analytic full-state value.
	var m: Materials = BWRSyntheticXS.materials_full(a, T, 0.5, 1.0, 0.5, 10.0)
	var n: int = 40
	var solver: KEigenSolver1D = KEigenSolver1D.new(m, _zero(n), _linspace(0.0, 100.0, n + 1),
		KEigenSolver1D.Geometry.SLAB, _bcs(BoundaryCondition.new(0.0, 1.0), 2), 1e-10, 2000, 1000)
	var res: SolverResult = solver.solve()
	t.check_near(res.keff, BWRSyntheticXS.k_inf_full(a, T, 0.5, 1.0, 0.5, 10.0), 1e-7, "full-state reflective slab recovers analytic k_inf")
