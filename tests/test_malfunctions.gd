extends RefCounted
## Malfunction scheduler (sim/malfunctions/malfunction_trigger.gd).


func test_unknown_event_rejected(t: Object) -> void:
	var m: MalfunctionTrigger = MalfunctionTrigger.new()
	t.check(not m.schedule("NOT-AN-EVENT", 10.0), "unknown event not scheduled")
	t.check(m.pending() == 0, "queue stays empty")


func test_events_fire_in_time_order(t: Object) -> void:
	var m: MalfunctionTrigger = MalfunctionTrigger.new()
	m.schedule("LOFW", 60.0)
	m.schedule("TT-BYPASS", 30.0)
	t.check(m.advance(20.0).is_empty(), "nothing fires before its time")
	var first: PackedStringArray = m.advance(40.0)
	t.check(first.size() == 1 and first[0] == "TT-BYPASS", "earliest event fires first")
	var second: PackedStringArray = m.advance(100.0)
	t.check(second.size() == 1 and second[0] == "LOFW", "later event fires afterwards")
	t.check(m.pending() == 0, "queue empty after both fired")


func test_cancel_all(t: Object) -> void:
	var m: MalfunctionTrigger = MalfunctionTrigger.new()
	m.schedule("MSIV", 5.0)
	m.cancel_all()
	t.check(m.advance(10.0).is_empty(), "cancelled events do not fire")
