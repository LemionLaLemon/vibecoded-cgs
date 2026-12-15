"""GE type SBM breaker control switch with pistol-grip handle (user photo
GE_SB-1_Rotary-Cam-Switch_Pistol-Grip.png, "BREAKER CONTROL"): square black escutcheon 70 mm with a
bright inset rim, engraved legends (BREAKER CONTROL across the top, TRIP left, CLOSE right; added in
Godot), a fan-shaped target-flag window at the top centre (Flag part, green/red), two slotted screws
upper left/right and two plain holes lower left/right, a black hub, and a long tapered black pistol
grip (100 mm, 22 mm wide at the hub to 13 mm at the tip) with a hole near the tip and a white pointer
on the hub pointing at the flag. Handle rotates about Z: hanging straight down is the normal position."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
black = E.material("Escutcheon_Black", "#141516", rough=0.4)
rim = E.material("Rim_Bright", "#C9CCCF", metal=0.6, rough=0.25)
dark = E.material("Recess", "#050505", rough=0.6)
flag = E.material("Flag", "#2FB35A", rough=0.35)
screw = E.material("Screw", "#9FA2A5", metal=0.6, rough=0.3)
handle = E.material("Handle_Black", "#0E0F10", rough=0.3)
white = E.material("Pointer_White", "#EDEDEA", rough=0.4)

S = 0.070
p = E.Part("Escutcheon")
p.rbox(0, 0, S, S, 0.0, 0.006, 0.006, black, segs=3, bevel=0.0012)
p.build(bevel=0.0008)

p = E.Part("Rim")
o = E.rounded_rect(0, 0, S - 0.006, S - 0.006, 0.004, 3)
i = E.rounded_rect(0, 0, S - 0.009, S - 0.009, 0.003, 3)
vo = [p.v((x, y, 0.0062)) for x, y in o]
vi = [p.v((x, y, 0.0062)) for x, y in i]
for k in range(len(o)):
    p.face([vo[k], vo[(k + 1) % len(o)], vi[(k + 1) % len(o)], vi[k]], rim)
p.build(bevel=0.0)

# Target flag window: fan-shaped (wider at the top) recess with the flag behind it
wy0, wy1 = 0.0165, 0.0262
win = [(-0.0045, wy0), (0.0045, wy0), (0.0085, wy1), (-0.0085, wy1)]
p = E.Part("FlagWindow")
top = [p.v((x, y, 0.0061)) for x, y in win]
bot = [p.v((x * 0.95, y, 0.0035)) for x, y in win]
for k in range(4):
    p.face([bot[k], bot[(k + 1) % 4], top[(k + 1) % 4], top[k]], dark)
p.build(bevel=0.0)
p = E.Part("Flag")
p.face([p.v((x * 0.95, y, 0.0036)) for x, y in win], flag)
p.build(bevel=0.0)

p = E.Part("Screws")
for sx in (-1, 1):
    cx, cy = sx * 0.0235, 0.017
    p.lathe([(0.0048, 0.006), (0.0048, 0.0068), (0.0040, 0.0080), (0.0, 0.0084)], 16, screw, centre=(cx, cy))
    a = math.radians(30 * sx)
    dx, dy = 0.0040 * math.cos(a), 0.0040 * math.sin(a)
    q = [(cx - dx - 0.0005 * math.sin(a), cy - dy + 0.0005 * math.cos(a)), (cx + dx - 0.0005 * math.sin(a), cy + dy + 0.0005 * math.cos(a)),
         (cx + dx + 0.0005 * math.sin(a), cy + dy - 0.0005 * math.cos(a)), (cx - dx + 0.0005 * math.sin(a), cy - dy - 0.0005 * math.cos(a))]
    p.face([p.v((x, y, 0.00845)) for x, y in reversed(q)], dark)
    p.lathe([(0.0028, 0.0061), (0.0028, 0.0045), (0.0, 0.0045)], 12, dark, centre=(sx * 0.0225, -0.021))
p.build(bevel=0.0)

HY = -0.002   # hub centre
p = E.Part("Hub")
p.lathe([(0.0085, 0.006), (0.0085, 0.0095), (0.0075, 0.0110), (0.0, 0.0112)], 24, black, centre=(0, HY))
p.build(bevel=0.0006)

# Pistol grip: lofted rounded sections from a rounded head above the hub down to the tip.
def section(y, w, t, z0):
    pts = []
    for k in range(12):
        a = 2 * math.pi * k / 12
        x = 0.5 * w * math.copysign(abs(math.cos(a)) ** 0.6, math.cos(a))
        z = z0 + 0.5 * t + 0.5 * t * math.copysign(abs(math.sin(a)) ** 0.6, math.sin(a))
        pts.append((x, y, z))
    return pts

p = E.Part("Handle", origin=(0, HY, 0.0))
# grip: slim at the hub, slightly fuller through the grip, tapering to the tip (photo proportions)
grip = [(0.000, 0.0095, 0.0105), (-0.012, 0.0100, 0.0110), (-0.040, 0.0120, 0.0120), (-0.068, 0.0130, 0.0125),
        (-0.088, 0.0118, 0.0115), (-0.100, 0.0095, 0.0095), (-0.104, 0.0060, 0.0060)]
p.loft([section(HY + dy, w, t, 0.0110) for dy, w, t in grip], handle, cap_start=False)
# white pointer continuing upward from the hub towards the flag window
ptr = [(0.000, 0.0095, 0.0105), (0.007, 0.0068, 0.0082), (0.013, 0.0038, 0.0062), (0.0185, 0.0010, 0.0045)]
p.loft([section(HY + dy, w, t, 0.0110) for dy, w, t in ptr], white, cap_start=False)
p.lathe([(0.0022, 0.0222), (0.0022, 0.0236), (0.0, 0.0236)], 14, dark, centre=(0, HY - 0.086))
p.build(bevel=0.0, smooth_deg=70.0)
E.save("sbm_switch")
