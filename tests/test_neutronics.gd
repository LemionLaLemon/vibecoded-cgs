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
