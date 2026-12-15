class_name Structured2DOperator
extends RefCounted
## Structured 2-D finite-volume operator shared by the XY/RZ solvers.
## Port of ndiffusion solver_2d_structured.cpp (compute_geometry_2d, build_coefficients_2d,
## build_symmetric_coefficients_2d, apply_symmetric_2d, cg_solve). MIT, Ben Whewell.
##
## Cell (i, j): i along x (or axial z), j along y (or radial r). Flat within-group index
## ij = i*ny + j; internal flux index flat = g*cells + ij.
## Right-x and top-y ghost rows are Robin BCs; left-x and bottom-y are reflective by default.

enum Coords { XY, RZ }

var error_message: String = ""
var nx: int = 0
var ny: int = 0
var groups: int = 0
var cells: int = 0
var geom: int = Coords.XY

var vol: PackedFloat64Array = PackedFloat64Array()
var a_W: PackedFloat64Array = PackedFloat64Array()
var a_E: PackedFloat64Array = PackedFloat64Array()
var a_S: PackedFloat64Array = PackedFloat64Array()
var a_N: PackedFloat64Array = PackedFloat64Array()
var diag: PackedFloat64Array = PackedFloat64Array()
var ghost_diag: PackedFloat64Array = PackedFloat64Array()
var ghost_lower: PackedFloat64Array = PackedFloat64Array()
var aWs: PackedFloat64Array = PackedFloat64Array()
var aEs: PackedFloat64Array = PackedFloat64Array()
var aSs: PackedFloat64Array = PackedFloat64Array()
var aNs: PackedFloat64Array = PackedFloat64Array()
var diags: PackedFloat64Array = PackedFloat64Array()


## bc_x_left / bc_y_bottom: empty = reflective; otherwise one entry per group.
func _init(mats: Materials, medium: PackedInt32Array, edges_x: PackedFloat64Array,
		edges_y: PackedFloat64Array, coords: int,
		bc_x: Array[BoundaryCondition], bc_y: Array[BoundaryCondition],
		bc_x_left: Array[BoundaryCondition] = [],
		bc_y_bottom: Array[BoundaryCondition] = []) -> void:
	geom = coords
	nx = edges_x.size() - 1
	ny = edges_y.size() - 1
	groups = mats.n_groups
	cells = nx * ny
	if nx < 1 or ny < 1:
		error_message = "edges_x and edges_y must each have at least 2 entries"
		return
	if medium.size() != cells:
		error_message = "medium_map size must equal nx * ny"
		return
	if bc_x.size() != groups or bc_y.size() != groups:
		error_message = "bc_x and bc_y must have one entry per energy group"
		return
	var mat_err: String = mats.validation_error()
	if mat_err != "":
		error_message = mat_err
		return
	if not NeutronLinalg.validate_increasing(edges_x) or not NeutronLinalg.validate_increasing(edges_y):
		error_message = "edges must be strictly increasing"
		return
	for m: int in medium:
		if m < 0 or m >= mats.n_mat:
			error_message = "medium_map contains a material index out of range"
			return
	var on_axis_y: bool = coords == Coords.RZ and edges_y[0] <= 0.0
	var left: Array[BoundaryCondition] = NeutronLinalg.low_edge_bc(bc_x_left, groups, false)
	var bottom: Array[BoundaryCondition] = NeutronLinalg.low_edge_bc(bc_y_bottom, groups, on_axis_y)
	if left.is_empty() or bottom.is_empty():
		error_message = "left/bottom BC must be empty (reflective) or one entry per group; bottom reflective on r = 0"
		return

	var sa_x: PackedFloat64Array = PackedFloat64Array()
	var sa_y: PackedFloat64Array = PackedFloat64Array()
	_geometry(edges_x, edges_y, sa_x, sa_y)
	_coefficients(mats, medium, edges_x, edges_y, sa_x, sa_y, bc_x, bc_y, left, bottom)
	_symmetric()


static func d_harm(a: float, b: float) -> float:
	return 2.0 * a * b / (a + b)


