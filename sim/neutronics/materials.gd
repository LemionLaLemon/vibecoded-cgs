class_name Materials
extends RefCounted
## Multigroup cross sections. Port of ndiffusion `Materials` (types.hpp, MIT, Ben Whewell).
## Flat row-major layout:
##   D, removal, chi, nusigf (standard mode): [n_mat * n_groups]
##   scatter: [n_mat * n_groups * n_groups], scatter[(m*G + g_to)*G + g_from]
##   velocity: [n_groups]
## nusigf may instead be a fission transfer matrix [n_mat*G*G] when chi is all zero.

var n_mat: int = 0
var n_groups: int = 0
var D: PackedFloat64Array = PackedFloat64Array()
var removal: PackedFloat64Array = PackedFloat64Array()
var scatter: PackedFloat64Array = PackedFloat64Array()
var chi: PackedFloat64Array = PackedFloat64Array()
var nusigf: PackedFloat64Array = PackedFloat64Array()
var velocity: PackedFloat64Array = PackedFloat64Array()


## Independent copy: every array is duplicated, so writes to the copy never alias the original.
func copy() -> Materials:
	var m: Materials = Materials.new()
	m.n_mat = n_mat
	m.n_groups = n_groups
	m.D = D.duplicate()
	m.removal = removal.duplicate()
	m.scatter = scatter.duplicate()
	m.chi = chi.duplicate()
	m.nusigf = nusigf.duplicate()
	m.velocity = velocity.duplicate()
	return m


func d(m: int, g: int) -> float:
	return D[m * n_groups + g]


func sig_r(m: int, g: int) -> float:
	return removal[m * n_groups + g]


func sig_s(m: int, g_to: int, g_from: int) -> float:
	return scatter[(m * n_groups + g_to) * n_groups + g_from]


func chi_g(m: int, g: int) -> float:
	return chi[m * n_groups + g]


func v(g: int) -> float:
	return velocity[g]


func nu_sigf(m: int, g: int) -> float:
	return nusigf[m * n_groups + g]


func nu_sigf_mat(m: int, g_to: int, g_from: int) -> float:
	return nusigf[(m * n_groups + g_to) * n_groups + g_from]


## True when nusigf holds a full F[g_to][g_from] matrix (chi all zero).
func use_fission_matrix() -> bool:
	if nusigf.size() != n_mat * n_groups * n_groups:
		return false
	for v: float in chi:
		if v != 0.0:
			return false
	return true


## Returns "" when valid, otherwise a human-readable error message.
func validation_error() -> String:
	if n_mat < 1:
		return "Materials.n_mat must be at least 1"
	if n_groups < 1:
		return "Materials.n_groups must be at least 1"
	var vec_size: int = n_mat * n_groups
	var mat_size: int = vec_size * n_groups
	if D.size() != vec_size:
		return "Materials.D must have n_mat * n_groups elements"
	if removal.size() != vec_size:
		return "Materials.removal must have n_mat * n_groups elements"
	if chi.size() != vec_size:
		return "Materials.chi must have n_mat * n_groups elements"
	if scatter.size() != mat_size:
		return "Materials.scatter must have n_mat * n_groups * n_groups elements"
	if nusigf.size() != vec_size and nusigf.size() != mat_size:
		return "Materials.nusigf must be n_mat*n_groups or n_mat*n_groups*n_groups elements"
	if n_groups > 1 and nusigf.size() == mat_size and not use_fission_matrix():
		return "Materials.nusigf sized as a fission matrix but chi is not all zero"
	return ""
