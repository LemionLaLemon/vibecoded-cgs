class_name FirstPersonPlayer
extends CharacterBody3D
## First-person walk and look for the control room. Movement and mouse look follow the Terra Generating
## Station player controller (terra-generating-station/player.gd), adapted to this project.
## WASD moves, mouse looks while the cursor is captured, Escape releases or recaptures the cursor.
## Panels are interacted with through the hover picker in main.gd.

const EYE_HEIGHT: float = 1.65   # eye of a 1.78 m operator (the man at the desk in the CGS photos)
const MOUSE_SENS: float = 0.003
const GRAVITY: float = 9.8

@export var speed: float = PlayerLogic.WALK_SPEED
var cam: Camera3D = null


func _ready() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(shape)
	cam = Camera3D.new()
	cam.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	add_child(cam)
	cam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		cam.rotate_x(-event.relative.y * MOUSE_SENS)
		cam.rotation.x = clampf(cam.rotation.x, deg_to_rad(-PlayerLogic.MAX_PITCH_DEG), deg_to_rad(PlayerLogic.MAX_PITCH_DEG))


func _physics_process(delta: float) -> void:
	var dir: Vector3 = Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		dir -= transform.basis.z
	if Input.is_physical_key_pressed(KEY_S):
		dir += transform.basis.z
	if Input.is_physical_key_pressed(KEY_A):
		dir -= transform.basis.x
	if Input.is_physical_key_pressed(KEY_D):
		dir += transform.basis.x
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
