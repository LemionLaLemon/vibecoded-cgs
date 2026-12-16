class_name Lens
extends RefCounted
## Lit / unlit lens materials for lamps, illuminated pushbuttons and annunciator windows.

const COLOURS: Dictionary = {
	"white": Color(0.95, 0.94, 0.88), "cream": Color(0.92, 0.89, 0.78), "yellow": Color(0.95, 0.8, 0.38),
	"amber": Color(1.0, 0.55, 0.12), "red": Color(0.9, 0.12, 0.1), "green": Color(0.2, 0.9, 0.4),
	"blue": Color(0.2, 0.5, 1.0), "grey": Color(0.72, 0.73, 0.72),
}


## Puts a lens material on every surface of mi: lit glows, unlit is a dimmer, darker tint.
static func apply(mi: MeshInstance3D, colour: String, lit: bool, glow: float = 1.4) -> void:
	if mi == null:
		return
	var c: Color = COLOURS.get(colour, Color.WHITE)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.roughness = 0.3
	if lit:
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	else:
		m.albedo_color = c.darkened(0.12)
	for i: int in range(mi.get_surface_override_material_count()):
		mi.set_surface_override_material(i, m)


## Engraved legend on a lens or plate face (black text), centred, wrapped at max_chars per line.
static func legend(parent: Node3D, text: String, pos: Vector3, width: float, font_px: int = 28,
		pixel: float = 0.00022, colour: Color = Color(0.06, 0.06, 0.06), max_chars: int = 12) -> Label3D:
	var l: Label3D = parent.get_node_or_null("Legend")
	if l == null:
		l = Label3D.new()
		l.name = "Legend"
		parent.add_child(l)
	l.text = wrap_words(text, max_chars)
	l.font_size = font_px
	l.pixel_size = pixel
	l.modulate = colour
	l.outline_size = 0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = pos
	l.double_sided = false
	# shrink to fit the face width
	var f: Font = l.font if l.font != null else ThemeDB.fallback_font
	var widest: float = 0.0
	for line: String in l.text.split("\n"):
		widest = maxf(widest, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x)
	if widest * pixel > width and widest > 0.0:
		l.pixel_size = width / widest
	return l


## Word wrap by character count; explicit newlines are kept.
static func wrap_words(text: String, max_chars: int) -> String:
	var out: PackedStringArray = PackedStringArray()
	for para: String in text.split("\n"):
		var line: String = ""
		for word: String in para.split(" ", false):
			if line == "":
				line = word
			elif line.length() + 1 + word.length() <= max_chars:
				line += " " + word
			else:
				out.append(line)
				line = word
		out.append(line)
	return "\n".join(out)
