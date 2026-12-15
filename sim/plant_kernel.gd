class_name PlantKernel
extends RefCounted
## Fixed-step plant kernel (plan Phase 6 integration, agents.md "plant_kernel"). Links:
##   * point kinetics with six delayed-neutron groups (beta from KineticsData-style constants, FSAR-free),
##   * reactivity from the synthetic two-group library (BWRSyntheticXS.k_inf_full), relative to the IC-05 state,
##   * control rod scram travel (CrdScram) and RPS scram signals (RpsLogic),
##   * reactor vessel level and pressure (RpvLumped) with feedwater equal to steam flow.
##
## ASSUMPTIONS (not FSAR): generation time LAMBDA_GEN = 1e-3 s; void fraction varies with power as
## alpha = ALPHA_NOMINAL * sqrt(P); fuel temperature rises linearly with power; decay heat follows the
## Way-Wigner form 0.066 t^-0.2 (t in s after scram, t >= 1 s, long-operation limit). Point kinetics ignores
## spatial effects and is only a first-order transient model.

const RATED_MWT: float = 3544.0
const BETA_GROUPS: Array = [0.000215, 0.001424, 0.001274, 0.002568, 0.000748, 0.000273]
const LAMBDA_GROUPS: Array = [0.0124, 0.0305, 0.111, 0.301, 1.14, 3.01]
const LAMBDA_GEN: float = 1.0e-3
const FUEL_T_RISE_K: float = 500.0      # fuel temperature rise at rated power (assumption)
const DT: float = 0.0005                # s, explicit step (stable for this stiffness)
const DECAY_HEAT_COEF: float = 0.066    # Way-Wigner approximation (assumption)
const DECAY_HEAT_EXP: float = -0.2

var power: float = 1.0                  # fraction of rated thermal power
var precursors: PackedFloat64Array = PackedFloat64Array()
var rod_in: float = 0.1000977           # calibrated critical insertion
var scram_time: float = -1.0            # sim time at scram start, -1 if not scrammed
var sim_time: float = 0.0
var k_ref: float = 0.0
var rpv: RpvLumped = RpvLumped.new()
var scram_reason: PackedStringArray = PackedStringArray()
var fw_fraction: float = 1.0           # feedwater flow as a fraction of steam flow (1 = balanced)
var turbine_open: bool = true          # turbine stop and control valves
var bypass_open: bool = true           # turbine bypass valves
const BYPASS_CAP_FRACTION: float = 0.227   # FSAR 15.0 Table 15.0-2 item 8: turbine bypass capacity 22.7 % NBR


func _init() -> void:
	k_ref = _k_state(1.0, rod_in)
	precursors.resize(6)
	for i: int in range(6):
		precursors[i] = BETA_GROUPS[i] / (LAMBDA_GROUPS[i] * LAMBDA_GEN) * power


static func _alpha(p: float) -> float:
	return BWRSyntheticXS.ALPHA_NOMINAL * sqrt(maxf(p, 0.0))


static func _tf(p: float) -> float:
	return BWRSyntheticXS.T0_K + FUEL_T_RISE_K * (p - 1.0)


func _k_state(p: float, rod: float) -> float:
	return BWRSyntheticXS.k_inf_full(_alpha(p), _tf(p), rod, 0.5, 0.3, 0.0)


## Reactivity relative to the IC-05 steady state, as a fraction (dk/k).
func reactivity(p: float, rod: float) -> float:
	var k: float = _k_state(p, rod)
	return (k - k_ref) / k


## Rod insertion fraction as a function of scram time (0 = withdrawn to critical position, 1 = full in).
func _rod_now() -> float:
	if scram_time < 0.0:
		return rod_in
	var frac: float = clampf((sim_time - scram_time) / CrdScram.FULL_INSERTION_TIME_S, 0.0, 1.0)
	return rod_in + (1.0 - rod_in) * frac


## Advance by one kernel step DT. Feedwater equals steam flow; steam flow follows power.
func step() -> void:
	var rho: float = reactivity(power, _rod_now())
	var beta_tot: float = 0.0
	for b: float in BETA_GROUPS:
		beta_tot += b
	var src: float = 0.0
	for i: int in range(6):
		src += LAMBDA_GROUPS[i] * precursors[i]
	var dp: float = ((rho - beta_tot) / LAMBDA_GEN) * power + src
	power += dp * DT
	if power < 0.0:
		power = 0.0
	for i: int in range(6):
		var gen: float = BETA_GROUPS[i] / LAMBDA_GEN * power
		precursors[i] += (gen - LAMBDA_GROUPS[i] * precursors[i]) * DT
	var decay: float = decay_heat_fraction()
	var q: float = (power + decay) * RATED_MWT * 1.0e6
	var w_rated: float = RpvLumped.steady_steam_flow(RATED_MWT * 1.0e6, 940.0e3, rpv.pressure)
	var outflow_frac: float = 0.0
	if turbine_open:
		outflow_frac = power
	elif bypass_open:
		outflow_frac = minf(power, BYPASS_CAP_FRACTION)
	var w_out: float = w_rated * outflow_frac
	rpv.step(DT, w_rated * power * fw_fraction, w_out, q, 940.0e3)
	sim_time += DT
	_check_scram()


## Decay heat as a fraction of rated power, after scram (0 before scram).
func decay_heat_fraction() -> float:
	if scram_time < 0.0:
		return 0.0
	var t: float = maxf(sim_time - scram_time, 1.0)
	return DECAY_HEAT_COEF * pow(t, DECAY_HEAT_EXP)


func _check_scram() -> void:
	if scram_time >= 0.0:
		return
	var psig: float = (rpv.pressure / PSI_TO_MPA_INV) - 14.7
	var tr: Array = RpsLogic.active_trips(rpv.level / 0.0254, psig, false, false)
	if tr.size() > 0:
		scram(String(tr[0]))


const PSI_TO_MPA_INV: float = 6.894757e-3


func scram(reason: String) -> void:
	if scram_time < 0.0:
		scram_time = sim_time
		scram_reason.append(reason)


## Turbine trip: stop and control valves close (stop valve position scram, FSAR 15.2.3). Bypass optional.
func trip_turbine(with_bypass: bool) -> void:
	turbine_open = false
	bypass_open = with_bypass
	scram("TURBINE_STOP_VALVE")


func run(seconds: float) -> void:
	var n: int = int(round(seconds / DT))
	for _i: int in range(n):
		step()
