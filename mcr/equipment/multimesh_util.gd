class_name MultiMeshUtil
extends RefCounted
## Pulls named part meshes out of an equipment .blend scene for MultiMesh use (displays with hundreds
## of identical modules).


static func part_mesh(scene_path: String, part: String) -> Mesh:
	var inst: Node = (load(scene_path) as PackedScene).instantiate()
	var mi: MeshInstance3D = inst.find_child(part, true, false) as MeshInstance3D
	var mesh: Mesh = mi.mesh if mi != null else null
	var offset: Vector3 = mi.position if mi != null else Vector3.ZERO
	inst.free()
	if mesh != null and offset != Vector3.ZERO:
		mesh.set_meta("part_offset", offset)
	return mesh


static func make(owner_node: Node3D, node_name: String, mesh: Mesh, xforms: Array[Transform3D],
		colours: Array[Color] = [], material: Material = null) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.use_custom_data = not colours.is_empty()   # custom.r = lit level (instance_lens.gdshader)
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	var off: Vector3 = mesh.get_meta("part_offset", Vector3.ZERO)
	for i: int in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i] * Transform3D(Basis(), off))
		if mm.use_colors:
			set_lens(mm, i, colours[i])
	var mmi: MultiMeshInstance3D = owner_node.get_node_or_null(node_name)
	if mmi == null:
		mmi = MultiMeshInstance3D.new()
		mmi.name = node_name
		owner_node.add_child(mmi)
	mmi.multimesh = mm
	if material != null:
		mmi.material_override = material
	return mmi


## colour.rgb = lens colour, colour.a = lit level.
static func set_lens(mm: MultiMesh, i: int, colour: Color) -> void:
	mm.set_instance_color(i, Color(colour.r, colour.g, colour.b, 1.0))
	mm.set_instance_custom_data(i, Color(colour.a, 0.0, 0.0, 0.0))


## Lens MultiMeshes grouped by colour and lit state (one StandardMaterial per group). colours[i].a is the
## lit level (> 0.5 = lit). Replaces any previous groups named <prefix>_*.
static func make_lens_groups(owner_node: Node3D, prefix: String, mesh: Mesh, xforms: Array[Transform3D],
		colours: Array[Color], unlit_scale: float = 0.1, unlit_grey: float = -1.0) -> void:
	for c: Node in owner_node.get_children():
		if c.name.begins_with(prefix + "_"):
			owner_node.remove_child(c)
			c.free()
	var groups: Dictionary = {}
	for i: int in range(xforms.size()):
		var col: Color = colours[i]
		var key: String = "%s_%s" % [col.to_html(false), "on" if col.a > 0.5 else "off"]
		if not groups.has(key):
			groups[key] = {"colour": col, "xf": [] as Array[Transform3D]}
		groups[key]["xf"].append(xforms[i])
	var n: int = 0
	for key: String in groups.keys():
		var g: Dictionary = groups[key]
		var col: Color = g["colour"]
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.roughness = 0.25
		if col.a > 0.5:
			m.albedo_color = Color(col.r * 0.6, col.g * 0.6, col.b * 0.6)
			m.emission_enabled = true
			m.emission = Color(col.r, col.g, col.b)
			m.emission_energy_multiplier = 0.9
		else:
			if unlit_grey >= 0.0 and col.r + col.g + col.b > 0.5:
				# frosted lens, unlit: pale grey with a trace of the filter colour
				m.albedo_color = Color(unlit_grey, unlit_grey, unlit_grey).lerp(col, 0.08)
				m.roughness = 0.55
			else:
				m.albedo_color = Color(col.r * unlit_scale + 0.02, col.g * unlit_scale + 0.02, col.b * unlit_scale + 0.02)
		make(owner_node, "%s_%d" % [prefix, n], mesh, g["xf"], [], m)
		n += 1
