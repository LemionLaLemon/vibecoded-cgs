extends RefCounted
## Control room layout (mcr/room/layout.json, traced from the 1981 floor plan) and the panel frames
## used to mount equipment on the Blender-built benchboards.


func test_layout_loads_and_names_horseshoe_panels(t: Object) -> void:
	var lay: Dictionary = ControlRoomShell.layout()
	t.check(not lay.is_empty(), "layout.json parses")
	var names: Array = []
	for seg: Dictionary in lay["horseshoe_px"]["segments"]:
		names.append(seg["panel"])
	for pid: String in ["H13-P601", "H13-P602", "H13-P603", "H13-P800"]:
		t.check(pid in names, "%s is a horseshoe segment" % pid)


func test_horseshoe_order_follows_floor_plan(t: Object) -> void:
	# Plan: P601 and P602 run east along the north side, P603 is the diagonal, boards A-C run south.
	var p601: Dictionary = ControlRoomShell.segment_frame(ControlRoomShell._segment("P601"))
	var p603: Dictionary = ControlRoomShell.segment_frame(ControlRoomShell._segment("P603"))
	var p800: Dictionary = ControlRoomShell.segment_frame(ControlRoomShell._segment("P800"))
	t.check((p601["u"] as Vector3).is_equal_approx(Vector3.RIGHT), "P601 runs east")
	t.check((p601["back"] as Vector3).is_equal_approx(Vector3.FORWARD), "P601 faces south (board is to the north)")
	t.check((p603["u"] as Vector3).x > 0.5 and (p603["u"] as Vector3).z > 0.5, "P603 runs south-east")
	t.check((p800["u"] as Vector3).is_equal_approx(Vector3.BACK), "Board C runs south")


func test_face_frames_point_at_the_operator(t: Object) -> void:
	var fr: Dictionary = ControlRoomShell.segment_frame(ControlRoomShell._segment("P601"))
	var back: Vector3 = fr["back"]
	var desk: Transform3D = ControlRoomShell.face_xform(fr, "desk", 1.0, 0.5)
	var vert: Transform3D = ControlRoomShell.face_xform(fr, "vertical", 1.0, 0.5)
	t.check(desk.basis.z.y > 0.9 and desk.basis.z.dot(back) < 0.0, "desk normal points up and toward the operator")
	t.check(vert.basis.z.dot(back) < -0.9, "vertical face normal points at the operator")
	t.check(vert.origin.y > 1.2 and vert.origin.y < 2.4, "vertical face mid-height is above the desk")
	t.check(desk.basis.x.is_equal_approx(fr["u"]), "component X runs along the board")


func test_every_tagged_component_is_placed(t: Object) -> void:
	var room: ControlRoomShell = ControlRoomShell.new()
	room.build()
	var found: int = 0
	for child: Node in room.get_children():
		if child is StaticBody3D and child.has_meta("tag"):
			found += 1
	t.check(found == PanelData.component_count(), "all %d tagged components have pick bodies (%d)" % [PanelData.component_count(), found])
	room.free()


func test_bookmarks_stand_inside_the_room(t: Object) -> void:
	var lay: Dictionary = ControlRoomShell.layout()
	var poly: PackedVector2Array = PackedVector2Array()
	for p: Array in lay["room_px"]:
		var w: Vector3 = ControlRoomShell.to_world(p)
		poly.append(Vector2(w.x, w.z))
	for name: String in PlayerLogic.BOOKMARKS.keys():
		var pose: Dictionary = ControlRoomShell.view_pose(PlayerLogic.BOOKMARKS[name])
		var st: Vector3 = pose["stand"]
		t.check(Geometry2D.is_point_in_polygon(Vector2(st.x, st.z), poly), "bookmark %s stands inside the room" % name)
