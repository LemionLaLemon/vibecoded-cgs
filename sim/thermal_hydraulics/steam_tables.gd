class_name SteamTables
extends RefCounted
## IAPWS-IF97 water and steam properties: saturation line (region 4) and the forward equations of
## region 1 (subcooled liquid) and region 2 (superheated vapour). Coefficients are in
## steam_tables_data.gd, generated from the installed `iapws` package. Units: T in K, P in MPa,
## v in m^3/kg, h in kJ/kg, s in kJ/(kg K). Verified against `iapws` in tests/test_steam.gd.
##
## Not implemented: region 3 (near-critical, needs backward equations), backward (h, s) inputs.

const R_SPEC: float = 0.461526        # kJ/(kg K), IF97 specific gas constant
const TC: float = 647.096             # K
const PC: float = 22.064              # MPa
const P_MIN: float = 0.000611212677444

const _PSAT_N: Array = [0.0, 0.11670521452767e4, -0.72421316703206e6, -0.17073846940092e2,
	0.12020824702470e5, -0.32325550322333e7, 0.14915108613530e2, -0.48232657361591e4,
	0.40511340542057e6, -0.23855557567849, 0.65017534844798e3]


## Saturation pressure (MPa) at temperature T (K), valid for 273.15 <= T <= Tc.
static func psat_mpa(t: float) -> float:
	var n: Array = _PSAT_N
	var tita: float = t + n[9] / (t - n[10])
	var a: float = tita * tita + n[1] * tita + n[2]
	var b: float = n[3] * tita * tita + n[4] * tita + n[5]
	var c: float = n[6] * tita * tita + n[7] * tita + n[8]
	var x: float = 2.0 * c / (-b + sqrt(b * b - 4.0 * a * c))
	return x * x * x * x


## Saturation temperature (K) at pressure P (MPa), by bisection on psat_mpa (monotone).
static func tsat_k(p_mpa: float) -> float:
	var lo: float = 273.15
	var hi: float = TC
	for _i: int in range(200):
		var mid: float = 0.5 * (lo + hi)
		if psat_mpa(mid) < p_mpa:
			lo = mid
		else:
			hi = mid
	return 0.5 * (lo + hi)


static func _ipow(x: float, n: int) -> float:
	return pow(x, float(n))


## Region 1 (subcooled liquid). Returns {v, h, s}.
static func region1(t: float, p: float) -> Dictionary:
	var pp: float = maxf(p, P_MIN)
	var tr: float = 1386.0 / t
	var pr: float = pp / 16.53
	var a: float = 7.1 - pr
	var b: float = tr - 1.222
	var g: float = 0.0
	var gp: float = 0.0
	var gpp: float = 0.0
	var gt: float = 0.0
	var gtt: float = 0.0
	var gpt: float = 0.0
	for k: int in range(SteamTablesData.R1_N.size()):
		var n: float = SteamTablesData.R1_N[k]
		var li: int = SteamTablesData.R1_LI[k]
		var lj: int = SteamTablesData.R1_LJ[k]
		var ai: float = _ipow(a, li)
		var bj: float = _ipow(b, lj)
		g += n * ai * bj
		if li != 0:
			gp -= n * li * _ipow(a, li - 1) * bj
			gpt -= n * li * lj * _ipow(a, li - 1) * _ipow(b, lj - 1) if lj != 0 else 0.0
		if li != 0 and li != 1:
			gpp += n * li * (li - 1) * _ipow(a, li - 2) * bj
		if lj != 0:
			gt += n * lj * ai * _ipow(b, lj - 1)
		if lj != 0 and lj != 1:
			gtt += n * lj * (lj - 1) * ai * _ipow(b, lj - 2)
	return {"v": pr * gp * R_SPEC * t / pp / 1000.0,
		"h": tr * gt * R_SPEC * t,
		"s": R_SPEC * (tr * gt - g)}


## Region 2 (superheated vapour). Returns {v, h, s}.
static func region2(t: float, p: float) -> Dictionary:
	var pp: float = maxf(p, P_MIN)
	var tr: float = 540.0 / t
	var pr: float = pp
	# Ideal-gas part.
	var go: float = log(pr)
	var got: float = 0.0
	var gop: float = 1.0 / pr
	for k: int in range(SteamTablesData.R2_CP0_NO.size()):
		var no: float = SteamTablesData.R2_CP0_NO[k]
		var jo: int = SteamTablesData.R2_CP0_JO[k]
		go += no * _ipow(tr, jo)
		got += no * jo * _ipow(tr, jo - 1)
	# Residual part.
	var gr: float = 0.0
	var grp: float = 0.0
	var grt: float = 0.0
	var tm: float = tr - 0.5
	for k: int in range(SteamTablesData.R2_N.size()):
		var n: float = SteamTablesData.R2_N[k]
		var li: int = SteamTablesData.R2_LI[k]
		var lj: int = SteamTablesData.R2_LJ[k]
		var pi: float = _ipow(pr, li)
		var tj: float = _ipow(tm, lj)
		gr += n * pi * tj
		if li != 0:
			grp += n * li * _ipow(pr, li - 1) * tj
		if lj != 0:
			grt += n * lj * pi * _ipow(tm, lj - 1)
	return {"v": pr * (gop + grp) * R_SPEC * t / pp / 1000.0,
		"h": tr * (got + grt) * R_SPEC * t,
		"s": R_SPEC * (tr * (got + grt) - (go + gr))}
