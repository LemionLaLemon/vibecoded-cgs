"""GE type 180 vertical edgewise meter as on P603 (SRM LEVEL / PERIOD, photo 2026-05-01-08-56-44-150).

Front 46 x 162 mm. The front is an arc about a horizontal axis (an edgewise movement swings its pointer
on a pivot behind the meter, so the scale, glass and caps follow a cylinder of radius R): it stands
30 mm proud at the middle and drops back to ~9 mm at the top and bottom caps, which is why the
ceiling lights streak horizontally across the glass in the photos. Grey case with flat sides, ribbed
light-grey top cap, grey bottom cap with a zero-adjust screw, black window between 2.5 mm side rails.
In the window: a white scale on the left (ticks on its right edge), a black gap where the white pointer
triangle travels, and a narrow white strip on the right carrying the unit text. Scale and unit faces are
UV-mapped 0..1 along the arc for viewport textures in Godot. The Pointer's origin is the pivot (the
arc centre); Godot rotates it about X.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

W, H = 0.046, 0.162
TOP_H, BOT_H = 0.017, 0.016
WIN_Y0, WIN_Y1 = -H / 2 + BOT_H, H / 2 - TOP_H
R = 0.135                   # radius of the front arc (glass surface)
Z_MID = 0.040               # glass stands this far proud at the middle (the drums read deep in photo 08-34-31)
ZC = Z_MID - R              # pivot / arc centre, behind the panel
RAIL = 0.0025

E.reset()
case = E.material("Case_Grey", "#8E9499", rough=0.55)
cap = E.material("Cap_LightGrey", "#CDD0D2", rough=0.45)
cap_lo = E.material("Cap_Grey", "#A7ABAE", rough=0.5)
black = E.material("Window_Black", "#0C0C0D", rough=0.6)
chrome = E.material("Screw_Chrome", "#D8DADC", metal=0.9, rough=0.25)
white = E.material("Pointer_White", "#F4F4F0", rough=0.4)
scale = E.material("Scale", "#F2F2EC", rough=0.45)
unit = E.material("UnitStrip", "#F2F2EC", rough=0.45)
glass = E.material("Glass", "#9FB4BC", rough=0.02, alpha=0.06)


def ang(y, r=R):
    return math.asin(max(-0.999, min(0.999, y / r)))


def pt(x, a, r):
    """Point on the arc of radius r at elevation angle a (radians), at x."""
    return (x, r * math.sin(a), ZC + r * math.cos(a))


def band(p, x0, x1, a0, a1, r, m, n, uv=False):
    """Cylindrical band about X between angles a0..a1 (bottom..top), facing out."""
    rows = [[p.v(pt(x, a0 + (a1 - a0) * k / n, r)) for k in range(n + 1)] for x in (x0, x1)]
    for k in range(n):
        uvs = [(0, k / n), (1, k / n), (1, (k + 1) / n), (0, (k + 1) / n)] if uv else None
        p.face([rows[0][k], rows[1][k], rows[1][k + 1], rows[0][k + 1]], m, uvs=uvs)


def side(p, x, a0, a1, r_in, r_out, m, n, flip):
    """Flat wall in the plane x between two arcs r_in..r_out (or down to the panel if r_in is None)."""
    oc = [pt(x, a0 + (a1 - a0) * k / n, r_out) for k in range(n + 1)]
    outer = [p.v(c) for c in oc]
    if r_in is None:
        inner = [p.v((x, c[1], 0.0)) for c in oc]
    else:
        inner = [p.v(pt(x, a0 + (a1 - a0) * k / n, r_in)) for k in range(n + 1)]
    for k in range(n):
        q = [inner[k], inner[k + 1], outer[k + 1], outer[k]]
        p.face(q if not flip else list(reversed(q)), m)


A_BOT, A_TOP = ang(-H / 2), ang(H / 2)
A_W0, A_W1 = ang(WIN_Y0), ang(WIN_Y1)
N = 24

# --- Case: the drum shell (sides down to the panel, caps on the arc) ---
p = E.Part("Case")
for x, flip in ((-W / 2, True), (W / 2, False)):
    side(p, x, A_BOT, A_TOP, None, R, case, N, flip)
# bottom and top end walls (flat, down to the panel)
for a, flip in ((A_BOT, False), (A_TOP, True)):
    y, z = pt(0, a, R)[1], pt(0, a, R)[2]
    q = [p.v((-W / 2, y, 0.0)), p.v((W / 2, y, 0.0)), p.v((W / 2, y, z)), p.v((-W / 2, y, z))]
    p.face(q if not flip else list(reversed(q)), case)
# side rails of the window (front strips on the arc and inner walls down to the window floor)
for x0, x1, xi, flip in ((-W / 2, -W / 2 + RAIL, -W / 2 + RAIL, False), (W / 2 - RAIL, W / 2, W / 2 - RAIL, True)):
    band(p, x0, x1, A_W0, A_W1, R, case, 12)
    side(p, xi, A_W0, A_W1, R - 0.005, R, case, 12, flip)
p.build(bevel=0.0004)

p = E.Part("TopCap")
band(p, -W / 2, W / 2, A_W1, A_TOP, R, cap, 6)
# ribs: raised strips across the cap
for k in range(6):
    a0 = A_W1 + (A_TOP - A_W1) * (0.10 + k * 0.145)
    a1 = a0 + (A_TOP - A_W1) * 0.06
    band(p, -W / 2 + 0.0008, W / 2 - 0.0008, a0, a1, R + 0.0007, cap, 1)
    for a in (a0, a1):
        q = [p.v(pt(-W / 2 + 0.0008, a, R)), p.v(pt(W / 2 - 0.0008, a, R)),
             p.v(pt(W / 2 - 0.0008, a, R + 0.0007)), p.v(pt(-W / 2 + 0.0008, a, R + 0.0007))]
        p.face(q if a == a1 else list(reversed(q)), cap)
# step down from the cap to the window floor
q = [p.v(pt(-W / 2 + RAIL, A_W1, R - 0.005)), p.v(pt(W / 2 - RAIL, A_W1, R - 0.005)),
     p.v(pt(W / 2 - RAIL, A_W1, R)), p.v(pt(-W / 2 + RAIL, A_W1, R))]
p.face(q, cap)
p.build(bevel=0.0)

p = E.Part("BottomCap")
band(p, -W / 2, W / 2, A_BOT, A_W0, R, cap_lo, 6)
q = [p.v(pt(-W / 2 + RAIL, A_W0, R - 0.005)), p.v(pt(W / 2 - RAIL, A_W0, R - 0.005)),
     p.v(pt(W / 2 - RAIL, A_W0, R)), p.v(pt(-W / 2 + RAIL, A_W0, R))]
p.face(list(reversed(q)), cap_lo)
p.build(bevel=0.0)

# zero-adjust screw, on the bottom cap's arc, tilted with it
a_s = ang(-H / 2 + 0.0095)
cy, cz = R * math.sin(a_s), ZC + R * math.cos(a_s)
p = E.Part("ZeroScrew")
p.lathe([(0.0034, -0.001), (0.0034, 0.0005), (0.0028, 0.0015), (0.0, 0.0017)], 16, chrome)
p.box(-0.0028, -0.0004, 0.0013, 0.0028, 0.0004, 0.0019, black)
import bmesh  # noqa: E402
from mathutils import Matrix  # noqa: E402
bmesh.ops.transform(p.bm, matrix=Matrix.Translation((0.0, cy, cz)) @ Matrix.Rotation(-a_s, 4, "X"), verts=p.bm.verts)
p.build(bevel=0.0)

p = E.Part("Window")
band(p, -W / 2 + RAIL, W / 2 - RAIL, A_W0, A_W1, R - 0.005, black, N)
p.build(bevel=0.0)

SC_X0, SC_X1 = -W / 2 + 0.0035, -W / 2 + 0.0235
SB0, SB1 = ang(WIN_Y0 + 0.002, R - 0.004), ang(WIN_Y1 - 0.002, R - 0.004)
p = E.Part("Scale")
band(p, SC_X0, SC_X1, SB0, SB1, R - 0.004, scale, N, uv=True)
p.build(bevel=0.0)

p = E.Part("UnitStrip")
band(p, W / 2 - 0.0135, W / 2 - 0.0045, SB0, SB1, R - 0.004, unit, N, uv=True)
p.build(bevel=0.0)

# Pointer: white triangle pointing left at the scale edge, modelled at mid-scale (angle 0). Its origin is
# the pivot (0, 0, ZC); the Godot script rotates it about X across the scale.
tip_x = SC_X1 + 0.0015
r_ptr0, r_ptr1 = R - 0.0045, R - 0.0020
p = E.Part("Pointer", origin=(0.0, 0.0, ZC))
tri = [(tip_x, 0.0), (tip_x + 0.0075, -0.0042), (tip_x + 0.0075, 0.0042)]
vb = [p.v((x, y, ZC + r_ptr0)) for x, y in tri]
vf = [p.v((x, y, ZC + r_ptr1)) for x, y in tri]
p.face(list(reversed(vb)), white)
p.face(vf, white)
for i in range(3):
    p.face([vb[i], vb[(i + 1) % 3], vf[(i + 1) % 3], vf[i]], white)
p.build(bevel=0.0)

p = E.Part("Glass")
band(p, -W / 2 + RAIL, W / 2 - RAIL, A_W0, A_W1, R - 0.0003, glass, N)
p.build(bevel=0.0)

E.save("edgewise_meter")
# The scale texture spans SB0..SB1; the drawn scale spans 4.5 %..95.5 % of it (edgewise_meter.gd _y_of).
print("SCREW", cy, cz, math.degrees(a_s))
print("POINTER_A0", SB0 + 0.045 * (SB1 - SB0), "POINTER_A1", SB1 - 0.045 * (SB1 - SB0))
