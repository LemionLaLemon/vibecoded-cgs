extends RefCounted
## Published benchmarks, as in ndiffusion tests/test_benchmarks.py (Yu et al., arXiv:2411.15693).
## Tolerances match upstream: Ringhals 5e-4, TWIGL 1e-3.


func _two_group(rows: Array) -> Materials:
	# rows: (D1, D2, Sa1, Sa2, S12, nuSf1, nuSf2). Fission born fast, down-scatter only.
	var m: Materials = Materials.new()
	m.n_mat = rows.size()
	m.n_groups = 2
	m.D = PackedFloat64Array()
	m.removal = PackedFloat64Array()
	m.scatter = PackedFloat64Array()
	m.chi = PackedFloat64Array()
	m.nusigf = PackedFloat64Array()
	for r: Array in rows:
		var d1: float = r[0]
		var d2: float = r[1]
		var sa1: float = r[2]
		var sa2: float = r[3]
		var s12: float = r[4]
		m.D.append_array([d1, d2])
		m.removal.append_array([sa1 + s12, sa2])
		m.scatter.append_array([0.0, 0.0, s12, 0.0])
		m.chi.append_array([1.0, 0.0])
		m.nusigf.append_array([r[5], r[6]])
	m.velocity = PackedFloat64Array([1e7, 2e5])
	return m


func _bc_list(bcs: Array) -> Array[BoundaryCondition]:
	var out: Array[BoundaryCondition] = []
	for b: BoundaryCondition in bcs:
		out.append(b)
	return out


func test_ringhals_1d_keff(t: Object) -> void:
	var m: Materials = _two_group([
		[1.4376, 0.3723, 0.0115, 0.1019, 0.0151, 0.0057, 0.1425],  # core
		[1.3116, 0.2624, -0.0098, 0.0284, 0.0238, 0.0, 0.0],       # reflector
	])
	var A: float = 279.5
	var B: float = 161.25
	var cells: int = int(round(A / 0.25))
	var edges: PackedFloat64Array = PackedFloat64Array()
	for i: int in range(cells + 1):
		edges.append(A * i / float(cells))
	var medium: PackedInt32Array = PackedInt32Array()
	for i: int in range(cells):
		medium.append(0 if edges[i] < B else 1)
	var bc: Array[BoundaryCondition] = _bc_list([
		BoundaryCondition.new(0.5, 1.3116),
		BoundaryCondition.new(0.5, 0.2624),
	])
	var solver: KEigenSolver1D = KEigenSolver1D.new(m, medium, edges, KEigenSolver1D.Geometry.SLAB, bc, 1e-8, 2000, 100)
	t.check(solver.valid, "Ringhals solver constructs: " + solver.error_message)
	var res: SolverResult = solver.solve()
	t.check(res.converged, "Ringhals k-eigen converged")
	t.check_near(res.keff, 1.0037, 5e-4, "Ringhals 1-D keff vs published 1.0037")


func test_twigl_2d_keff(t: Object) -> void:
	var m: Materials = _two_group([
		[1.4, 0.4, 0.010, 0.15, 0.01, 0.007, 0.20],   # seed
		[1.3, 0.5, 0.008, 0.05, 0.01, 0.003, 0.06],   # blanket
	])
	var n: int = 80
	var edges: PackedFloat64Array = PackedFloat64Array()
	for i: int in range(n + 1):
		edges.append(80.0 * i / float(n))
	var medium: PackedInt32Array = PackedInt32Array()
	medium.resize(n * n)
	for i: int in range(n):
		for j: int in range(n):
			var x: float = i + 0.5
			var y: float = j + 0.5
			var seed: bool = (y > 24 and y < 56 and x < 56) or (x > 24 and x < 56 and y < 24)
			medium[i * n + j] = 0 if seed else 1
	var zf: BoundaryCondition = BoundaryCondition.new(1.0, 0.0)
	var solver: KEigenSolver2D = KEigenSolver2D.new(m, medium, edges, edges, KEigenSolver2D.Coords.XY,
		_bc_list([zf, zf]), _bc_list([zf, zf]), 1e-7, 1000, 200, false, true)
	t.check(solver.valid, "TWIGL solver constructs: " + solver.error_message)
	var res: SolverResult = solver.solve()
	t.check(res.converged, "TWIGL k-eigen converged")
	t.check_near(res.keff, 0.9133, 1e-3, "TWIGL 2-D keff vs published 0.9133")


## Radial 764-assembly XY core (synthetic library): nominal state is critical at the calibrated
## rod insertion. Xe = 0.5 and Sm = 0.3 are assumed equilibrium values (docs/cgs_design_data.md 8.4).
func test_radial_core_critical_at_nominal(t: Object) -> void:
	var core: CoreRadialXY = CoreRadialXY.new()
	var n: int = 0
	for v: int in core.mask:
		n += v
	t.check(n == 764, "radial core has 764 assemblies")
	var res: SolverResult = core.solve(BWRSyntheticXS.ALPHA_NOMINAL, BWRSyntheticXS.T0_K, 0.6103516, 0.5, 0.3, 0.0)
	t.check(res.converged, "radial core k-eigen converged")
	t.check_near(res.keff, 1.0, 2e-3, "nominal radial core is critical at calibrated rod insertion")
