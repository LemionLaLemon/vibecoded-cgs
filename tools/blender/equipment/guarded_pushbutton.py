"""Large square illuminated pushbutton in a clear guard (P603 ROD DRIFT / CONTINUOUS INSERT-WITHDRAW,
photo 2026-05-01-08-34-28-786). Clear acrylic guard 62 mm square, yellow lens 34 mm."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
# Guarded buttons ~51 mm across the guard (fits the 110 mm legend strip).
E.set_xy_scale(0.82)
clear = E.material("Guard_Clear", "#D8E4E8", rough=0.05, alpha=0.35)
base = E.material("Guard_Base", "#B9C3C6", rough=0.3, alpha=0.6)
lens = E.material("Lens", "#E8C24A", rough=0.3)
dark = E.material("Housing", "#2A2A2A", rough=0.5)
p = E.Part("Housing")
p.rbox(0, 0, 0.046, 0.046, 0.0, 0.010, 0.003, dark, segs=2)
p.build()
p = E.Part("Button", origin=(0, 0, 0.010))
p.rbox(0, 0, 0.036, 0.036, 0.008, 0.020, 0.003, lens, segs=2, bevel=0.0015)
p.build()
p = E.Part("Guard")
o = E.rounded_rect(0, 0, 0.062, 0.062, 0.006, 3)
i = E.rounded_rect(0, 0, 0.054, 0.054, 0.004, 3)
rings = [[p.v((x, y, 0.0)) for x, y in o], [p.v((x, y, 0.030)) for x, y in o],
         [p.v((x, y, 0.030)) for x, y in i], [p.v((x, y, 0.002)) for x, y in i]]
for r in range(3):
    a, b = rings[r], rings[r + 1]
    for k in range(len(a)):
        p.face([a[k], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k]], clear)
p.build(smooth_deg=40.0)
E.save("guarded_pushbutton")
