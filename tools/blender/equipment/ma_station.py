"""RFW manual/auto station on the P603 desk (right end, photo 2026-05-01-08-34-41-856): a brushed silver
case 75 x 150 mm standing 35 mm proud, with a dark window over a vertical bar-graph scale (white strip,
red pointer bar) and a small row of keys at the near end. +Y is the far end (away from the operator)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
silver = E.material("Case_Silver", "#C3C6C9", metal=0.75, rough=0.35)
dark = E.material("Window_Dark", "#20242A", rough=0.2)
white = E.material("Scale_White", "#E9E9E4", rough=0.5)
red = E.material("Bar_Red", "#D3262A", rough=0.4, emit=0.6)
key = E.material("Key_Grey", "#6B7075", rough=0.45)
W, L, T = 0.075, 0.150, 0.035
p = E.Part("Case")
p.rbox(0, 0, W, L, 0.0, T, 0.004, silver, segs=3, bevel=0.0015)
p.build(bevel=0.001)
p = E.Part("Window")
p.rbox(0, 0.018, 0.058, 0.098, T, T + 0.0006, 0.002, dark, segs=2)
p.build(bevel=0.0)
p = E.Part("Scale")
p.box(-0.020, -0.025, T + 0.0006, -0.006, 0.060, T + 0.0009, white)
p.box(0.004, -0.010, T + 0.0006, 0.010, 0.045, T + 0.0009, red)
p.build(bevel=0.0)
p = E.Part("Keys")
for x in (-0.022, 0.0, 0.022):
    p.rbox(x, -0.057, 0.014, 0.010, T, T + 0.003, 0.0015, key, segs=2)
p.build(bevel=0.0004)
E.save("ma_station")
