shader_type spatial;
// Lens colour per MultiMesh instance: COLOR.rgb is the lens colour, COLOR.a the lit level (0..1).
varying vec4 inst;
void vertex() {
	inst = COLOR;
}
void fragment() {
	ALBEDO = inst.rgb * mix(0.35, 0.9, inst.a);
	EMISSION = inst.rgb * inst.a * 1.6;
	ROUGHNESS = 0.3;
}
