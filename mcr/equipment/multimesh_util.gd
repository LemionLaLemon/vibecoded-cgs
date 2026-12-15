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
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	var off: Vector3 = mesh.get_meta("part_offset", Vector3.ZERO)
	for i: int in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i] * Transform3D(Basis(), off))
		if mm.use_colors:
			mm.set_instance_color(i, colours[i])
	var mmi: MultiMeshInstance3D = owner_node.get_node_or_null(node_name)
	if mmi == null:
		mmi = MultiMeshInstance3D.new()
		mmi.name = node_name
		owner_node.add_child(mmi)
	mmi.multimesh = mm
	if material != null:
		mmi.material_override = material
	return mmi
