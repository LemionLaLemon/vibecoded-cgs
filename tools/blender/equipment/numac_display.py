"""NUMAC operator display assembly (APRM-MON-ODA, RBM-MON-ODA) as on P603, photo 2026-05-01-08-34-28-786.

Front 360 x 225 mm. Black bezel with four corner screws, a blue band inset around a black inner frame,
a thin white outline round the screen, a title strip above the screen (text drawn in Godot) and four
soft keys (white-outlined squares with triangles) below. Screen and Title are UV-mapped 0..1.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

W, H = 0.360, 0.225
E.reset()
# Sized against the 144 mm DX1000 beside it (photo 08-34-31): front 250 x 156 mm.
E.set_xy_scale(0.6944)
black = E.material("Bezel_Black", "#111214", rough=0.5)
blue = E.material("Band_Blue", "#1F5FD0", rough=0.4)
white = E.material("Outline_White", "#E8E8E8", rough=0.5)
screen = E.material("Screen", "#050505", rough=0.15, emit=0.8)
title = E.material("Title", "#111214", rough=0.5)
screw = E.material("Screw", "#9A9C9E", metal=0.8, rough=0.35)

p = E.Part("Bezel")
p.rbox(0, 0, W, H, 0.0, 0.020, 0.004, black, segs=2, bevel=0.002)
p.build()

p = E.Part("BlueBand")   # ring: outer rounded rect minus inner, built as a thin frame of 4 boxes + corners
ring_o = E.rounded_rect(0, 0, W - 0.022, H - 0.022, 0.016, 4)
ring_i = E.rounded_rect(0, 0, W - 0.034, H - 0.034, 0.011, 4)
vo = [p.v((x, y, 0.0202)) for x, y in ring_o]
vi = [p.v((x, y, 0.0202)) for x, y in ring_i]
for k in range(len(vo)):
    p.face([vo[k], vo[(k + 1) % len(vo)], vi[(k + 1) % len(vi)], vi[k]], blue)
p.build()

SX0, SX1, SY0, SY1 = -0.130, 0.130, -0.068, 0.058
p = E.Part("ScreenOutline")
o = 0.004
po = [(SX0 - o, SY0 - o), (SX1 + o, SY0 - o), (SX1 + o, SY1 + o), (SX0 - o, SY1 + o)]
pi = [(SX0, SY0), (SX1, SY0), (SX1, SY1), (SX0, SY1)]
vo = [p.v((x, y, 0.0206)) for x, y in po]
vi = [p.v((x, y, 0.0206)) for x, y in pi]
for k in range(4):
    p.face([vo[k], vo[(k + 1) % 4], vi[(k + 1) % 4], vi[k]], white)
p.build()

p = E.Part("Screen")
p.quad([(SX0, SY0, 0.0204), (SX1, SY0, 0.0204), (SX1, SY1, 0.0204), (SX0, SY1, 0.0204)], screen)
p.build()

p = E.Part("Title")
p.quad([(-0.140, 0.066, 0.0203), (0.140, 0.066, 0.0203), (0.140, 0.086, 0.0203), (-0.140, 0.086, 0.0203)], title)
p.build()

p = E.Part("SoftKeys")
for k in range(4):
    cx = -0.105 + k * 0.070
    p.rbox(cx, -0.085, 0.020, 0.012, 0.0200, 0.0225, 0.002, white, segs=1, front_mat=black)
    a, b, c = (cx - 0.005, -0.0885), (cx + 0.005, -0.0885), (cx, -0.0815)
    p.face([p.v((*a, 0.0228)), p.v((*b, 0.0228)), p.v((*c, 0.0228))], white)
p.build()

p = E.Part("Screws")
for sx in (-1, 1):
    for sy in (-1, 1):
        p.lathe([(0.0032, 0.020), (0.0032, 0.0215), (0.0, 0.0222)], 12, screw, centre=(sx * (W / 2 - 0.007), sy * (H / 2 - 0.007)))
p.build()

E.save("numac_display")
