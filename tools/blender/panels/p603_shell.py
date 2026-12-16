"""H13-P603 benchboard shell (reactor control), from photos 2026-05-01-08-34-28-786, 08-34-31-968 and
08-34-41-856 and the 1981 floor plan (front 161 px = 2.45 m, depth 105 px = 1.60 m at 20 px/ft; 45 deg
turns at both ends). Scale from the 144 mm DX1000 recorders on the board: 639 px/m in photo 08-34-31.

Panel frame: origin on the floor under the middle of the desk front edge; X to the operator's right,
Y up, Z towards the operator. Desk front 0.92 m with a rounded stainless nosing, desk 0.63 m deep
rising 6 deg to 1.01 m, vertical section 1.45 m tall leaning back 3 deg to 2.47 m. The camera of
photo 08-34-28 was recovered from the DX1000 homography; the desk plane then comes from the rod
select lattice (square 30.2 mm pitch, desk-to-face angle 99 deg). See mcr/panels/p603/p603.gd. Ends are mitred at
22.5 deg so the board meets P602 and Board A at the floor-plan corners.

Also modelled here (panel-specific, positions shared with mcr/panels/p603/p603.gd): the lower-front
door leaves and handles, the stainless pull-out shelf under the nosing (photo 08-34-41), the CRT
insert plate on the vertical, the black legend strips and the pink manual-scram plates on the desk.
Saves mcr/panels/p603/p603_shell.blend.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

L = 2.45
DEPTH = 1.60
MITRE = math.tan(math.radians(22.5))

PROFILE = [
    (0.10, 0.00), (0.10, 0.10), (0.045, 0.10), (0.045, 0.90),
    # slim rounded chrome lip along the desk front (photo 08-34-31 and the operator photos), 44 mm tall
    (0.040, 0.902), (0.022, 0.905), (0.008, 0.912), (0.002, 0.924), (0.006, 0.936), (0.022, 0.943), (0.045, 0.946),
    (0.07, 0.946), (0.697, 1.012),           # desk surface: 0.63 m deep, 6 deg (20.8 x 30.2 mm lattice pitches)
    (0.712, 1.020),                          # small step at the junction
    (0.788, 2.468),                          # vertical face, 1.45 m, 3 deg lean (desk-to-face angle 99 deg)
    (0.80, 2.49), (DEPTH, 2.49), (DEPTH, 0.0),
]
MATS = ["kick", "kick", "lower"] + ["steel"] * 8 + ["paint"] * 6 + [None]

DESK_FRONT = Vector((0.07, 0.946))
DESK_BACK = Vector((0.697, 1.012))
VERT_BASE = Vector((0.712, 1.020))
VERT_TOP = Vector((0.788, 2.468))

E.reset()
mats = {
    "paint": E.material("Panel_Paint", "#9EC3C5", rough=0.55),
    "lower": E.material("Panel_Lower", "#83BDC2", rough=0.6),
    "kick": E.material("Kick_Dark", "#2B3034", rough=0.7),
    "steel": E.material("Nosing_Steel", "#C9CDD0", metal=0.85, rough=0.18),
    "insert": E.material("Insert_Paint", "#AACFD0", rough=0.5),
    "strip": E.material("Strip_Black", "#151517", rough=0.45),
    "pink": E.material("Scram_Pink", "#D4566A", rough=0.45),
}


def face_point(face, x, a, lift=0.0):
    """Point on the desk (a = d from the junction towards the operator) or the vertical (a = h up the face)."""
    if face == "desk":
        up = (DESK_BACK - DESK_FRONT).normalized()
        base = DESK_BACK - up * a
    else:
        up = (VERT_TOP - VERT_BASE).normalized()
        base = VERT_BASE + up * a
    n = Vector((-up.y, up.x)) * -1.0    # outward normal in (d, y): towards the operator and up
    n = Vector((-up.y, up.x)) if n.x > 0 else Vector((up.y, -up.x))
    p = base + n * lift
    return Vector((x, p.y, -p.x))


def plate_on(part, face, x0, x1, a0, a1, t, mat):
    """Raised plate of thickness t on a face, spanning x0..x1 and a0..a1 (face coordinates)."""
    c = []
    for lift in (0.0, t):
        for x, a in ((x0, a0), (x1, a0), (x1, a1), (x0, a1)):
            c.append(face_point(face, x, a, lift))
    # ensure counter-clockwise seen from the outward side: for the desk a grows towards the operator
    if face == "desk":
        c = [c[3], c[2], c[1], c[0], c[7], c[6], c[5], c[4]]
    part.hexa(c, mat)


p = E.Part("Shell")
half = L / 2
left = [p.v((-(half + d * MITRE), y, -d)) for d, y in PROFILE]
right = [p.v((half + d * MITRE, y, -d)) for d, y in PROFILE]
n = len(PROFILE)
for k in range(n):
    m = MATS[k]
    if m is None:
        continue
    k2 = (k + 1) % n
    p.face([left[k], right[k], right[k2], left[k2]], mats[m])
p.face(list(reversed(left)), mats["paint"])
p.face(right, mats["paint"])
p.build(smooth_deg=25.0, bevel=0.006, segments=3)

# Lower front: three door leaves standing 4 mm proud with recessed-look gaps, a chrome handle each,
# and the stainless pull-out shelf across the middle just under the nosing.
p = E.Part("LowerDoors")
gap = 0.006
for k in range(3):
    x0 = -half + 0.03 + k * (L - 0.06) / 3 + gap / 2
    x1 = -half + 0.03 + (k + 1) * (L - 0.06) / 3 - gap / 2
    if k == 1:
        p.box(x0, 0.14, -0.045, x1, 0.66, -0.041, mats["lower"])
    else:
        p.box(x0, 0.14, -0.045, x1, 0.76, -0.041, mats["lower"])
p.build(bevel=0.003)
p = E.Part("DoorHandles")
for k in (0, 2):
    x = -half + 0.03 + (k + 0.5) * (L - 0.06) / 3 + (0.30 if k == 0 else -0.30)
    p.box(x - 0.006, 0.58, -0.041, x + 0.006, 0.70, -0.025, mats["steel"])
p.build(bevel=0.002)
p = E.Part("PullOutShelf")
sx0, sx1 = -half + 0.03 + (L - 0.06) / 3 + 0.003, -half + 0.03 + 2 * (L - 0.06) / 3 - 0.003
p.box(sx0, 0.68, -0.045, sx1, 0.785, -0.030, mats["steel"])
p.box(-0.12, 0.70, -0.030, 0.12, 0.72, -0.022, mats["kick"])      # recessed pull
p.build(bevel=0.003)

# Panel inserts (same coordinates as p603.gd).
# Equipment coordinates are measured from the full-core display centre, which sits 0.18 m left of the
# board centre (the board runs 1.70 m right of it and 1.34 m left at the vertical base; photos 08-34-31,
# 08-34-41). EQUIP_X converts them to shell coordinates; mcr/panels/p603/p603.gd uses the same offset.
EQUIP_X = -0.18
p = E.Part("Inserts")
plate_on(p, "vertical", -0.165 + EQUIP_X, 0.185 + EQUIP_X, 0.21, 0.50, 0.004, mats["insert"])     # CRT insert
plate_on(p, "desk", -0.44 + EQUIP_X, -0.325 + EQUIP_X, 0.10, 0.57, 0.003, mats["strip"])         # STABILIZER VALVES strip
plate_on(p, "desk", 0.322 + EQUIP_X, 0.432 + EQUIP_X, 0.105, 0.575, 0.003, mats["strip"])        # RDCS STATUS strip
for cx in (-0.60, 0.60):
    plate_on(p, "desk", cx - 0.12 + EQUIP_X, cx + 0.12 + EQUIP_X, 0.045, 0.135, 0.002, mats["pink"])  # manual scram plates
p.build(bevel=0.0015)

out = os.path.join(E.ROOT, "mcr", "panels", "p603")
os.makedirs(out, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "p603_shell.blend"), compress=False)
print("SAVED p603_shell")