func _geometry(ex: PackedFloat64Array, ey: PackedFloat64Array,
		sa_x: PackedFloat64Array, sa_y: PackedFloat64Array) -> void:
	vol.resize(cells)
	sa_x.resize((nx + 1) * ny)
	sa_y.resize(nx * (ny + 1))
	if geom == Coords.XY:
		for i: int in range(nx + 1):
			for j: int in range(ny):
				sa_x[i * ny + j] = ey[j + 1] - ey[j]
		for i: int in range(nx):
			for j: int in range(ny + 1):
				sa_y[i * (ny + 1) + j] = ex[i + 1] - ex[i]
		for i: int in range(nx):
			for j: int in range(ny):
				vol[i * ny + j] = (ex[i + 1] - ex[i]) * (ey[j + 1] - ey[j])
	else:
		for i: int in range(nx + 1):
			for j: int in range(ny):
				sa_x[i * ny + j] = PI * (ey[j + 1] * ey[j + 1] - ey[j] * ey[j])
		for i: int in range(nx):
			for j: int in range(ny + 1):
				sa_y[i * (ny + 1) + j] = 2.0 * PI * ey[j] * (ex[i + 1] - ex[i])
		for i: int in range(nx):
			for j: int in range(ny):
				vol[i * ny + j] = PI * (ey[j + 1] * ey[j + 1] - ey[j] * ey[j]) * (ex[i + 1] - ex[i])


func _coefficients(mats: Materials, medium: PackedInt32Array, ex: PackedFloat64Array,
		ey: PackedFloat64Array, sa_x: PackedFloat64Array, sa_y: PackedFloat64Array,
		bc_x: Array[BoundaryCondition], bc_y: Array[BoundaryCondition],
		left: Array[BoundaryCondition], bottom: Array[BoundaryCondition]) -> void:
	a_W.resize(groups * cells)
	a_E.resize(groups * cells)
	a_S.resize(groups * cells)
	a_N.resize(groups * cells)
	diag.resize(groups * cells)
	a_W.fill(0.0)
	a_E.fill(0.0)
	a_S.fill(0.0)
	a_N.fill(0.0)
	diag.fill(0.0)
	ghost_diag.resize(groups)
	ghost_lower.resize(groups)
	var dx_last: float = ex[nx] - ex[nx - 1]
	var dy_last: float = ey[ny] - ey[ny - 1]

	for g: int in range(groups):
		ghost_diag[g] = 0.5 * bc_x[g].A + bc_x[g].B / dx_last
		ghost_lower[g] = 0.5 * bc_x[g].A - bc_x[g].B / dx_last
		var num_top: float = 0.5 * bc_y[g].A - bc_y[g].B / dy_last
		var denom_top: float = 0.5 * bc_y[g].A + bc_y[g].B / dy_last
		var alpha_top: float = (-num_top / denom_top) if absf(denom_top) > 1e-30 else 1.0

		for i: int in range(nx):
			var dx: float = ex[i + 1] - ex[i]
			for j: int in range(ny):
				var flat: int = g * cells + i * ny + j
				var mat: int = medium[i * ny + j]
				var dy: float = ey[j + 1] - ey[j]
				var V: float = vol[i * ny + j]
				var D_ij: float = mats.d(mat, g)

				var mat_e: int = medium[(i + 1) * ny + j] if i < nx - 1 else mat
				var dx_e: float = (ex[i + 2] - ex[i + 1]) if i < nx - 1 else dx
				var D_e: float = d_harm(D_ij, mats.d(mat_e, g))
				var coef_e: float = D_e * sa_x[(i + 1) * ny + j] / (0.5 * (dx + dx_e) * V)
				diag[flat] += coef_e
				a_E[flat] = coef_e

				if i > 0:
					var mat_w: int = medium[(i - 1) * ny + j]
					var dx_w: float = ex[i] - ex[i - 1]
					var D_w: float = d_harm(D_ij, mats.d(mat_w, g))
					var coef_w: float = D_w * sa_x[i * ny + j] / (0.5 * (dx_w + dx) * V)
					diag[flat] += coef_w
					a_W[flat] = coef_w
				else:
					var alpha: float = NeutronLinalg.robin_ghost_ratio(left[g], dx)
					diag[flat] += D_ij * sa_x[j] / (dx * V) * (1.0 - alpha)

				var mat_n: int = medium[i * ny + (j + 1)] if j < ny - 1 else mat
				var dy_n: float = (ey[j + 2] - ey[j + 1]) if j < ny - 1 else dy
				var D_n: float = d_harm(D_ij, mats.d(mat_n, g))
				var coef_n: float = D_n * sa_y[i * (ny + 1) + (j + 1)] / (0.5 * (dy + dy_n) * V)
				if j < ny - 1:
					diag[flat] += coef_n
					a_N[flat] = coef_n
				else:
					diag[flat] += coef_n * (1.0 - alpha_top)

				if j > 0:
					var mat_s: int = medium[i * ny + (j - 1)]
					var dy_s: float = ey[j] - ey[j - 1]
					var D_s: float = d_harm(D_ij, mats.d(mat_s, g))
					var coef_s: float = D_s * sa_y[i * (ny + 1) + j] / (0.5 * (dy_s + dy) * V)
					diag[flat] += coef_s
					a_S[flat] = coef_s
				else:
					var alpha_b: float = NeutronLinalg.robin_ghost_ratio(bottom[g], dy)
					diag[flat] += D_ij * sa_y[i * (ny + 1)] / (dy * V) * (1.0 - alpha_b)

				diag[flat] += mats.sig_r(mat, g)


