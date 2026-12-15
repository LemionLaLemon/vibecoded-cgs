extends RefCounted
## Phase 4 component logic (headless). No scene dependencies.


func test_annunciator_alarm_ack_clear_reset(t: Object) -> void:
	var a: AnnunciatorTileLogic = AnnunciatorTileLogic.new()
	t.check(a.state == AnnunciatorTileLogic.State.NORMAL, "tile starts normal")
	a.set_condition(true)
	t.check(a.state == AnnunciatorTileLogic.State.ALARM_FLASH and a.horn_on, "alarm flashes and horn sounds")
	a.acknowledge()
	t.check(a.state == AnnunciatorTileLogic.State.ACK_STEADY and not a.horn_on, "ack stops horn, steady light")
	a.set_condition(false)
	t.check(a.state == AnnunciatorTileLogic.State.CLEARED_SLOW_FLASH, "cleared but unacknowledged flashes slowly")
	a.acknowledge()
	t.check(a.state == AnnunciatorTileLogic.State.RETURN_TO_NORMAL, "ack after clear returns to normal path")
	a.reset()
	t.check(a.state == AnnunciatorTileLogic.State.NORMAL, "reset returns to normal")


func test_annunciator_reset_blocked_while_active(t: Object) -> void:
	var a: AnnunciatorTileLogic = AnnunciatorTileLogic.new()
	a.set_condition(true)
	a.acknowledge()
	a.reset()
	t.check(a.state == AnnunciatorTileLogic.State.ACK_STEADY, "reset ignored while condition still active")


func test_analog_meter_mapping_and_settle(t: Object) -> void:
	var m: AnalogMeterLogic = AnalogMeterLogic.new(0.0, 100.0, 1.6)
	t.check_near(m.value_to_angle(0.0), 0.0, 1e-9, "zero maps to zero angle")
	t.check_near(m.value_to_angle(100.0), 1.6, 1e-9, "full scale maps to arc")
	t.check_near(m.value_to_angle(150.0), 1.6, 1e-9, "over-range clamps at full scale")
	for _i: int in range(600):
		m.advance(50.0, 1.0 / 60.0)
	t.check_near(m.needle_angle, 0.8, 1e-3, "needle settles on target within 10 s")


func test_rotary_switch_positions(t: Object) -> void:
	var s: IndicatorSwitchLogic = IndicatorSwitchLogic.new(PackedStringArray(["CLOSE", "NOR", "OPEN"]), 1)
	t.check(s.current() == "NOR", "starts at NOR")
	t.check(s.turn_to("OPEN") and s.current() == "OPEN", "turns to OPEN")
	t.check(not s.turn_to("BOGUS"), "unknown position rejected")


func test_spring_return_switch(t: Object) -> void:
	var s: IndicatorSwitchLogic = IndicatorSwitchLogic.new(PackedStringArray(["STOP", "AUTO", "START"]), 1)
	s.spring_return_to = 1
	s.turn_to("START")
	s.release()
	t.check(s.current() == "AUTO", "spring-return switch returns to AUTO on release")


func test_lamp_colour_logic(t: Object) -> void:
	t.check(IndicatorSwitchLogic.lamp_colour(true, false) == "green", "normal on is green")
	t.check(IndicatorSwitchLogic.lamp_colour(true, true) == "red_flash", "alarm on is red flash")
	t.check(IndicatorSwitchLogic.lamp_colour(false, true) == "red_off", "alarm off is red off")


func test_player_move_and_look(t: Object) -> void:
	var v: Vector3 = PlayerLogic.move_vector(1.0, 0.0, 0.0)
	t.check_near(v.z, -PlayerLogic.WALK_SPEED, 1e-9, "forward at zero yaw moves -Z")
	var diag: Vector3 = PlayerLogic.move_vector(1.0, 1.0, 0.0)
	t.check_near(diag.length(), PlayerLogic.WALK_SPEED, 1e-6, "diagonal move is normalized")
	var lk: Vector2 = PlayerLogic.look(0.0, 0.0, 0.0, 1e6, 0.002)
	t.check_near(lk.y, deg_to_rad(-PlayerLogic.MAX_PITCH_DEG), 1e-6, "pitch clamped at limit")


func test_bookmarks_cover_named_panels(t: Object) -> void:
	for name: String in ["P601", "P602", "P603", "P800", "P835"]:
		t.check(PlayerLogic.BOOKMARKS.has(name), "bookmark for %s" % name)


func test_control_room_shell_builds_panels(t: Object) -> void:
	var room: ControlRoomShell = ControlRoomShell.new()
	room.build()
	t.check(room.get_child_count() == ControlRoomShell.PANELS.size(), "one mesh per panel")
	t.check(room.panel_ids().has("H13-P601"), "P601 present in shell")
	room.free()
