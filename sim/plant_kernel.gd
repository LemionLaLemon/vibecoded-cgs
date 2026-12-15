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
const SCRAM_DELAY_S: float = 0.0       # RPS response assumed instant on relays (user instruction). The OpenMC reference used 1.0-1.2 s header-vent delay; set to 0 here.
const DT: float = 0.0005                # s, explicit step (stable for this stiffness)
const DECAY_HEAT_COEF: float = 0.066    # Way-Wigner approximation (assumption)
const DECAY_HEAT_EXP: float = -0.2

var power: float = 1.0                  # fraction of rated thermal power
var precursors: PackedFloat64Array = PackedFloat64Array()
var rod_in: float = 0.2000000           # calibrated critical insertion
var scram_time: float = -1.0            # sim time at scram start, -1 if not scrammed
var sim_time: float = 0.0
var k_ref: float = 0.0
var rpv: RpvLumped = RpvLumped.new()
var scram_reason: PackedStringArray = PackedStringArray()
var fw_fraction: float = 1.0           # feedwater flow as a fraction of steam flow (1 = balanced)
var turbine_open: bool = true          # turbine stop and control valves
var bypass_open: bool = true           # turbine bypass valves
const BYPASS_CAP_FRACTION: float = 0.227   # FSAR 15.0 Table 15.0-2 item 8: turbine bypass capacity 22.7 % NBR
const TSV_CLOSE_TIME_S: float = 0.1        # FSAR 15.2.3: turbine stop valve full stroke closure 0.1 s
const STOP_VALVE_SCRAM_FRACTION: float = 0.9   # FSAR 7.2: stop valve scram when valves are 90 % open or less
const STOP_VALVE_SCRAM_MIN_POWER: float = 0.295  # FSAR 7.2: stop valve scram bypassed below 29.5 % power
const SRV_SET_LOW_PSIG: float = 1156.0     # FSAR 15.0 Table 15.0-2 item 19: lowest relief function setpoint
const SRV_SET_FULL_PSIG: float = 1241.0    # FSAR 15.0 item 19 / item 22: safety valve setpoint at full capacity
var turbine_valve_frac: float = 1.0        # 1 = fully open, 0 = closed
var _tsv_closing: bool = false
var _trip_time: float = -1.0
var msiv_frac: float = 1.0           # main steam isolation valve position, 1 = open
var _msiv_closing: bool = false
const MSIV_CLOSE_TIME_S: float = 3.0      # FSAR 15.2.4: worst case 3 s closure
const MSIV_SCRAM_FRACTION: float = 0.85  # FSAR 15.2.4: scram at 85 % open (analysis assumption)
var pool_t_k: float = 305.0          # suppression pool temperature, K (ASSUMPTION: initial)


func _init() -> void:
	_build_void_table()
	k_ref = _k_state(1.0, rod_in)
	precursors.resize(6)
	for i: int in range(6):
		precursors[i] = BETA_GROUPS[i] / (LAMBDA_GROUPS[i] * LAMBDA_GEN) * power


## Void table: average core void from the drift-flux channel model over power, core flow and pressure
## (precomputed). Pressure grid in MPa absolute. Dome pressure drives the void collapse seen in FSAR 15.2.
const VOID_P_GRID: Array = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.2]
const VOID_F_GRID: Array = [0.4, 0.6, 0.8, 1.0]
const VOID_PRESS_GRID: Array = [6.0, 7.13, 8.0]
var _void: Array = []
var core_flow_frac: float = 1.0       # recirculation core flow as a fraction of rated (1 = 108.5 Mlb/hr)
const CORE_FLOW_RATED_MLBHR: float = 108.5


