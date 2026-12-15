class_name Discretization1D
extends RefCounted
## 1-D finite-volume geometry and tridiagonal bands shared by the 1-D solvers.
## Port of ndiffusion solver_1d.cpp compute_geometry / build_tridiagonals (MIT, Ben Whewell).
## Internal layout: node index g * N + i with N = cells + 1 (last node is the Robin ghost).

enum Geometry { SLAB, CYLINDER, SPHERE }


## Returns {sa: [cells+1] surface areas, vol: [cells] volumes}.
static func geometry(geom: int, edges: PackedFloat64Array) -> Dictionary:
	var cells: int = edges.size() - 1
	var sa: PackedFloat64Array = PackedFloat64Array()
	var vol: PackedFloat64Array = PackedFloat64Array()
	sa.resize(cells + 1)
	vol.resize(cells)
	if geom == Geometry.SLAB:
		sa.fill(1.0)
		for i: int in range(cells):
			vol[i] = edges[i + 1] - edges[i]
	elif geom == Geometry.CYLINDER:
		for i: int in range(cells + 1):
			sa[i] = 2.0 * PI * edges[i]
		for i: int in range(cells):
			vol[i] = PI * (edges[i + 1] * edges[i + 1] - edges[i] * edges[i])
	else:
		for i: int in range(cells + 1):
			sa[i] = 4.0 * PI * edges[i] * edges[i]
		for i: int in range(cells):
			vol[i] = (4.0 / 3.0) * PI * (pow(edges[i + 1], 3.0) - pow(edges[i], 3.0))
	return {"sa": sa, "vol": vol}


## Returns {lower, diag, upper}, each [groups * N]. Harmonic-mean interface D over the
## centre-to-centre distance. The outer Robin BC is the last (ghost) row of each group.
## bc_left must be one entry per group (use NeutronLinalg.low_edge_bc first).
static func bands(mats: Materials, medium: PackedInt32Array, edges: PackedFloat64Array,
		sa: PackedFloat64Array, vol: PackedFloat64Array,
		bc: Array[BoundaryCondition], bc_left: Array[BoundaryCondition]) -> Dictionary:
	var cells: int = medium.size()
	var groups: int = mats.n_groups
	var N: int = cells + 1
	var lower: PackedFloat64Array = PackedFloat64Array()
	var diag: PackedFloat64Array = PackedFloat64Array()
	var upper: PackedFloat64Array = PackedFloat64Array()
	lower.resize(groups * N)
	diag.resize(groups * N)
	upper.resize(groups * N)
	lower.fill(0.0)
	diag.fill(0.0)
	upper.fill(0.0)

	for g: int in range(groups):
		for i: int in range(cells):
			var idx: int = g * N + i
			var dx: float = edges[i + 1] - edges[i]
			var mat: int = medium[i]

			var mat_r: int = medium[i + 1] if i < cells - 1 else mat
			var dx_r: float = (edges[i + 2] - edges[i + 1]) if i < cells - 1 else dx
			var D_i: float = mats.d(mat, g)
			var D_r: float = mats.d(mat_r, g)
			var D_right: float = 2.0 * D_i * D_r / (D_i + D_r)
			var coef_r: float = D_right * sa[i + 1] / (0.5 * (dx + dx_r) * vol[i])
			diag[idx] = coef_r + mats.sig_r(mat, g)
			upper[idx] = -coef_r

			if i > 0:
				var mat_l: int = medium[i - 1]
				var dx_l: float = edges[i] - edges[i - 1]
				var D_l: float = mats.d(mat_l, g)
				var D_left: float = 2.0 * D_i * D_l / (D_i + D_l)
				var coef_l: float = D_left * sa[i] / (0.5 * (dx_l + dx) * vol[i])
				diag[idx] += coef_l
				lower[idx] = -coef_l
			else:
				var alpha: float = NeutronLinalg.robin_ghost_ratio(bc_left[g], dx)
				diag[idx] += D_i * sa[0] / (dx * vol[0]) * (1.0 - alpha)

		var idx_bc: int = g * N + cells
		var dx_last: float = edges[cells] - edges[cells - 1]
		diag[idx_bc] = 0.5 * bc[g].A + bc[g].B / dx_last
		lower[idx_bc] = 0.5 * bc[g].A - bc[g].B / dx_last
		upper[idx_bc] = 0.0
	return {"lower": lower, "diag": diag, "upper": upper}
