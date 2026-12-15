"""Key lock selector switch (SBLC / SDV / NORMAL-BYPASS, photos 2026-05-01-08-34-41-856 and
08-34-28-786): chrome hex nut, chrome cylinder with keyway, brass key (Key rotates about Z)."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
chrome = E.material("Chrome", "#D7D9DB", metal=0.6, rough=0.2)
dark = E.material("Keyway", "#262626", rough=0.5)
brass = E.material("Brass", "#C9A04A", metal=0.9, rough=0.3)
p = E.Part("Body")
p.lathe([(0.0173, 0.0), (0.0173, 0.004)], 6, chrome, phase=math.pi / 6)
p.lathe([(0.0145, 0.004), (0.0145, 0.016), (0.0125, 0.018), (0.0, 0.018)], 28, chrome)
p.box(-0.0012, -0.006, 0.018, 0.0012, 0.006, 0.0184, dark)
p.build()
p = E.Part("Key", origin=(0, 0, 0.018))
p.box(-0.001, -0.004, 0.018, 0.001, 0.004, 0.026, brass)
# flat key bow standing out of the cylinder (thin in X)
ring = E.rounded_rect(0.0, 0.0, 0.020, 0.018, 0.007, 3)   # outline in (Y, Z-offset) plane
vl = [p.v((-0.0012, y, 0.035 + z)) for y, z in ring]
vr = [p.v((0.0012, y, 0.035 + z)) for y, z in ring]
p.face(list(reversed(vl)), brass)
p.face(vr, brass)
for k in range(len(ring)):
    p.face([vl[k], vl[(k + 1) % len(ring)], vr[(k + 1) % len(ring)], vr[k]], brass)
p.build()
E.save("key_lock_switch")
