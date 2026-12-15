class_name BWRSyntheticXS
extends RefCounted
## SYNTHETIC two-group homogenized BWR cross sections, calibrated to FSAR §15.0 nominal
## reactivity coefficients (docs/cgs_design_data.md §8). NOT lattice-accurate: no CASMO/PHOENIX
## library was found. Use only for coefficient-level behavior until a real library is supplied.
##
## Model (infinite medium, chi = (1, 0), downscatter only):
##   Sigma_a1 = A1 (constant), Sigma_s12 = S12 (constant), Sigma_a2 = A2 * sqrt(T / T0)  [Doppler]
##   nuSigma_f1 = N1 (constant), nuSigma_f2 = N2(alpha) = N2_0 * (1 - C_F * alpha)     [void/spectrum]
##   k_inf = (N1 + N2 * S12 / Sigma_a2) / (A1 + S12)
## Calibration:
##   * Doppler: dk/dT = -(k - N1/Sr1) / (2 T0), so N1 is set by the Doppler target.
##   * Void:    dk/dalpha = -C_F * G / (1 - C_F * alpha0), G = k - N1/Sr1, so C_F is set by the void target.
##   * k_inf at the reference state is an assumption (K_REF), not from the FSAR.

## FSAR §15.0 nominal (Table 15.0-2). Doppler and void values are given in cents; the table
## marks them "(-)", so both coefficients are negative.
const ALPHA_NOMINAL: float = 0.4132           # core average void, 41.32 %
const T0_K: float = 922.0                     # fuel temperature 1200 F, in kelvin
const DOPPLER_CENTS_PER_F: float = -0.311     # FSAR 15.0 item 16 (nominal)
const VOID_CENTS_PER_PCT: float = -7.48       # FSAR 15.0 item 17 (rated value shown)

## ASSUMPTIONS (not in the FSAR)
const BETA_EFF: float = 0.0065                # effective delayed fraction, 1 cent = 0.01 beta
const K_REF: float = 1.0779                     # ASSUMPTION: k_inf at nominal, set so the radial core is critical near 20 % rod insertion (typical BWR rated rod pattern)
const D1: float = 1.30                        # cm
const D2: float = 0.40                        # cm
const A1: float = 0.010                       # fast absorption, 1/cm
const S12: float = 0.020                      # fast-to-thermal downscatter, 1/cm
const A2_REF: float = 0.080                   # thermal absorption at T0, 1/cm

const _CENT_TO_DK: float = 0.01 * BETA_EFF    # one cent of reactivity in delta-k/k


## Target derivatives (per K and per unit void fraction alpha).
static func target_dk_dT() -> float:
	return DOPPLER_CENTS_PER_F * _CENT_TO_DK * 1.8   # 1 F = 5/9 K, so per K is x 9/5


static func target_dk_dalpha() -> float:
	return VOID_CENTS_PER_PCT * _CENT_TO_DK * 100.0  # per % -> per unit alpha


static func sigma_r1() -> float:
	return A1 + S12


## Group-2 contribution to k, equal to k_inf - N1/Sr1 at the reference state.
static func kdiff() -> float:
	return -2.0 * T0_K * target_dk_dT()


static func n1() -> float:
	return (K_REF - kdiff()) * sigma_r1()


## N2 at the reference void (1 - C_F * alpha_nominal) is set so that the group-2 contribution at
## the nominal state equals kdiff(). N2_ref is the void-free value.
static func n2_ref() -> float:
	return kdiff() * sigma_r1() * A2_REF / (S12 * (1.0 - c_f() * ALPHA_NOMINAL))


## d(group-2 contribution)/d alpha at nominal = -c_f * kdiff / (1 - c_f * alpha_nominal).
## Solving that equal to target_dk_dalpha gives c_f = X / (1 + X * alpha_nominal) with X = -target / kdiff.
static func c_f() -> float:
	var x: float = -target_dk_dalpha() / kdiff()
	return x / (1.0 + x * ALPHA_NOMINAL)


## Two-group Materials for a given void fraction alpha and fuel temperature in kelvin.
static func materials(alpha: float, t_fuel_k: float) -> Materials:
	var m: Materials = Materials.new()
	m.n_mat = 1
	m.n_groups = 2
	m.D = PackedFloat64Array([D1, D2])
	m.removal = PackedFloat64Array([A1 + S12, A2_REF * sqrt(t_fuel_k / T0_K)])
	m.scatter = PackedFloat64Array([0.0, 0.0, S12, 0.0])   # scatter[g_to][g_from]: 1 -> 2 only
	m.chi = PackedFloat64Array([1.0, 0.0])
	m.nusigf = PackedFloat64Array([n1(), n2_ref() * (1.0 - c_f() * alpha)])
	m.velocity = PackedFloat64Array([1e7, 2e5])
	return m


## Analytic infinite-medium k at (alpha, T).
static func k_inf(alpha: float, t_fuel_k: float) -> float:
	var sa2: float = A2_REF * sqrt(t_fuel_k / T0_K)
	var n2: float = n2_ref() * (1.0 - c_f() * alpha)
	return (n1() + n2 * S12 / sa2) / sigma_r1()


## ASSUMPTIONS for absorber/poison terms (no numeric values found in the FSAR text).
## Each is a homogenized absorption added per unit of its state variable.
const ROD_A1: float = 0.0082       # per unit rod-in fraction, fast group. Tuned: OpenMC reduced-core total worth 23070 pcm (openlwr-bench report/nums.tex)
const ROD_A2: float = 0.0656       # per unit rod-in fraction, thermal group. Tuned with ROD_A1 (same scale 0.164)
const XE_A2: float = 0.02          # per unit normalized Xe-135 (assumed)
const SM_A2: float = 0.005         # per unit normalized Sm-149 (assumed)
const BORON_A2: float = 0.001      # per unit normalized soluble boron (assumed)


## Full state: rod_in in [0, 1] (0 = fully withdrawn), xe, sm, boron are normalized
## concentrations (0 = absent). Defaults reproduce materials(alpha, T) exactly.
static func materials_full(alpha: float, t_fuel_k: float, rod_in: float = 0.0,
		xe: float = 0.0, sm: float = 0.0, boron: float = 0.0) -> Materials:
	var m: Materials = materials(alpha, t_fuel_k)
	m.removal[0] += ROD_A1 * rod_in
	m.removal[1] += ROD_A2 * rod_in + (XE_A2 * xe + SM_A2 * sm + BORON_A2 * boron)
	return m


## Infinite-medium k for the full state, matching materials_full.
static func k_inf_full(alpha: float, t_fuel_k: float, rod_in: float = 0.0,
		xe: float = 0.0, sm: float = 0.0, boron: float = 0.0) -> float:
	var sa2: float = A2_REF * sqrt(t_fuel_k / T0_K) + ROD_A2 * rod_in \
		+ XE_A2 * xe + SM_A2 * sm + BORON_A2 * boron
	var sr1: float = sigma_r1() + ROD_A1 * rod_in
	var n2: float = n2_ref() * (1.0 - c_f() * alpha)
	return (n1() + n2 * S12 / sa2) / sr1
