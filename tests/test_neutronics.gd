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
