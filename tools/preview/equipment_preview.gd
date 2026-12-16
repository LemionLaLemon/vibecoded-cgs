extends SceneTree
## Renders one equipment scene on a panel-coloured backdrop for comparison with the reference photos.
## xvfb-run -a godot --path . --rendering-method gl_compatibility -s tools/preview/equipment_preview.gd \
##     -- --scene=res://mcr/equipment/<name>/<name>.tscn --out=/path/shot.png [--dist=0.35] [--yaw=deg] [--elev=deg] [--tz=m] [--fov=deg] [--set=prop:value,...]

var _out: String = ""
var _frames: int = 0


func _initialize() -> void:
	var scene_path: String = ""
	var dist: float = 0.35
	var sets: PackedStringArray = PackedStringArray()
	var yaw: float = 0.0
	var elev: float = 0.0
	var tz: float = 0.0
	var fov: float = 35.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			scene_path = a.trim_prefix("--scene=")
		elif a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--dist="):
			dist = float(a.trim_prefix("--dist="))
		elif a.begins_with("--yaw="):
			yaw = float(a.trim_prefix("--yaw="))
		elif a.begins_with("--elev="):
			elev = float(a.trim_prefix("--elev="))
		elif a.begins_with("--tz="):
			tz = float(a.trim_prefix("--tz="))
		elif a.begins_with("--fov="):
			fov = float(a.trim_prefix("--fov="))
		elif a.begins_with("--set="):
			sets = a.trim_prefix("--set=").split(";")
	var world: Node3D = Node3D.new()
	root.add_child.call_deferred(world)
	var panel: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(2.0, 2.0, 0.02)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color("8cc6cb")
	pm.material = mat
	panel.mesh = pm
	panel.position = Vector3(0, 0, -0.01)
	world.add_child(panel)
	var eq: Node3D = (load(scene_path) as PackedScene).instantiate()
	for s: String in sets:
		var kv: PackedStringArray = s.split(":", true, 1)
		if kv.size() == 2:
			eq.set(kv[0], str_to_var(kv[1]))
	world.add_child(eq)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.7, 0.72, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.ssao_enabled = true
	env.ssao_radius = 0.05
	env.ssao_intensity = 1.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var l: DirectionalLight3D = DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 20, 0)
	l.light_energy = 1.1
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 3.0
	l.shadow_blur = 1.5
	world.add_child(l)
	var cam: Camera3D = Camera3D.new()
	cam.fov = fov
	# yaw swings the camera round the panel normal's vertical; elev tilts it down towards -Y (an operator
	# looking across a desk from its front edge). tz raises the look-at point off the panel.
	var dir: Vector3 = Vector3(sin(deg_to_rad(yaw)), 0.0, cos(deg_to_rad(yaw))).rotated(Vector3.RIGHT, deg_to_rad(elev))
	var target: Vector3 = Vector3(0, 0, tz)
	cam.position = target + dir * dist
	cam.look_at_from_position(cam.position, target, Vector3.BACK if elev > 60.0 else Vector3.UP)
	world.add_child(cam)
	cam.current = true


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 8:
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_png(_out)
		print("PREVIEW saved ", _out)
		return true
	return false
