class_name HoverInspect
extends RefCounted
## Hover inspection text: tag, description, and engineering value (plan Phase 4). Pure formatting.

static func tooltip(tag: String, value: float, unit: String) -> String:
	var desc: String = TagRegistry.describe(tag)
	return "%s\n%s %s" % [desc, _fmt(value), unit]


static func _fmt(v: float) -> String:
	return "%.2f" % v
