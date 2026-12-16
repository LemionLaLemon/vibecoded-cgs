"""Bypass / inoperable status display (top left of the P603 vertical, photo 2026-05-01-08-34-31-968):
a black plate 135 x 92 mm held by four slotted screws, carrying two rows of four rectangular frosted
windows (25 x 19 mm) in bright silver frames, and a white legend card under them. Windows are Lens_<i>
(row-major) for colouring in Godot."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
black = E.material("Plate_Black", "#121314", rough=0.55)
silver = E.material("Frame_Silver", "#BFC2C4", metal=0.75, rough=0.3)
lens = E.material("Lens", "#D9D8D0", rough=0.35)
screw = E.material("Screw", "#C8CACC", metal=0.85, rough=0.3)
card = E.material("Card_White", "#ECECE6", rough=0.6)
W, H = 0.135, 0.092
p = E.Part("Plate")
p.rbox(0, 0, W, H, 0.0, 0.003, 0.004, black, segs=3)
p.build(bevel=0.0006)
p = E.Part("Screws")
for sx in (-1, 1):
    for sy in (-1, 1):
        p.lathe([(0.0028, 0.003), (0.0028, 0.0038), (0.0020, 0.0048), (0.0, 0.005)], 14, screw,
                centre=(sx * (W / 2 - 0.007), sy * (H / 2 - 0.009)))
p.build(bevel=0.0, smooth_deg=60.0)
PX, PY = 0.0285, 0.0225
LW, LH = 0.025, 0.019
for r in range(2):
    for c in range(4):
        cx = (c - 1.5) * PX
        cy = 0.012 + (0.5 - r) * PY
        p = E.Part("Frame_%d" % (r * 4 + c))
        p.rbox(cx, cy, LW + 0.003, LH + 0.003, 0.003, 0.0065, 0.0012, silver, segs=2)
        p.build(bevel=0.0004)
        p = E.Part("Lens_%d" % (r * 4 + c))
        p.rbox(cx, cy, LW, LH, 0.004, 0.0068, 0.0008, lens, segs=2)
        p.build(bevel=0.0003)
p = E.Part("Card")
p.box(-0.032, -H / 2 + 0.006, 0.003, 0.032, -H / 2 + 0.024, 0.0036, card)
p.build(bevel=0.0)
E.save("status_display")
