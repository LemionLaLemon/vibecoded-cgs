"""GE SBM control switch with the pistol-grip (inverted L) handle used on the CGS benchboards (GLAND STEAM
CONDENSER EXHAUSTER AR-EX-1A/1B, photos 2026-05-01-09-19-48-014 and 09-19-56-549; also the desk switches in
the user's P601/P603 floor photo). Measured against the 72 mm base in those photos:
  base: matte textured black moulding 72 x 72 x 6 mm, 8 mm corner radius, with a raised octagonal relief
        (1 mm ridge) round the shaft and four big domed slotted screws (11 mm) in the corners;
  hub: bright steel collar 13 mm round the shaft, a white pointer ring with a tab at the foot of the post;
  post: round, 19 mm diameter, rising to 54 mm above the panel;
  grip: a rounded block 20 mm wide x 24 mm tall on top of the post, reaching 70 mm out from the post axis
        and 12 mm behind it, with a gusset under the junction (the "pistol" heel seen end-on in 09-19-56).
Handle rotates about Z; the grip points along +Y at the middle position."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
base_mat = E.material("Base_Black", "#17181A", rough=0.78)
black = E.material("Handle_Black", "#0F1011", rough=0.33)
steel = E.material("Collar_Steel", "#B8BBBE", metal=0.85, rough=0.28)
white = E.material("Pointer_White", "#ECECE8", rough=0.4)
slot = E.material("Slot", "#050505", rough=0.8)

B = 0.072
T = 0.006
p = E.Part("Base")
p.rbox(0, 0, B, B, 0.0, T, 0.008, base_mat, segs=4, bevel=0.0015)


def octagon(rx, ry, cy=0.0):
    pts = []
    for k in range(8):
        a = math.pi / 8 + k * math.pi / 4
        pts.append((rx * math.cos(a), cy + ry * math.sin(a)))
    return pts


# raised octagonal relief ridge (outline only, as in the photo)
oo, oi = octagon(0.0275, 0.0265, -0.002), octagon(0.0245, 0.0235, -0.002)
vo0 = [p.v((x, y, T)) for x, y in oo]
vo1 = [p.v((x, y, T + 0.001)) for x, y in oo]
vi1 = [p.v((x, y, T + 0.001)) for x, y in oi]
vi0 = [p.v((x, y, T)) for x, y in oi]
for k in range(8):
    k2 = (k + 1) % 8
    p.face([vo0[k], vo0[k2], vo1[k2], vo1[k]], base_mat)
    p.face([vo1[k], vo1[k2], vi1[k2], vi1[k]], base_mat)
    p.face([vi1[k], vi1[k2], vi0[k2], vi0[k]], base_mat)
p.build(bevel=0.0005)

# domed screws
p = E.Part("Screws")
for sx in (-1, 1):
    for sy in (-1, 1):
        cx, cy = sx * 0.0265, sy * 0.0265
        prof = [(0.0055, T)] + [(0.0055 * math.cos(t), T + 0.0038 * math.sin(t))
                                for t in [i * (math.pi / 2) / 6 for i in range(1, 7)]]
        prof[-1] = (0.0, prof[-1][1])
        p.lathe(prof, 18, base_mat, centre=(cx, cy))
p.build(bevel=0.0, smooth_deg=80.0)

p = E.Part("ScrewSlots")
for sx in (-1, 1):
    for sy in (-1, 1):
        cx, cy = sx * 0.0265, sy * 0.0265
        a = math.radians(35 * sx * sy)
        ux, uy = math.cos(a), math.sin(a)
        L, W = 0.0045, 0.0005
        q = [(cx - ux * L - uy * W, cy - uy * L + ux * W), (cx + ux * L - uy * W, cy + uy * L + ux * W),
             (cx + ux * L + uy * W, cy + uy * L - ux * W), (cx - ux * L + uy * W, cy - uy * L - ux * W)]
        for x, y in q:
            pass
        zc = T + 0.0039
        p.face([p.v((x, y, zc - 0.0012 * ((x - cx) ** 2 + (y - cy) ** 2) / L ** 2)) for x, y in reversed(q)], slot)
p.build(bevel=0.0)

p = E.Part("Collar")
p.lathe([(0.0065, T), (0.0065, T + 0.004), (0.0058, T + 0.0048), (0.0, T + 0.0048)], 24, steel)
p.build(bevel=0.0003)

H0 = T + 0.0048          # foot of the handle
p = E.Part("Handle", origin=(0, 0, H0))
# white pointer ring with a tab towards +Y (the legend side)
ring = []
for k in range(28):
    a = 2 * math.pi * k / 28
    r = 0.0108
    da = (a - math.pi / 2 + math.pi) % (2 * math.pi) - math.pi
    if abs(da) < 0.55:
        r = 0.0108 + 0.008 * (1.0 - abs(da) / 0.55)
    ring.append((r * math.cos(a), r * math.sin(a)))
bot = [p.v((x, y, H0)) for x, y in ring]
top = [p.v((x, y, H0 + 0.0015)) for x, y in ring]
for k in range(len(ring)):
    k2 = (k + 1) % len(ring)
    p.face([bot[k], bot[k2], top[k2], top[k]], white)
p.face(top, white)
p.face(list(reversed(bot)), white)
R = 0.0095
P1 = 0.054               # post top / grip underside
GT = 0.078               # grip top
p.lathe([(R * 0.96, H0 + 0.0015), (R, H0 + 0.004), (R, P1 + 0.004), (0.0, P1 + 0.004)], 28, black)


def section(y, half_w, z0, z1, r=0.0045, n=5):
    """Rounded rectangle in the XZ plane at y (corner radius r)."""
    pts = []
    corners = [(half_w - r, z1 - r, 0.0), (-half_w + r, z1 - r, 90.0), (-half_w + r, z0 + r, 180.0), (half_w - r, z0 + r, 270.0)]
    for cx, cz, a0 in corners:
        for i in range(n + 1):
            a = math.radians(a0 + 90.0 * i / n)
            pts.append((cx + r * math.cos(a), y, cz + r * math.sin(a)))
    return pts


HW = 0.010
rings = []
# rounded back end
for y, inset in ((-0.0125, 0.0045), (-0.0118, 0.0022), (-0.0102, 0.0006), (-0.0085, 0.0)):
    rings.append(section(y, HW - inset, P1 + inset * 0.6, GT - inset, r=max(0.0045 - inset * 0.5, 0.002)))
# body with the gusset under the post junction
for y, zb in ((-0.004, P1 - 0.008), (0.004, P1 - 0.008), (0.012, P1 - 0.004), (0.020, P1 - 0.001),
              (0.030, P1), (0.050, P1 + 0.0005), (0.064, P1 + 0.001)):
    rings.append(section(y, HW, zb, GT))
# rounded free end
for y, inset in ((0.0675, 0.0006), (0.0692, 0.0022), (0.070, 0.0045)):
    rings.append(section(y, HW - inset, P1 + 0.001 + inset * 0.6, GT - inset, r=max(0.0045 - inset * 0.5, 0.002)))
p.loft(rings, black)
p.build(bevel=0.0, smooth_deg=50.0)
E.save("j_handle_switch")
