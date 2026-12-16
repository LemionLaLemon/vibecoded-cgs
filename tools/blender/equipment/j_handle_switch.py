"""J-handle control switch (GLAND STEAM CONDENSER EXHAUSTER AR-EX-1A/1B, photos 2026-05-01-09-19-48-014
and 09-19-56-549; REACTOR VESSEL LEVEL CONTROL on P603): black moulded square base 72 mm with radiused
corners, a raised octagonal relief round the shaft, four domed screws; a white pointer tab at the foot of
the shaft; a rounded-square post 16 mm across rising 80 mm; and a flat arm 70 x 22 x 14 mm running
parallel to the panel from the top of the post (inverted L). Handle rotates about Z; the arm points
along +Y at the middle position."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
black = E.material("Black", "#121314", rough=0.42)
white = E.material("Pointer_White", "#ECECE8", rough=0.4)

B = 0.072
p = E.Part("Base")
p.rbox(0, 0, B, B, 0.0, 0.007, 0.009, black, segs=3, bevel=0.0015)
# raised octagonal relief
oct_o = [(0.026 * math.cos(math.pi / 8 + k * math.pi / 4), 0.026 * math.sin(math.pi / 8 + k * math.pi / 4)) for k in range(8)]
oct_i = [(0.022 * math.cos(math.pi / 8 + k * math.pi / 4), 0.022 * math.sin(math.pi / 8 + k * math.pi / 4)) for k in range(8)]
vo0 = [p.v((x, y, 0.007)) for x, y in oct_o]
vo1 = [p.v((x, y, 0.0085)) for x, y in oct_o]
vi1 = [p.v((x, y, 0.0085)) for x, y in oct_i]
vi0 = [p.v((x, y, 0.007)) for x, y in oct_i]
for k in range(8):
    k2 = (k + 1) % 8
    p.face([vo0[k], vo0[k2], vo1[k2], vo1[k]], black)
    p.face([vo1[k], vo1[k2], vi1[k2], vi1[k]], black)
    p.face([vi1[k], vi1[k2], vi0[k2], vi0[k]], black)
for sx in (-1, 1):
    for sy in (-1, 1):
        p.lathe([(0.0055, 0.007), (0.0055, 0.008), (0.0035, 0.0105), (0.0, 0.0112)], 14, black,
                centre=(sx * 0.0265, sy * 0.0265))
p.lathe([(0.012, 0.007), (0.012, 0.010), (0.0, 0.010)], 24, black)
p.build(bevel=0.0006)


def rsq(cx, cy, z, half, r=0.004, segs=3):
    return [(x, y, z) for x, y in E.rounded_rect(cx, cy, 2 * half, 2 * half, r, segs)]


p = E.Part("Handle", origin=(0, 0, 0.010))
# white pointer tab at the foot of the shaft (points to the position legends)
p.face([p.v((-0.004, 0.009, 0.0102)), p.v((0.004, 0.009, 0.0102)), p.v((0.0, 0.019, 0.0102))], white)
p.lathe([(0.0105, 0.010), (0.0105, 0.0125), (0.0, 0.0125)], 20, black)
# post
p.loft([rsq(0, 0, 0.0125, 0.0085), rsq(0, 0, 0.078, 0.0080), rsq(0, 0, 0.088, 0.0078)], black)
# arm: flat bar along +Y from the post top, rounded free end
ring = []
for z0 in (0.076, 0.090):
    pass
arm = []
for y, h in ((-0.008, 0.0110), (0.020, 0.0110), (0.050, 0.0105), (0.062, 0.0100), (0.068, 0.0070), (0.071, 0.0030)):
    sec = []
    for k in range(12):
        a = 2 * math.pi * k / 12
        x = 0.0065 * math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a))           # 13 mm thick
        z = 0.079 + h * math.copysign(abs(math.sin(a)) ** 0.5, math.sin(a))      # ~22 mm tall, broad face vertical
        sec.append((x, y, z))
    arm.append(sec)
p.loft(arm, black)
p.build(bevel=0.0, smooth_deg=55.0)
E.save("j_handle_switch")
