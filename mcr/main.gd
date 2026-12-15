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

	var cam: Camera3D = Camera3D.new()
	cam.position = PlayerLogic.bookmark("P602") + Vector3(0.0, 0.0, 3.0)
	add_child(cam)
	cam.look_at(PlayerLogic.bookmark("P602") + Vector3(0.0, 1.0, 0.0))
	cam.current = true

	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			_capture(a.trim_prefix("--screenshot="))


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SCREENSHOT saved: ", path)
	get_tree().quit()
