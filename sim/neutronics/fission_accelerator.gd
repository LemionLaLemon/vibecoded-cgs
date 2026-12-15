class_name FissionAccelerator
extends RefCounted
## Aitken Delta^2 extrapolation for the implicit-fission inner iteration.
## Port of ndiffusion solver_detail.hpp FissionAccelerator. Safeguards: the convergence
## ratio must hold steady for two estimates, and the jump is capped relative to ||phi||.

const _SIGMA_MIN: float = 0.05
const _SIGMA_MAX: float = 0.9999
const _STABLE_FRAC: float = 0.05
const _STABLE_NEEDED: int = 2
const _COOLDOWN: int = 2
const _MAX_JUMP: float = 10.0

var enabled: bool = true
var last_jumped: bool = false
var _norm_prev: float = -1.0
var _sigma_prev: float = -1.0
var _stable: int = 0
var _cooldown: int = 0


func _init(on: bool = true) -> void:
	enabled = on


## Returns the (possibly extrapolated) phi. Sets last_jumped.
func accelerate(phi: PackedFloat64Array, phi_prev: PackedFloat64Array) -> PackedFloat64Array:
	last_jumped = false
	if not enabled:
		return phi
	var n: int = phi.size()
	var dn: float = 0.0
	for i: int in range(n):
		var d: float = phi[i] - phi_prev[i]
		dn += d * d
	dn = sqrt(dn)
	if dn == 0.0:
		reset()
		return phi
	var prev: float = _norm_prev
	_norm_prev = dn
	if prev <= 0.0:
		return phi
	var sigma: float = dn / prev
	var sigma_prev: float = _sigma_prev
	_sigma_prev = sigma
	if not (sigma > _SIGMA_MIN and sigma < _SIGMA_MAX):
		_stable = 0
		return phi
	if sigma_prev > 0.0 and absf(sigma - sigma_prev) < _STABLE_FRAC * (1.0 - sigma):
		_stable += 1
	else:
		_stable = 0
	if _cooldown > 0:
		_cooldown -= 1
		return phi
	if _stable < _STABLE_NEEDED:
		return phi
	var factor: float = sigma / (1.0 - sigma)
	var phi_norm: float = 0.0
	for i: int in range(n):
		phi_norm += phi[i] * phi[i]
	phi_norm = sqrt(phi_norm)
	if factor * dn > _MAX_JUMP * phi_norm:
		_stable = 0
		return phi
	var out: PackedFloat64Array = phi.duplicate()
	for i: int in range(n):
		out[i] = phi[i] + factor * (phi[i] - phi_prev[i])
	reset()
	_cooldown = _COOLDOWN
	last_jumped = true
	return out


func reset() -> void:
	_norm_prev = -1.0
	_sigma_prev = -1.0
	_stable = 0
