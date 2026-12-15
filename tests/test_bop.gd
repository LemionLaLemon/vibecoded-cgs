extends RefCounted
## Balance-of-plant checks (sim/bop/bop_balance.gd).


func test_gross_efficiency_is_physical(t: Object) -> void:
	var eff: float = BopBalance.gross_efficiency()
	t.check(eff > 0.30 and eff < 0.38, "gross efficiency %s is in the BWR range" % eff)


func test_condensate_pump_capacity(t: Object) -> void:
	t.check_near(BopBalance.pump_flow_fraction(3, BopBalance.CONDENSATE_PUMPS), 1.0, 1e-12, "three pumps give full flow")
	t.check_near(BopBalance.pump_flow_fraction(2, BopBalance.CONDENSATE_PUMPS), 2.0 / 3.0, 1e-12, "two pumps give two-thirds flow")
	t.check_near(BopBalance.pump_flow_fraction(4, BopBalance.CONDENSATE_PUMPS), 1.0, 1e-12, "running count clamped to installed pumps")
