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
	t.check(room.panel_ids().has("H13-P601"), "P601 present in shell")
	t.check(room.get_child_count() > PanelData.component_count(), "shell has a panel body plus component blocks and labels")
	room.free()


func test_rod_matrix_counts(t: Object) -> void:
	var m: RodMatrixLogic = RodMatrixLogic.new()
	t.check(m.positions.size() == CGSConstants.CONTROL_ROD_COUNT, "185 rods")
	t.check(m.count_full_in() == CGSConstants.CONTROL_ROD_COUNT, "all rods start full in")
	m.set_position(0, RodMatrixLogic.NOTCH_MAX)
	m.set_position(1, 24)
	t.check(m.count_full_out() == 1 and m.count_full_in() == CGSConstants.CONTROL_ROD_COUNT - 2, "one rod full out, one partial, neither full in")
	t.check(not m.set_position(0, 49), "notch above 48 rejected")
	t.check(not m.set_position(999, 1), "rod index out of range rejected")


func test_tag_registry_lookup(t: Object) -> void:
	t.check(TagRegistry.known("RRC-P-1A"), "recirc pump tag known")
	t.check(TagRegistry.describe("MS-RV-2A").begins_with("MS-RV-2A:"), "description starts with tag")
	t.check(not TagRegistry.known("NOT-A-TAG"), "unknown tag not invented")


func test_switch_click_envelope(t: Object) -> void:
	var s: PackedFloat32Array = SwitchClick.clack(0.025, 180.0, 1)
	t.check(s.size() == int(0.025 * SwitchClick.SAMPLE_RATE), "click length matches duration")
	var head: float = 0.0
	var tail: float = 0.0
	for i: int in range(50):
		head = maxf(head, absf(s[i]))
	for i: int in range(s.size() - 50, s.size()):
		tail = maxf(tail, absf(s[i]))
	t.check(tail < head * 0.1, "click decays to near silence")


func test_hover_tooltip_format(t: Object) -> void:
	var tip: String = HoverInspect.tooltip("MS-RV-2A", 1091.0, "psig")
	t.check(tip.begins_with("MS-RV-2A:"), "tooltip starts with tag")
	t.check(tip.ends_with("1091.00 psig"), "tooltip shows value with unit")


func test_camera_focus_endpoints(t: Object) -> void:
	var a: Vector3 = Vector3.ZERO
	var b: Vector3 = Vector3(2, 0, 4)
	t.check(CameraFocus.lerp_position(a, b, 0.0).is_equal_approx(a), "focus starts at origin")
	t.check(CameraFocus.lerp_position(a, b, 1.0).is_equal_approx(b), "focus ends on target")
	var mid: Vector3 = CameraFocus.lerp_position(a, b, 0.5)
	t.check(mid.is_equal_approx(b * 0.5), "smoothstep is symmetric at midpoint")


func test_recorder_ring_buffer(t: Object) -> void:
	var r: RecorderLogic = RecorderLogic.new(3)
	for v: float in [1.0, 2.0, 3.0, 4.0]:
		r.push(v)
	t.check(r.length() == 3, "buffer holds at most capacity")
	t.check_near(r.latest(), 4.0, 1e-9, "latest is the most recent sample")


func test_unassigned_groups_placed_but_not_counted_as_panels(t: Object) -> void:
	var room: ControlRoomShell = ControlRoomShell.new()
	room.build()
	for pid: String in room.panel_ids():
		t.check(pid.begins_with("H13-P"), "panel_ids lists only H13 panels (%s)" % pid)
	t.check(room.find_child("UNASSIGNED_TURBINE_BOP", true, false) != null, "turbine/BOP group has a body in the shell")
	room.free()


func test_short_tag_truncates_long_tags(t: Object) -> void:
	t.check(ControlRoomShell.short_tag("BUS SM-7", 14) == "BUS SM-7", "short tag unchanged")
	var s: String = ControlRoomShell.short_tag("REACTOR BUILDING EQUIPMENT DRAIN SUMP FLOW", 14)
	t.check(s.length() == 14 and s.ends_with("~"), "long tag truncated to 14 characters with a marker")


func test_components_carry_hover_metadata(t: Object) -> void:
	var room: ControlRoomShell = ControlRoomShell.new()
	room.build()
	var found: int = 0
	for child: Node in room.find_children("*", "StaticBody3D", true, false):
		if child.has_meta("tag"):
			found += 1
	t.check(found >= 50, "many components are pickable (%d)" % found)
	room.free()


func test_click_player_builds_samples(t: Object) -> void:
	var p: SwitchClickPlayer = SwitchClickPlayer.new()
	p._ready()
	t.check(p.sample_count() == int(0.025 * SwitchClick.SAMPLE_RATE), "click player holds the generated click")
	p.free()
