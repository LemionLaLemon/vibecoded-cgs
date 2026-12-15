class_name ExtrudedPlate
extends RefCounted
## Flat plate mesh from a 2-D outline (front face at z = thickness, back at 0), for octagonal display
## plates, mimic plates and the like.


static func make(poly: PackedVector2Array, thickness: float, colour: Color) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	st.set_normal(Vector3(0, 0, 1))
	for t: int in range(0, tris.size(), 3):
		for k: int in [0, 2, 1]:
			var p: Vector2 = poly[tris[t + k]]
			st.add_vertex(Vector3(p.x, p.y, thickness))
	var n: int = poly.size()
	for i: int in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var d: Vector2 = (b - a).normalized()
		st.set_normal(Vector3(d.y, -d.x, 0))
		for v: Vector3 in [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, thickness), Vector3(b.x, b.y, 0),
				Vector3(a.x, a.y, 0), Vector3(a.x, a.y, thickness), Vector3(b.x, b.y, thickness)]:
			st.add_vertex(v)
	var mesh: ArrayMesh = st.commit()
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.55
	mesh.surface_set_material(0, m)
	return mesh
