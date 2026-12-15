class_name SwitchClick
extends RefCounted
## Procedural switch clack: a short decaying noise burst (plan Phase 4 audio). Pure generator, so the
## sample data can be tested headless and played through an AudioStreamGenerator later.

const SAMPLE_RATE: int = 22050


static func clack(duration_s: float = 0.025, decay: float = 180.0, seed_value: int = 1) -> PackedFloat32Array:
	var n: int = int(duration_s * SAMPLE_RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		out[i] = (rng.randf() * 2.0 - 1.0) * exp(-decay * t) * 0.8
	return out
