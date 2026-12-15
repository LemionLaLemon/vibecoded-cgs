"""H13-P603 benchboard shell (reactor control), from photos 2026-05-01-08-34-28-786, 08-34-31-968 and
08-34-41-856 and the 1981 floor plan (front 161 px = 2.45 m, depth 105 px = 1.60 m at 20 px/ft; 45 deg
turns at both ends). Scale from the 144 mm DX1000 recorders on the board: 639 px/m in photo 08-34-31.

Panel frame: origin on the floor under the middle of the desk front edge; X to the operator's right,
Y up, Z towards the operator. Desk front 0.92 m with a rounded stainless nosing, desk 0.72 m deep
rising to 1.085 m, vertical section 1.36 m tall leaning back 6 deg to 2.46 m. Ends are mitred at 22.5 deg so the board meets P602 and
Board A at the floor-plan corners. Saves mcr/panels/p603/p603_shell.blend.
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

L = 2.45
DEPTH = 1.60
MITRE = math.tan(math.radians(22.5))

# (back distance d from the desk front, height y): kick, lower front, nosing, desk, vertical, top, back
PROFILE = [
    (0.10, 0.00), (0.10, 0.10), (0.045, 0.10), (0.045, 0.85),
    (0.020, 0.865), (0.004, 0.880), (0.0, 0.900), (0.004, 0.920), (0.020, 0.935), (0.045, 0.942),
    (0.07, 0.945), (0.79, 1.085),            # desk surface
    (0.81, 1.100),                           # small step at the junction
    (0.953, 2.460),                          # vertical face (6 deg lean)
    (0.98, 2.490), (DEPTH, 2.490), (DEPTH, 0.0),
]
MATS = ["kick", "kick", "lower", "steel", "steel", "steel", "steel", "steel", "steel", "steel",
        "paint", "paint", "paint", "paint", "paint", "paint", None]

E.reset()
mats = {
    "paint": E.material("Panel_Paint", "#8CC6CB", rough=0.55),
    "lower": E.material("Panel_Lower", "#7EB7BC", rough=0.6),
    "kick": E.material("Kick_Dark", "#2B3034", rough=0.7),
    "steel": E.material("Nosing_Steel", "#C7CBCE", metal=0.6, rough=0.25),
}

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
p.build(smooth_deg=30.0)

# Lower-front door panels: shallow seams every ~0.88 m
p = E.Part("LowerSeams")
for k in range(1, 3):
    x = -half + k * L / 3
    p.box(x - 0.003, 0.14, -0.045, x + 0.003, 0.82, -0.043, mats["kick"])
p.build()

out = os.path.join(E.ROOT, "mcr", "panels", "p603")
os.makedirs(out, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "p603_shell.blend"), compress=False)
print("SAVED p603_shell")
