extends RefCounted
## Lumped containment (sim/safety/containment_lumped.gd): FSAR volumes and energy behaviour.


func test_fsar_volumes(t: Object) -> void:
	t.check_near(ContainmentLumped.DRYWELL_VOLUME_M3, 5678.0, 5.0, "drywell free volume 200,540 ft3")
	t.check_near(ContainmentLumped.POOL_AREA_M2, 536.0, 1.0, "pool cross-section 5,770 ft2")


func test_pool_heats_with_steam_and_no_steam_is_static(t: Object) -> void:
	var t0: float = 300.0
	t.check_near(ContainmentLumped.step_pool(t0, 0.0, 2700.0e3, 10.0), t0, 1e-12, "no steam, no change")
	var t1: float = ContainmentLumped.step_pool(t0, 100.0, 2700.0e3, 10.0)
	t.check(t1 > t0, "condensing steam heats the pool")


func test_drywell_pressure_follows_pool_saturation(t: Object) -> void:
	var p: float = ContainmentLumped.drywell_pressure_mpa(373.15)
	t.check_near(p, 0.1013, 2e-3, "pool at 100 C gives about atmospheric saturation pressure")