func _build_void_table() -> void:
	_void = []
	var de: float = 187.1 * 0.0254
	var area: float = PI / 4.0 * de * de
	for pf: float in VOID_P_GRID:
		var by_flow: Array = []
		for ff: float in VOID_F_GRID:
			var by_press: Array = []
			for pm: float in VOID_PRESS_GRID:
				if pf <= 0.0:
					by_press.append(0.0)
					continue
				var mflow: float = ff * CORE_FLOW_RATED_MLBHR * 1.0e6 * 0.45359237 / 3600.0
				var r: Dictionary = BoilingChannel1D.solve(pm, pf * RATED_MWT * 1.0e6, mflow, 528.5 * 2.326e3,
					150.0 * 0.0254, area, 1.13, 400)
				by_press.append(r["avg_void"])
			by_flow.append(by_press)
		_void.append(by_flow)


static func _bracket(grid: Array, x: float) -> Array:
	var i: int = 0
	while i < grid.size() - 2 and x > grid[i + 1]:
		i += 1
	var t: float = clampf((x - grid[i]) / (grid[i + 1] - grid[i]), 0.0, 1.0)
	return [i, t]


## Trilinear interpolation in (power, flow, pressure) on the precomputed void table.
func void_fraction(p: float, f: float, press_mpa: float = (1020.0 + 14.696) * 6.894757e-3) -> float:
	var bp: Array = _bracket(VOID_P_GRID, p)
	var bf: Array = _bracket(VOID_F_GRID, f)
	var bm: Array = _bracket(VOID_PRESS_GRID, press_mpa)
	var out: float = 0.0
	for dp: int in range(2):
		for df: int in range(2):
			for dm: int in range(2):
				var w: float = (bp[1] if dp == 1 else 1.0 - bp[1]) * (bf[1] if df == 1 else 1.0 - bf[1]) * (bm[1] if dm == 1 else 1.0 - bm[1])
				out += w * _void[bp[0] + dp][bf[0] + df][bm[0] + dm]
	return out


func _alpha(p: float) -> float:
	return void_fraction(p, core_flow_frac, rpv.pressure * 1.0)


func _tf(p: float) -> float:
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
	var frac: float = clampf((sim_time - scram_time - SCRAM_DELAY_S) / CrdScram.time_to_full_in(48.0), 0.0, 1.0)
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
	if _tsv_closing:
		turbine_valve_frac = maxf(0.0, turbine_valve_frac - DT / TSV_CLOSE_TIME_S)
	if _msiv_closing:
		msiv_frac = maxf(0.0, msiv_frac - DT / MSIV_CLOSE_TIME_S)
	var outflow_frac: float = power * turbine_valve_frac * msiv_frac
	if bypass_open and not turbine_open and not _msiv_closing:
		outflow_frac += minf(power, BYPASS_CAP_FRACTION)
	# Safety/relief valves: linear ramp of relief flow between the lowest setpoint and the full-capacity setpoint
	# (ASSUMPTION: full relief capacity equals rated steam flow; FSAR item 22 gives capacity as a %NBR at setpoint).
	var dome_psig: float = (rpv.pressure / PSI_TO_MPA_INV) - 14.7
	var srv_frac: float = 0.0
	if dome_psig > SRV_SET_LOW_PSIG:
		srv_frac = clampf((dome_psig - SRV_SET_LOW_PSIG) / (SRV_SET_FULL_PSIG - SRV_SET_LOW_PSIG), 0.0, 1.0)
	outflow_frac += srv_frac
	# SRV discharge goes to the suppression pool (FSAR 6.2 / ADS description): heat the pool.
	if srv_frac > 0.0:
		pool_t_k = ContainmentLumped.step_pool(pool_t_k, w_rated * srv_frac, 2770.0e3, DT)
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
	if _msiv_closing and msiv_frac <= MSIV_SCRAM_FRACTION:
		scram("MSIV_CLOSURE")
		return
	if _tsv_closing and turbine_valve_frac <= STOP_VALVE_SCRAM_FRACTION and power >= STOP_VALVE_SCRAM_MIN_POWER:
		scram("TURBINE_STOP_VALVE")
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
	_tsv_closing = true
	_trip_time = sim_time


## MSIV closure on all lines (FSAR 15.2.4): linear closure over 3 s, scram when 85 % open.
func trip_msivs() -> void:
	_msiv_closing = true


func run(seconds: float) -> void:
	var n: int = int(round(seconds / DT))
	for _i: int in range(n):
		step()
