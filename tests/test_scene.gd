extends RefCounted
## Main scene loads and builds without errors (headless instantiation; no rendering needed).


func test_main_scene_instantiates(t: Object) -> void:
	var packed: PackedScene = load("res://mcr/main.tscn") as PackedScene
	t.check(packed != null, "main.tscn loads")
	if packed == null:
		return
	var root: Node = packed.instantiate()
	t.check(root != null and root.get_script() != null, "main scene instantiates with its script")
	if root != null:
		root.free()
