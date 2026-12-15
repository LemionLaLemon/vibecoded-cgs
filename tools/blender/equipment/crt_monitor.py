"""Rod worth minimizer CRT (PPC-CRT-RWM, RMW operators console) on P603, photo 2026-05-01-08-34-28-786.

Beige moulded bezel 400 x 270 mm with rounded corners, standing 45 mm proud of the panel, a wide
chamfer sloping in to a slightly curved dark screen (orange text drawn in Godot). Screen UV 0..1.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

W, H, D = 0.400, 0.270, 0.045
E.reset()
# Sized against the 144 mm DX1000 (photo 08-34-31): bezel 280 x 189 mm.
E.set_xy_scale(0.7)
beige = E.material("Bezel_Beige", "#CFC2A1", rough=0.6)
inner = E.material("Bezel_Inner", "#8E8574", rough=0.6)
screen = E.material("Screen", "#120A08", rough=0.08, emit=0.9)

p = E.Part("Bezel")
outer = E.rounded_rect(0, 0, W, H, 0.022, 5)
front = E.rounded_rect(0, 0, W - 0.010, H - 0.010, 0.020, 5)
lip = E.rounded_rect(0, 0, W - 0.058, H - 0.056, 0.012, 5)
deep = E.rounded_rect(0, 0, W - 0.084, H - 0.078, 0.008, 5)
rings = [[p.v((x, y, 0.0)) for x, y in outer], [p.v((x, y, D - 0.006)) for x, y in outer],
         [p.v((x, y, D)) for x, y in front], [p.v((x, y, D)) for x, y in lip]]
mats = [beige, beige, beige]
for r in range(3):
    a, b = rings[r], rings[r + 1]
    for k in range(len(a)):
        p.face([a[k], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k]], mats[r])
d = [p.v((x, y, D - 0.022)) for x, y in deep]
for k in range(len(d)):
    p.face([rings[3][k], rings[3][(k + 1) % len(d)], d[(k + 1) % len(d)], d[k]], inner)
p.face(list(reversed(rings[0])), beige)
p.build()

SW, SH = W - 0.084, H - 0.078
p = E.Part("Screen")
cols, rows = 8, 6
grid = []
for j in range(rows + 1):
    row = []
    for i in range(cols + 1):
        u, v = i / cols, j / rows
        x, y = -SW / 2 + SW * u, -SH / 2 + SH * v
        z = D - 0.021 + 0.006 * math.cos(math.pi * (u - 0.5)) * math.cos(math.pi * (v - 0.5))
        row.append((p.v((x, y, z)), (u, v)))
    grid.append(row)
for j in range(rows):
    for i in range(cols):
        q = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
        p.face([a for a, _ in q], screen, uvs=[uv for _, uv in q])
p.build()

E.save("crt_monitor")
