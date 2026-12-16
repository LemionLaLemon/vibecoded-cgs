extends Node3D
## Main scene: builds the control room shell, lights it, and places the camera at a panel bookmark.
## With --screenshot=<path> on the command line, saves one frame and quits (used for visual checks).

const ControlRoomScript: GDScript = preload("res://mcr/room/control_room.gd")


func _ready() -> void:
	var room: Node3D = ControlRoomScript.new()
	add_child(room)   # builds itself in _ready (room model, lighting, panels)

	var view: String = "P602"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			view = a.trim_prefix("--view=")
	var pose: Dictionary = ControlRoomShell.view_pose(PlayerLogic.BOOKMARKS.get(view, view))
	var stand: Vector3 = pose["stand"]
	var look: Vector3 = pose["look"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--cam="):
			# debug camera for screenshots: --cam=x,y,z,look_x,look_y,look_z (camera height is y)
			var v: PackedFloat64Array = a.trim_prefix("--cam=").split_floats(",")
			stand = Vector3(v[0], v[1] - FirstPersonPlayer.EYE_HEIGHT, v[2])
			look = Vector3(v[3], v[4], v[5])
	var headless_shot: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			headless_shot = true
	var panel_cam: PackedFloat64Array = PackedFloat64Array()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--p603cam="):
			# photo-match camera in P603 vertical-face coordinates (origin CRT centre):
			# x, h, out, fwd x/y/z, up x/y/z, vertical fov (see docs/cgs_design_data.md section 40)
			panel_cam = a.trim_prefix("--p603cam=").split_floats(",")
	var local_cam: PackedFloat64Array = PackedFloat64Array()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--p603local="):
			# photo-match camera in P603 scene coordinates: pos x/y/z, fwd x/y/z, up x/y/z, vertical fov
			local_cam = a.trim_prefix("--p603local=").split_floats(",")
	if headless_shot and local_cam.size() == 10:
		var p603l: Node3D = room.find_child("H13_P603", true, false)
		var gl: Transform3D = p603l.global_transform if p603l.is_inside_tree() else p603l.transform
		var pl: Vector3 = Vector3(local_cam[0], local_cam[1], local_cam[2])
		var cam: Camera3D = Camera3D.new()
		cam.fov = local_cam[9]
		add_child(cam)
		cam.look_at_from_position(gl * pl, gl * (pl + Vector3(local_cam[3], local_cam[4], local_cam[5])), gl.basis * Vector3(local_cam[6], local_cam[7], local_cam[8]))
		cam.current = true
		_cam = cam
	elif headless_shot and panel_cam.size() == 10:
		var p603: Node3D = room.find_child("H13_P603", true, false)
		var crt_h: float = 0.396
		var o: Transform3D = PanelP603.vert_xf(panel_cam[0], crt_h + panel_cam[1])
		var pos_l: Vector3 = o.origin + o.basis.z * panel_cam[2]
		var fwd_l: Vector3 = o.basis * Vector3(panel_cam[3], panel_cam[4], panel_cam[5])
		var up_l: Vector3 = o.basis * Vector3(panel_cam[6], panel_cam[7], panel_cam[8])
		var g: Transform3D = p603.global_transform if p603.is_inside_tree() else p603.transform
		var cam: Camera3D = Camera3D.new()
		cam.fov = panel_cam[9]
		add_child(cam)
		cam.look_at_from_position(g * pos_l, g * (pos_l + fwd_l), g.basis * up_l)
		cam.current = true
		_cam = cam
	elif headless_shot:
		var cam: Camera3D = Camera3D.new()
		cam.position = stand + Vector3(0.0, float(pose.get("eye", FirstPersonPlayer.EYE_HEIGHT)), 0.0)
		add_child(cam)
		cam.look_at(look)
		cam.current = true
		_cam = cam
	else:
		# Headed run: first-person player standing in front of the chosen panel, facing it.
		var player: FirstPersonPlayer = FirstPersonPlayer.new()
		player.position = Vector3(stand.x, 0.05, stand.z)
		var d: Vector3 = look - stand
		player.rotation.y = atan2(-d.x, -d.z)
		add_child(player)
		_cam = player.cam
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_tip = Label.new()
	_tip.visible = false
	layer.add_child(_tip)

	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--figure="):
			_add_scale_figure(a.trim_prefix("--figure="))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			_capture(a.trim_prefix("--screenshot="))


## Debug: a 1.78 m grey figure standing at a board's desk edge, for checking scale against the photos.
## --figure=P603 or --figure=P603:0.3 (fraction along the board).
func _add_scale_figure(spec: String) -> void:
	var parts: PackedStringArray = spec.split(":")
	var seg: Dictionary = ControlRoomShell._segment(parts[0])
	if seg.is_empty():
		return
	var fr: Dictionary = ControlRoomShell.segment_frame(seg)
	var t: float = float(parts[1]) if parts.size() > 1 else 0.5
	var at: Vector3 = fr["a"] + fr["u"] * fr["length"] * t - fr["back"] * 0.30
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.32, 0.30)
	var fig: Node3D = Node3D.new()
	fig.position = at
	fig.look_at_from_position(at, at + fr["back"], Vector3.UP)
	add_child(fig)
	var pieces: Array = [
		[CapsuleMesh, Vector3(0.0, 0.45, 0.0), 0.09, 0.90, Vector3(-0.10, 0, 0)],    # legs
		[CapsuleMesh, Vector3(0.0, 0.45, 0.0), 0.09, 0.90, Vector3(0.10, 0, 0)],
		[CapsuleMesh, Vector3(0.0, 1.22, 0.0), 0.19, 0.62, Vector3.ZERO],             # torso
		[SphereMesh, Vector3(0.0, 1.665, 0.0), 0.115, 0.23, Vector3.ZERO],            # head, top at 1.78 m
	]
	for pc: Array in pieces:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var m: PrimitiveMesh = CapsuleMesh.new() if pc[0] == CapsuleMesh else SphereMesh.new()
		if m is CapsuleMesh:
			(m as CapsuleMesh).radius = pc[2]
			(m as CapsuleMesh).height = pc[3]
		else:
			(m as SphereMesh).radius = pc[2]
			(m as SphereMesh).height = pc[3]
		m.material = mat
		mi.mesh = m
		mi.position = (pc[1] as Vector3) + (pc[4] as Vector3)
		fig.add_child(mi)


var _tip: Label = null
var _cam: Camera3D = null


func _process(_delta: float) -> void:
	if _cam == null or _tip == null:
		return
	var pos: Vector2 = get_viewport().get_mouse_position()
	var hit: Dictionary = HoverPicker.pick(_cam, pos)
	if hit.is_empty():
		_tip.visible = false
	else:
		_tip.text = TagRegistry.describe(hit["tag"]) + "\n[" + hit["panel"] + "]"
		_tip.position = pos + Vector2(14.0, 14.0)
		_tip.visible = true


func _capture(path: String) -> void:
	# Render the shot through a fixed 1600 x 1200 offscreen viewport so the image size and aspect do
	# not depend on the window (needed for photo-match overlays).
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(1600, 1200)
	vp.world_3d = get_viewport().world_3d
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam: Camera3D = Camera3D.new()
	cam.fov = _cam.fov
	vp.add_child(cam)
	cam.global_transform = _cam.global_transform
	cam.current = true
	for i: int in range(3):
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.save_png(path)
	print("SCREENSHOT saved: ", path)
	get_tree().quit()
