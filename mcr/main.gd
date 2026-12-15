extends Node3D
## Main scene: builds the control room shell, lights it, and places the camera at a panel bookmark.
## With --screenshot=<path> on the command line, saves one frame and quits (used for visual checks).

const ControlRoomScript: GDScript = preload("res://mcr/room/control_room.gd")


func _ready() -> void:
	var room: Node3D = ControlRoomScript.new()
	add_child(room)
	room.build()

	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-60.0, 30.0, 0.0)
	add_child(light)

	var view: String = "P602"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			view = a.trim_prefix("--view=")
	var target: Vector3 = PlayerLogic.bookmark(view)
	var headless_shot: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			headless_shot = true
	if headless_shot:
		var cam: Camera3D = Camera3D.new()
		cam.position = target + Vector3(0.0, 0.3, 2.2)
		add_child(cam)
		cam.look_at(target + Vector3(0.0, 1.0, 0.0))
		cam.current = true
		_cam = cam
	else:
		# Headed run: first-person player standing 2.2 m in front of the chosen panel bookmark.
		var player: FirstPersonPlayer = FirstPersonPlayer.new()
		player.position = Vector3(target.x, 0.0, target.z + 2.2)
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
