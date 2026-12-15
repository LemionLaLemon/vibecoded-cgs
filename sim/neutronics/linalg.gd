class_name NeutronLinalg
extends RefCounted
## Shared norms and checks for the neutronics solvers (port of ndiffusion solver_detail.hpp).


static func norm2(v: PackedFloat64Array) -> float:
	var s: float = 0.0
	for x: float in v:
		s += x * x
	return sqrt(s)


static func l2_diff(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var s: float = 0.0
	for i: int in range(a.size()):
		var d: float = a[i] - b[i]
		s += d * d
	return sqrt(s)


## ||a-b|| / ||a||, NaN if the iterate overflowed so no tolerance test passes.
static func rel_l2_diff(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var na: float = norm2(a)
	if not is_finite(na):
		return NAN
	return l2_diff(a, b) / (na if na > 0.0 else 1.0)


## Robin ghost ratio phi_ghost / phi_cell for a ghost node one cell width h outside the edge.
static func robin_ghost_ratio(bc: BoundaryCondition, h: float) -> float:
	var num: float = 0.5 * bc.A - bc.B / h
	var denom: float = 0.5 * bc.A + bc.B / h
	return (-num / denom) if absf(denom) > 1e-30 else 1.0


## Resolve a low-edge BC. Empty means reflective. On the r = 0 axis only A = 0 is valid.
## Returns null-equivalent empty array on error (caller checks is_empty with error flag).
static func low_edge_bc(bc: Array[BoundaryCondition], groups: int, on_axis: bool) -> Array[BoundaryCondition]:
	var out: Array[BoundaryCondition] = []
	if bc.is_empty():
		for g: int in range(groups):
			out.append(BoundaryCondition.new(0.0, 1.0))
		return out
	if bc.size() != groups:
		return []
	if on_axis:
		for b: BoundaryCondition in bc:
			if b.A != 0.0:
				return []
	return bc


static func validate_increasing(edges: PackedFloat64Array) -> bool:
	for i: int in range(1, edges.size()):
		if edges[i] <= edges[i - 1]:
			return false
	return true


## Fission source out[g * stride + c] = sum_gp chi_g nu_sigf_gp phi (or fission matrix).
## Ghost rows stay zero. Output size groups * stride.
static func accumulate_fission(mats: Materials, medium: PackedInt32Array, groups: int,
		cells: int, stride: int, phi: PackedFloat64Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(groups * stride)
	out.fill(0.0)
	var fis_mat: bool = mats.use_fission_matrix()
	for g: int in range(groups):
		for c: int in range(cells):
			var mat: int = medium[c]
			var src: float = 0.0
			for gp: int in range(groups):
				if fis_mat:
					src += mats.nu_sigf_mat(mat, g, gp) * phi[gp * stride + c]
				else:
					src += mats.chi_g(mat, g) * mats.nu_sigf(mat, gp) * phi[gp * stride + c]
			out[g * stride + c] = src
	return out
