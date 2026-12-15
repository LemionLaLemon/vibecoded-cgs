extends RefCounted
## IF97 steam properties vs the installed `iapws` package (IAPWS97(T, P), regions 1 and 2) and its
## saturation pressure at 500 K (2.63889776 MPa).


func _check_rel(t: Object, got: float, want: float, tol: float, msg: String) -> void:
	var rel: float = absf(got - want) / maxf(absf(want), 1e-30)
	t.check(rel < tol, "%s (got %s, want %s, rel %s)" % [msg, got, want, rel])


func test_saturation_pressure(t: Object) -> void:
	_check_rel(t, SteamTables.psat_mpa(500.0), 2.63889776, 1e-7, "psat(500 K)")
	var tsat: float = SteamTables.tsat_k(SteamTables.psat_mpa(550.0))
	_check_rel(t, tsat, 550.0, 1e-9, "tsat round-trips psat")


func test_region1_subcooled_liquid(t: Object) -> void:
	var refs: Array = [
		[300.0, 3.0, 0.0010021516796866943, 115.33127302143888, 0.39229479240262577],
		[300.0, 80.0, 0.0009711808940216298, 184.1428277342547, 0.3685638523984814],
		[500.0, 3.0, 0.001202418003378339, 975.5422390972249, 2.5804191200518094],
		[450.0, 15.0, 0.001112013107201362, 756.7812543844694, 2.090650541067098],
		[550.0, 8.0, 0.0013179230048497553, 1219.3870571695556, 3.032934715262766],
		[620.0, 20.0, 0.0016307154319951025, 1621.1936687605753, 3.689019462392737],
	]
	for r: Array in refs:
		var p: Dictionary = SteamTables.region1(r[0], r[1])
		var tag: String = "R1 T=%s P=%s" % [r[0], r[1]]
		_check_rel(t, p["v"], r[2], 1e-7, tag + " v")
		_check_rel(t, p["h"], r[3], 1e-7, tag + " h")
		_check_rel(t, p["s"], r[4], 1e-7, tag + " s")


func test_region2_superheated_vapour(t: Object) -> void:
	var refs: Array = [
		[500.0, 0.1, 2.2981589998895644, 2928.5853328247294, 7.944737817669577],
		[800.0, 10.0, 0.03435719228263089, 3443.6958943774257, 6.686597114754264],
		[650.0, 3.0, 0.09534170381005527, 3178.54946058794, 6.843103914752919],
		[700.0, 15.0, 0.017259155494082735, 3078.8476570556554, 6.032217213520418],
	]
	for r: Array in refs:
		var p: Dictionary = SteamTables.region2(r[0], r[1])
		var tag: String = "R2 T=%s P=%s" % [r[0], r[1]]
		_check_rel(t, p["v"], r[2], 1e-7, tag + " v")
		_check_rel(t, p["h"], r[3], 1e-7, tag + " h")
		_check_rel(t, p["s"], r[4], 1e-7, tag + " s")
