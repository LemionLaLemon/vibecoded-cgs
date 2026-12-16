"""RFW CONTROL SYSTEM hand station on the P603 desk (right end, photo 2026-05-01-08-34-31-968): a black
box 230 x 72 x 26 mm with a small display window at the top end, a vertical red LED bar graph in the
middle, and small square keys (green, yellow) in rows near both ends. The Display, BarGraph and keys
are separate parts. +Y is the top end of the box (away from the operator)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
black = E.material("Case_Black", "#121314", rough=0.4)
bezel = E.material("Bezel", "#2A2C2E", rough=0.45)
lcd = E.material("Display", "#1E3A2C", rough=0.15, emit=0.3)
bar = E.material("BarGraph", "#E0303A", rough=0.3, emit=1.2)
green = E.material("Key_Green", "#2FA35A", rough=0.4)
yellow = E.material("Key_Yellow", "#E3C62A", rough=0.4)
grey = E.material("Key_Grey", "#3F4A4C", rough=0.4)
W, L, T = 0.072, 0.230, 0.026
p = E.Part("Case")
p.rbox(0, 0, W, L, 0.0, T, 0.006, black, segs=3)
p.build(bevel=0.0015)
p = E.Part("Display")
p.rbox(0, L / 2 - 0.030, 0.050, 0.020, T, T + 0.0006, 0.0015, lcd, segs=2)
p.build(bevel=0.0)
p = E.Part("BarGraph")
p.box(-0.002, -0.040, T, 0.002, 0.050, T + 0.0005, bar)
p.box(0.007, -0.020, T, 0.009, 0.020, T + 0.0005, bezel)
p.build(bevel=0.0)
p = E.Part("Keys")
for k, (x, y, m) in enumerate([(-0.020, L / 2 - 0.058, green), (0.0, L / 2 - 0.058, green), (0.020, L / 2 - 0.058, green),
                               (-0.018, -0.060, yellow), (0.0, -0.060, green), (0.018, -0.060, grey),
                               (-0.020, -0.085, grey), (0.0, -0.085, green), (0.020, -0.085, green)]):
    p.rbox(x, y, 0.012, 0.009, T, T + 0.002, 0.001, m, segs=2)
p.build(bevel=0.0003)
E.save("rfw_controller")
