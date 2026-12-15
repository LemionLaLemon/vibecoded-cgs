"""GE SB-1 control switch with pistol-grip handle (user photo GE_SB-1_Rotary-Cam-Switch_Pistol-Grip*.png;
RFW TURBINE A, photo 2026-05-01-08-34-41-856): black escutcheon 64 x 72 mm with aluminium side brackets
and screw heads, round hub, black tapered pistol handle (Handle rotates about Z)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
black = E.material("Black", "#131415", rough=0.4)
alu = E.material("Aluminium", "#B7BBBE", metal=0.7, rough=0.35)
screw = E.material("Screw", "#8D9093", metal=0.8, rough=0.35)
p = E.Part("Escutcheon")
p.rbox(0, 0, 0.064, 0.072, 0.0, 0.006, 0.004, black, segs=2, bevel=0.001)
for sx in (-1, 1):
    p.box(sx * 0.032 - 0.004, -0.040, 0.0, sx * 0.032 + 0.004, 0.040, 0.010, alu)
for sx, sy in ((-1, 1), (1, -1), (-1, -1), (1, 1)):
    p.lathe([(0.0035, 0.006), (0.0035, 0.008), (0.0, 0.0085)], 10, screw, centre=(sx * 0.020, sy * 0.025))
p.lathe([(0.013, 0.006), (0.013, 0.012), (0.011, 0.014), (0.0, 0.014)], 24, black)
p.build()
p = E.Part("Handle", origin=(0, 0, 0.014))
c8 = []
for z in (0.014, 0.032):
    for x, y in ((-0.010, 0.010), (-0.006, -0.055), (0.006, -0.055), (0.010, 0.010)):
        c8.append((x, y, z))
c8 = c8[0:4][::-1] + c8[4:8][::-1]
p.hexa(c8, black)
p.lathe([(0.010, 0.014), (0.010, 0.032), (0.0, 0.033)], 16, black, centre=(0, 0.010))
p.build(smooth_deg=45.0)
E.save("pistol_grip_switch")
