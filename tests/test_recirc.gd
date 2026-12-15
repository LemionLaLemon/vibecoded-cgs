extends RefCounted
## Recirculation model checks (sim/thermal_hydraulics/recirc_model.gd).


func test_rated_core_flow_reached_at_full_speed(t: Object) -> void:
	t.check_near(RecircModel.core_flow_mlbhr(1.0), RecircModel.CORE_FLOW_RATED_MLBHR, 1e-9, "full speed gives FSAR rated core flow")


func test_flow_monotone_in_speed(t: Object) -> void:
	var a: float = RecircModel.core_flow_mlbhr(0.3)
	var b: float = RecircModel.core_flow_mlbhr(0.6)
	t.check(b > a, "core flow rises with pump speed")
	t.check(RecircModel.core_flow_mlbhr(0.0) > 0.0, "natural circulation keeps flow positive at zero speed")


func test_drive_flow_units_match_meter_scale(t: Object) -> void:
	# Photo: total drive flow meter scale 0-110 (x 1000 gpm). Rated reading should be in the 50-75 range.
	var gpm_k: float = RecircModel.to_gpm(RecircModel.drive_flow_rated_mlbhr()) / 1000.0
	t.check(gpm_k > 50.0 and gpm_k < 75.0, "rated total drive flow %s x1000 gpm is on the 0-110 meter" % gpm_k)


func test_speed_inverts_flow(t: Object) -> void:
	var s: float = RecircModel.speed_for_core_flow(80.0)
	t.check_near(RecircModel.core_flow_mlbhr(s), 80.0, 1e-6, "speed for a target core flow round-trips")
