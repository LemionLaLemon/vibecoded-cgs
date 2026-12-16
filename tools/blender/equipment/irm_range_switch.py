"""IRM range switch (GE) on P603 (photo 2026-05-01-08-34-28-786): brushed aluminium plate 78 x 175 mm
with a radiused top, an arc of range numbers 1-10 above the knob (drawn in Godot on the Dial face), and
a red (or black) bar knob with a pointer. The Knob part rotates about Z."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
alu = E.material("Plate_Aluminium", "#B8BCBF", metal=0.7, rough=0.38)
dial = E.material("Dial", "#B8BCBF", metal=0.5, rough=0.38)
knob = E.material("Knob", "#B11E18", rough=0.3)
skirt = E.material("Knob_Skirt", "#8F1712", rough=0.35)

W, H = 0.078, 0.175
p = E.Part("Plate")
p.rbox(0, 0, W, H, 0.0, 0.004, 0.006, alu, segs=3, bevel=0.0008)
p.build()
p = E.Part("Dial")
p.quad([(-W / 2 + 0.004, 0.005, 0.0042), (W / 2 - 0.004, 0.005, 0.0042),
        (W / 2 - 0.004, H / 2 - 0.004, 0.0042), (-W / 2 + 0.004, H / 2 - 0.004, 0.0042)], dial)
p.build()
KY = 0.030
p = E.Part("Knob", origin=(0, KY, 0.004))
p.lathe([(0.0165, 0.004), (0.0165, 0.0075), (0.0150, 0.0095), (0.0, 0.0095)], 32, skirt, centre=(0, KY))
# broad rounded paddle (photo 2026-05-01-08-34-28-786): 46 mm long, 22 mm wide at the tail tapering to a
# 12 mm pointer end, 17 mm tall, lofted from rounded sections so it reads as a moulded knob
def sec(y, w, t):
    pts = []
    for k in range(14):
        a = 2 * math.pi * k / 14
        x = 0.5 * w * math.copysign(abs(math.cos(a)) ** 0.55, math.cos(a))
        z = 0.0095 + 0.5 * t + 0.5 * t * math.copysign(abs(math.sin(a)) ** 0.55, math.sin(a))
        pts.append((x, KY + y, z))
    return pts
prof = [(-0.019, 0.010, 0.010), (-0.016, 0.019, 0.016), (-0.008, 0.022, 0.017), (0.004, 0.020, 0.017),
        (0.014, 0.016, 0.016), (0.022, 0.012, 0.014), (0.026, 0.006, 0.010)]
p.loft([sec(y, w, t) for y, w, t in prof], knob)
p.build(bevel=0.0, smooth_deg=70.0)
E.save("irm_range_switch")
