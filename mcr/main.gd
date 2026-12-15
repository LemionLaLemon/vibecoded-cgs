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
			stand = Vector3(v[0], v[1] - 1.6, v[2])
			look = Vector3(v[3], v[4], v[5])
	var headless_shot: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			headless_shot = true
	if headless_shot:
		var cam: Camera3D = Camera3D.new()
		cam.position = stand + Vector3(0.0, 1.6, 0.0)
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
		if a.begins_with("--screenshot="):
			_capture(a.trim_prefix("--screenshot="))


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
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SCREENSHOT saved: ", path)
	get_tree().quit()
