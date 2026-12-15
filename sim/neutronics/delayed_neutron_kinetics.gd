class_name DelayedNeutronKinetics
extends RefCounted
## Delayed-neutron kinetics helpers for the theta-weighted time solvers.
## Port of ndiffusion solver_detail.hpp (MIT, Ben Whewell). Flux layout is internal
## [g * stride + cell]; precursors are [cell * I + i]; production is [cell].


static func production_xs(mats: Materials, m: int, g_from: int) -> float:
	if not mats.use_fission_matrix():
		return mats.nu_sigf(m, g_from)
	var s: float = 0.0
	for g: int in range(mats.n_groups):
		s += mats.nu_sigf_mat(m, g, g_from)
	return s


static func prompt_chi(mats: Materials, kin: KineticsData, m: int, g: int) -> float:
	var G: int = mats.n_groups
	if not kin.chi_prompt.is_empty():
		return kin.chi_prompt[m * G + g]
	var beta: float = kin.beta_total(m)
	var delayed_part: float = 0.0
	for i: int in range(kin.n_precursor):
		delayed_part += kin.bet(m, i) * kin.chi_d(m, i, g, G)
	return (mats.chi[m * G + g] - delayed_part) / (1.0 - beta)


## Effective fission data for a step of length dt (delayed neutrons emitted within the
## step are weighted by lam*dt / (1 + lam*dt)). dt = 0 gives the prompt spectrum.
static func build_chi_effective(mats: Materials, kin: KineticsData, dt: float) -> Materials:
	var eff: Materials = mats.copy()
	if kin.empty():
		return eff
	var I: int = kin.n_precursor
	var G: int = mats.n_groups

	if not mats.use_fission_matrix():
		for m: int in range(mats.n_mat):
			var beta: float = kin.beta_total(m)
			for g: int in range(G):
				var c: float = (1.0 - beta) * prompt_chi(mats, kin, m, g)
				for i: int in range(I):
					var lam: float = kin.lam(i)
					c += kin.chi_d(m, i, g, G) * kin.bet(m, i) * (lam * dt / (1.0 + lam * dt))
				eff.chi[m * G + g] = c
		return eff

	for m: int in range(mats.n_mat):
		for gf: int in range(G):
			var prod: float = production_xs(mats, m, gf)
			for gt: int in range(G):
				var delayed_share: float = 0.0
				var delayed_now: float = 0.0
				for i: int in range(I):
					var w: float = kin.bet(m, i) * kin.chi_d(m, i, gt, G) * prod
					var lam: float = kin.lam(i)
					delayed_share += w
					delayed_now += w * (lam * dt / (1.0 + lam * dt))
				var f: float = mats.nu_sigf_mat(m, gt, gf)
				eff.nusigf[(m * G + gt) * G + gf] = f - delayed_share + delayed_now
	return eff


static func accumulate_production(mats: Materials, medium: PackedInt32Array,
		groups: int, cells: int, stride: int, phi: PackedFloat64Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(cells)
	var prod: PackedFloat64Array = PackedFloat64Array()
	prod.resize(mats.n_mat * groups)
	for m: int in range(mats.n_mat):
		for g: int in range(groups):
			prod[m * groups + g] = production_xs(mats, m, g)
	for c: int in range(cells):
		var mat: int = medium[c]
		var f: float = 0.0
		for gp: int in range(groups):
			f += prod[mat * groups + gp] * phi[gp * stride + c]
		out[c] = f
	return out


## Delayed source over the step, [g * stride + cell]. Layout and grouping follow ndiffusion
## exactly so that theta = 1 reproduces backward Euler.
static func accumulate_delayed_source(kin: KineticsData, medium: PackedInt32Array,
		groups: int, cells: int, stride: int, dt: float, theta: float,
		precursors: PackedFloat64Array, production_old: PackedFloat64Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(groups * stride)
	out.fill(0.0)
	if kin.empty():
		return out
	var I: int = kin.n_precursor
	var ex: float = 1.0 - theta
	var ratio: float = ex / theta
	for c: int in range(cells):
		var mat: int = medium[c]
		var f_old: float = production_old[c] if ex > 0.0 else 0.0
		for g: int in range(groups):
			var q: float = 0.0
			for i: int in range(I):
				var lam: float = kin.lam(i)
				var C: float = precursors[c * I + i]
				var emit: float = kin.chi_d(mat, i, g, groups) * lam
				q += emit * (C * (1.0 - ex * lam * dt) + ex * dt * kin.bet(mat, i) * f_old) \
					/ (1.0 + theta * lam * dt)
				if ex > 0.0:
					q += emit * ratio * C
			out[g * stride + c] = q
	return out


## Adds theta-weighted external source to `out` ([g * stride + cell]). q_new and q_old are
## public [cell * G + g] arrays; either may be empty.
static func add_step_source(q_new: PackedFloat64Array, q_old: PackedFloat64Array,
		groups: int, cells: int, stride: int, theta: float,
		out: PackedFloat64Array) -> PackedFloat64Array:
	var ratio: float = (1.0 - theta) / theta
	var use_old: bool = not q_old.is_empty() and ratio > 0.0
	if q_new.is_empty() and not use_old:
		return out
	for c: int in range(cells):
		for g: int in range(groups):
			var q: float = 0.0 if q_new.is_empty() else q_new[c * groups + g]
			if use_old:
				q += ratio * q_old[c * groups + g]
			out[g * stride + c] += q
	return out


static func update_precursors(kin: KineticsData, medium: PackedInt32Array, cells: int,
		dt: float, theta: float, production: PackedFloat64Array,
		production_old: PackedFloat64Array, precursors: PackedFloat64Array) -> PackedFloat64Array:
	if kin.empty():
		return precursors
	var I: int = kin.n_precursor
	var ex: float = 1.0 - theta
	var out: PackedFloat64Array = precursors.duplicate()
	for c: int in range(cells):
		var mat: int = medium[c]
		var f_new: float = production[c]
		var f_old: float = production_old[c] if ex > 0.0 else 0.0
		var f_avg: float = theta * f_new + ex * f_old
		for i: int in range(I):
			var lam: float = kin.lam(i)
			out[c * I + i] = (precursors[c * I + i] * (1.0 - ex * lam * dt) + dt * kin.bet(mat, i) * f_avg) \
				/ (1.0 + theta * lam * dt)
	return out


static func equilibrium_precursors(kin: KineticsData, medium: PackedInt32Array, cells: int,
		production: PackedFloat64Array) -> PackedFloat64Array:
	var I: int = kin.n_precursor
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(cells * (I if I > 0 else 0))
	out.fill(0.0)
	if kin.empty():
		return out
	for c: int in range(cells):
		var mat: int = medium[c]
		for i: int in range(I):
			out[c * I + i] = kin.bet(mat, i) * production[c] / kin.lam(i)
	return out