func _symmetric() -> void:
	aWs.resize(groups * cells)
	aEs.resize(groups * cells)
	aSs.resize(groups * cells)
	aNs.resize(groups * cells)
	diags.resize(groups * cells)
	aWs.fill(0.0)
	aEs.fill(0.0)
	aSs.fill(0.0)
	aNs.fill(0.0)
	diags.fill(0.0)
	for g: int in range(groups):
		var alpha_right: float = (-ghost_lower[g] / ghost_diag[g]) if absf(ghost_diag[g]) > 1e-30 else 1.0
		for i: int in range(nx):
			for j: int in range(ny):
				var flat: int = g * cells + i * ny + j
				var V: float = vol[i * ny + j]
				var d: float = diag[flat]
				if i == nx - 1:
					d -= a_E[flat] * alpha_right
				else:
					aEs[flat] = a_E[flat] * V
				aWs[flat] = a_W[flat] * V
				aSs[flat] = a_S[flat] * V
				aNs[flat] = a_N[flat] * V
				diags[flat] = d * V


## out = A_g v for one group at offset base. diag_slice is that group's [cells] diagonal
## (diags, or diags plus a time-absorption term).
func apply_sym(base: int, v: PackedFloat64Array, diag_slice: PackedFloat64Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(cells)
	for i: int in range(nx):
		for j: int in range(ny):
			var ij: int = i * ny + j
			var flat: int = base + ij
			var s: float = diag_slice[ij] * v[ij]
			if i < nx - 1:
				s -= aEs[flat] * v[(i + 1) * ny + j]
			if i > 0:
				s -= aWs[flat] * v[(i - 1) * ny + j]
			if j < ny - 1:
				s -= aNs[flat] * v[i * ny + (j + 1)]
			if j > 0:
				s -= aSs[flat] * v[i * ny + (j - 1)]
			out[ij] = s
	return out


## Jacobi-preconditioned CG for the symmetric within-group system A x = rhs (volume-integrated).
## Returns {x, converged, iterations}.
func cg_solve(base: int, rhs: PackedFloat64Array, x0: PackedFloat64Array,
		diag_slice: PackedFloat64Array, tol: float, max_it: int) -> Dictionary:
	var n: int = cells
	var bnorm: float = NeutronLinalg.norm2(rhs)
	if bnorm == 0.0:
		var zero: PackedFloat64Array = PackedFloat64Array()
		zero.resize(n)
		zero.fill(0.0)
		return {"x": zero, "converged": true, "iterations": 0}
	var x: PackedFloat64Array = x0.duplicate()
	var Ax: PackedFloat64Array = apply_sym(base, x, diag_slice)
	var r: PackedFloat64Array = PackedFloat64Array()
	r.resize(n)
	for i: int in range(n):
		r[i] = rhs[i] - Ax[i]
	var z: PackedFloat64Array = PackedFloat64Array()
	z.resize(n)
	for i: int in range(n):
		z[i] = r[i] / diag_slice[i]
	var p: PackedFloat64Array = z.duplicate()
	var rz: float = 0.0
	for i: int in range(n):
		rz += r[i] * z[i]
	var converged: bool = NeutronLinalg.norm2(r) / bnorm <= tol
	var it: int = 0
	while it < max_it and not converged:
		var Ap: PackedFloat64Array = apply_sym(base, p, diag_slice)
		var pAp: float = 0.0
		for i: int in range(n):
			pAp += p[i] * Ap[i]
		if pAp <= 0.0:
			break
		var alpha: float = rz / pAp
		for i: int in range(n):
			x[i] += alpha * p[i]
			r[i] -= alpha * Ap[i]
		it += 1
		if NeutronLinalg.norm2(r) / bnorm <= tol:
			converged = true
			break
		for i: int in range(n):
			z[i] = r[i] / diag_slice[i]
		var rz_new: float = 0.0
		for i: int in range(n):
			rz_new += r[i] * z[i]
		var beta: float = rz_new / rz
		for i: int in range(n):
			p[i] = z[i] + beta * p[i]
		rz = rz_new
	return {"x": x, "converged": converged, "iterations": it}


static func cg_tolerance(epsilon: float) -> float:
	var t: float = epsilon * 1e-2
	return t if t < 1e-9 else 1e-9


## Slice [base, base + cells) of a packed array.
static func group_slice(arr: PackedFloat64Array, base: int, n: int) -> PackedFloat64Array:
	return arr.slice(base, base + n)
