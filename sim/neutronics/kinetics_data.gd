class_name KineticsData
extends RefCounted
## Delayed-neutron precursor data for the time-dependent solvers. Port of ndiffusion
## DelayedNeutronData (types.hpp, MIT, Ben Whewell). n_precursor == 0 disables delayed neutrons.
##   lambda:      [I]          decay constants (1/s)
##   beta:        [M * I]      delayed fractions per material
##   chi_delayed: [M * I * G]  delayed fission spectrum (each (m,i) row sums to 1)
##   chi_prompt:  [M * G]      optional explicit prompt spectrum; empty = derive from Materials.chi

var n_precursor: int = 0
var lambda: PackedFloat64Array = PackedFloat64Array()
var beta: PackedFloat64Array = PackedFloat64Array()
var chi_delayed: PackedFloat64Array = PackedFloat64Array()
var chi_prompt: PackedFloat64Array = PackedFloat64Array()


func empty() -> bool:
	return n_precursor == 0


func lam(i: int) -> float:
	return lambda[i]


func bet(m: int, i: int) -> float:
	return beta[m * n_precursor + i]


func chi_d(m: int, i: int, g: int, n_groups: int) -> float:
	return chi_delayed[(m * n_precursor + i) * n_groups + g]


func beta_total(m: int) -> float:
	var b: float = 0.0
	for i: int in range(n_precursor):
		b += bet(m, i)
	return b


## Returns "" when valid, otherwise a message. Mirrors ndiffusion validate_delayed.
func validation_error(mats: Materials) -> String:
	if empty():
		if not lambda.is_empty() or not beta.is_empty() or not chi_delayed.is_empty():
			return "KineticsData.n_precursor is 0 but lambda/beta/chi_delayed are not empty"
		return ""
	var I: int = n_precursor
	var M: int = mats.n_mat
	var G: int = mats.n_groups
	if lambda.size() != I:
		return "KineticsData.lambda must have n_precursor elements"
	if beta.size() != M * I:
		return "KineticsData.beta must have n_mat * n_precursor elements"
	if chi_delayed.size() != M * I * G:
		return "KineticsData.chi_delayed must have n_mat * n_precursor * n_groups elements"
	if not chi_prompt.is_empty() and chi_prompt.size() != M * G:
		return "KineticsData.chi_prompt must have n_mat * n_groups elements or be empty"
	for i: int in range(I):
		if not (lam(i) > 0.0):
			return "KineticsData.lambda entries must be positive"
	for m: int in range(M):
		for i: int in range(I):
			if bet(m, i) < 0.0:
				return "KineticsData.beta entries must not be negative"
		var b: float = beta_total(m)
		if b >= 1.0:
			return "KineticsData.beta sums to %s for material %d; must be below 1" % [b, m]
	for m: int in range(M):
		for i: int in range(I):
			var s: float = 0.0
			for g: int in range(G):
				s += chi_d(m, i, g, G)
			if absf(s - 1.0) > 1e-6:
				return "KineticsData.chi_delayed for material %d, group %d sums to %s, must be 1" % [m, i, s]
	if not mats.use_fission_matrix() and chi_prompt.is_empty():
		for m: int in range(M):
			for g: int in range(G):
				if DelayedNeutronKinetics.prompt_chi(mats, self, m, g) < -1e-12:
					return "delayed spectrum exceeds the total fission spectrum in material %d, group %d" % [m, g]
	return ""
