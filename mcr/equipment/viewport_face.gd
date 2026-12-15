class_name ViewportFace
extends RefCounted
## Draws 2-D content onto a UV-mapped face of an equipment model (Terra Generating Station style:
## SubViewport + ViewportTexture). The face mesh must have UVs spanning 0..1 over the face.


## Creates (or reuses) SubViewport <vp_name> under owner_node, routes draw_fn to its canvas, and puts the
## viewport texture on mesh <mesh_name>. Returns the canvas Control; call refresh() after changes.
static func attach(owner_node: Node3D, mesh_name: String, vp_name: String, size: Vector2i,
		draw_fn: Callable, emissive: float = 0.0) -> Control:
	var vp: SubViewport = owner_node.get_node_or_null(vp_name)
	if vp == null:
		vp = SubViewport.new()
		vp.name = vp_name
		owner_node.add_child(vp)
		vp.add_child(Control.new())
	vp.size = size
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas: Control = vp.get_child(0)
	canvas.size = Vector2(size)
	if not canvas.draw.is_connected(draw_fn):
		canvas.draw.connect(draw_fn)
	var mi: MeshInstance3D = owner_node.get_node_or_null(mesh_name)
	if mi != null:
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = vp.get_texture()
		m.roughness = 0.35
		if emissive > 0.0:
			m.emission_enabled = true
			m.emission_texture = vp.get_texture()
			m.emission_energy_multiplier = emissive
		mi.set_surface_override_material(0, m)
	return canvas


static func refresh(canvas: Control) -> void:
	if canvas == null:
		return
	canvas.queue_redraw()
	(canvas.get_parent() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## Sets pick metadata on the equipment's PickBody (read by HoverPicker).
static func tag_pick_body(owner_node: Node3D, tag: String, kind: String) -> void:
	var body: Node = owner_node.get_node_or_null("PickBody")
	if body != null and tag == "":
		# No legible tag on the photos: keep the collider for the player, but no hover tag.
		if body.has_meta("tag"):
			body.remove_meta("tag")
		return
	if body != null:
		body.set_meta("tag", tag)
		body.set_meta("kind", kind)
		if not body.has_meta("panel"):
			body.set_meta("panel", "")
