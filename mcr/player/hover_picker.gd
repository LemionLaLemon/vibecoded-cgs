class_name HoverPicker
extends RefCounted
## Mouse hover picking for control room components (plan Phase 4 hover). Casts a ray from the
## camera through the given screen position and returns the component metadata, or an empty dict.

static func pick(camera: Camera3D, screen_pos: Vector2, max_dist: float = 20.0) -> Dictionary:
	var world: World3D = camera.get_world_3d()
	if world == null:
		return {}
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var end: Vector3 = origin + camera.project_ray_normal(screen_pos) * max_dist
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, end)
	var hit: Dictionary = world.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return {}
	var collider: Object = hit["collider"]
	if collider is Node and collider.has_meta("tag"):
		return {"tag": collider.get_meta("tag"), "kind": collider.get_meta("kind"), "panel": collider.get_meta("panel")}
	return {}
