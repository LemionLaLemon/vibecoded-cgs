extends RefCounted
## Class 1E 4.16 kV bus undervoltage logic (sim/electrical/bus_logic.gd).


func test_primary_loss_transfers_after_3_5_seconds(t: Object) -> void:
	t.check(BusLogic.div12_action(0.0, 3.0, 0.0) == BusLogic.Action.NONE, "no transfer before 3.5 s")
	t.check(BusLogic.div12_action(0.0, 3.6, 0.0) == BusLogic.Action.TRANSFER_TO_BACKUP, "transfer after 3.5 s loss")


func test_second_level_degraded_voltage_after_8_seconds(t: Object) -> void:
	var v: float = BusLogic.NOMINAL_V * 0.88
	t.check(BusLogic.div12_action(v, 0.0, 7.0) == BusLogic.Action.NONE, "degraded voltage waits for 8 s")
	t.check(BusLogic.div12_action(v, 0.0, 8.5) == BusLogic.Action.DG_START_AND_SHED, "sustained degraded voltage starts DG and sheds")
	t.check(BusLogic.div12_action(BusLogic.NOMINAL_V * 0.95, 0.0, 30.0) == BusLogic.Action.NONE, "nominal voltage does not trip")


func test_div3_two_second_timer(t: Object) -> void:
	t.check(BusLogic.div3_action(0.0, 2.1) == BusLogic.Action.DIV3_TRANSFER, "Division 3 transfers after 2 s")
	t.check(BusLogic.div3_action(0.0, 1.0) == BusLogic.Action.NONE, "Division 3 waits 2 s")
