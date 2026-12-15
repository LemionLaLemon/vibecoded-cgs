"""Four rod display on P603 (photo 2026-05-01-08-34-28-786): 2 rows x 4 black square modules, each
with a seven-segment digit (drawn in Godot). Module 40 mm pitch. Digits face UV 0..1 over all 8 cells."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
# Sized against the 144 mm DX1000 (photo 08-34-31): 2 x 4 modules on 28 mm pitch.
E.set_xy_scale(0.7)
black = E.material("Module_Black", "#0E0F11", rough=0.45)
lens = E.material("Digits", "#05070C", rough=0.1, emit=1.0)
P = 0.040
p = E.Part("Frame")
p.box(-2 * P - 0.004, -P - 0.004, 0.0, 2 * P + 0.004, P + 0.004, 0.006, black)
for r in range(2):
    for c in range(4):
        x0, y0 = -2 * P + c * P + 0.002, -P + r * P + 0.002
        p.rbox(x0 + (P - 0.004) / 2, y0 + (P - 0.004) / 2, P - 0.004, P - 0.004, 0.006, 0.016, 0.003, black, segs=2, bevel=0.0015)
p.build()
p = E.Part("Digits")
p.quad([(-2 * P + 0.004, -P + 0.004, 0.0162), (2 * P - 0.004, -P + 0.004, 0.0162),
        (2 * P - 0.004, P - 0.004, 0.0162), (-2 * P + 0.004, P - 0.004, 0.0162)], lens)
p.build()
E.save("four_rod_display")
