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
dial = E.material("Dial", "#C9CCCE", metal=0.4, rough=0.4)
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
p.lathe([(0.017, 0.004), (0.017, 0.008), (0.014, 0.010), (0.0, 0.010)], 28, skirt, centre=(0, KY))
# bar knob: tapered bar pointing up (pointer end) with rounded tail
c8 = []
for z in (0.010, 0.030):
    for x, y in ((-0.008, KY - 0.020), (0.008, KY - 0.020), (0.004, KY + 0.026), (-0.004, KY + 0.026)):
        c8.append((x, y, z))
p.hexa(c8, knob)
p.lathe([(0.008, 0.010), (0.008, 0.030), (0.0, 0.0305)], 16, knob, centre=(0, KY - 0.020))
p.build(smooth_deg=40.0)
_ = math
E.save("irm_range_switch")
