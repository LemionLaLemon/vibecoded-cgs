"""SDV system ATWS test switch (desk, photo 2026-05-01-08-34-31-968): a toggle switch inside a folded
grey sheet-metal guard - base plate 62 x 44 mm, trapezoidal side cheeks (taller at the back), a back
wall, and a clear hinged cover over the opening; a chrome toggle lever with a red tip inside.
+Y is the back (away from the operator)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
grey = E.material("Guard_Grey", "#8D9194", metal=0.55, rough=0.45)
chrome = E.material("Chrome", "#D4D7DA", metal=0.95, rough=0.2)
red = E.material("Tip_Red", "#B3261E", rough=0.4)
clear = E.material("Cover_Clear", "#DCE6EA", rough=0.05, alpha=0.25)
W, D = 0.062, 0.044
T = 0.0015
p = E.Part("Guard")
p.box(-W / 2, -D / 2, 0.0, W / 2, D / 2, 0.002, grey)
for sx in (-1, 1):
    x0 = sx * W / 2 - (T if sx > 0 else 0.0)
    x1 = x0 + T
    # trapezoid cheek: 16 mm tall at the front, 30 mm at the back
    pts = [(-D / 2, 0.002), (D / 2, 0.002), (D / 2, 0.030), (-D / 2 + 0.006, 0.016), (-D / 2, 0.016)]
    vl = [p.v((x0, y, z)) for y, z in pts]
    vr = [p.v((x1, y, z)) for y, z in pts]
    p.face(list(reversed(vl)), grey)
    p.face(vr, grey)
    for k in range(len(pts)):
        k2 = (k + 1) % len(pts)
        p.face([vl[k], vl[k2], vr[k2], vr[k]], grey)
p.box(-W / 2, D / 2 - T, 0.002, W / 2, D / 2, 0.030, grey)
p.build(bevel=0.0004)
p = E.Part("Bushing")
p.lathe([(0.006, 0.002), (0.006, 0.006), (0.004, 0.006), (0.004, 0.010), (0.0, 0.010)], 20, chrome)
p.build(bevel=0.0002, smooth_deg=40.0)
p = E.Part("Toggle", origin=(0.0, 0.0, 0.010))
p.cyl_axis((0.0, 0.0, 0.009), (0.0, 0.010, 0.024), 0.0018, 12, chrome, r1=0.0014)
p.cyl_axis((0.0, 0.010, 0.024), (0.0, 0.012, 0.027), 0.0026, 12, red)
p.build(bevel=0.0, smooth_deg=50.0)
p = E.Part("Cover")
p.box(-W / 2 + T, -D / 2 + 0.002, 0.015, W / 2 - T, D / 2 - T, 0.0165, clear)
p.build(bevel=0.0)
E.save("test_switch_guard")
