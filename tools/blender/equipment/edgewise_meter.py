"""GE type 180 vertical edgewise meter as on P603 (SRM LEVEL / PERIOD, photo 2026-05-01-08-56-44-150).

Front 46 x 162 mm. Grey case, ribbed light-grey top cap, grey bottom cap with a zero-adjust screw,
black window. In the window: a convex white drum scale on the left (ticks on its right edge), a black
gap where the white pointer triangle travels, and a narrow white strip on the right carrying the unit
text (e.g. COUNTS PER SECOND). Scale and unit faces are UV-mapped 0..1 for viewport textures in Godot.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

W, H = 0.046, 0.162
TOP_H, BOT_H = 0.017, 0.016
WIN_Y0, WIN_Y1 = -H / 2 + BOT_H, H / 2 - TOP_H

E.reset()
case = E.material("Case_Grey", "#8E9499", rough=0.55)
cap = E.material("Cap_LightGrey", "#CDD0D2", rough=0.45)
cap_lo = E.material("Cap_Grey", "#A7ABAE", rough=0.5)
black = E.material("Window_Black", "#0C0C0D", rough=0.6)
chrome = E.material("Screw_Chrome", "#D8DADC", metal=0.9, rough=0.25)
white = E.material("Pointer_White", "#F4F4F0", rough=0.4)
scale = E.material("Scale", "#F2F2EC", rough=0.45)
unit = E.material("UnitStrip", "#F2F2EC", rough=0.45)
glass = E.material("Glass", "#DDE6EA", rough=0.05, alpha=0.12)

p = E.Part("Case")
p.box(-W / 2, -H / 2, 0.0, W / 2, H / 2, 0.012, case)
# side rails of the window
p.box(-W / 2, WIN_Y0, 0.012, -W / 2 + 0.0025, WIN_Y1, 0.021, case)
p.box(W / 2 - 0.0025, WIN_Y0, 0.012, W / 2, WIN_Y1, 0.021, case)
p.build()

p = E.Part("TopCap")
p.box(-W / 2, WIN_Y1, 0.012, W / 2, H / 2, 0.022, cap)
for k in range(6):   # horizontal ribs
    y = WIN_Y1 + 0.0025 + k * 0.0024
    p.box(-W / 2 + 0.0008, y, 0.022, W / 2 - 0.0008, y + 0.0011, 0.0228, cap)
p.build()

p = E.Part("BottomCap")
p.box(-W / 2, -H / 2 + 0.005, 0.012, W / 2, WIN_Y0, 0.022, cap_lo)
p.box(-W / 2, -H / 2, 0.012, W / 2, -H / 2 + 0.005, 0.020, case)
p.build()

p = E.Part("ZeroScrew")
p.lathe([(0.0034, 0.022), (0.0034, 0.0235), (0.0028, 0.0245), (0.0, 0.0247)], 16, chrome,
        centre=(0.0, -H / 2 + 0.0105))
p.box(-0.0028, -H / 2 + 0.0101, 0.0244, 0.0028, -H / 2 + 0.0109, 0.0249, black)
p.build()

p = E.Part("Window")
p.quad([(-W / 2 + 0.0025, WIN_Y0, 0.0125), (W / 2 - 0.0025, WIN_Y0, 0.0125),
        (W / 2 - 0.0025, WIN_Y1, 0.0125), (-W / 2 + 0.0025, WIN_Y1, 0.0125)], black)
p.build()

SC_X0, SC_X1 = -W / 2 + 0.004, -W / 2 + 0.025
p = E.Part("Scale")
p.cylinder_band(SC_X0, SC_X1, WIN_Y0 + 0.002, WIN_Y1 - 0.002, 0.013, 0.005, 8, scale)
p.build()

p = E.Part("UnitStrip")
p.cylinder_band(W / 2 - 0.0125, W / 2 - 0.004, WIN_Y0 + 0.002, WIN_Y1 - 0.002, 0.013, 0.0015, 3, unit)
p.build()

# Pointer: white triangle pointing left at the scale edge. Origin at its tip, at the bottom of travel;
# the Godot script moves it along Y between POINTER_Y0 and POINTER_Y1 (see edgewise_meter.gd).
tip_x = SC_X1 + 0.0015
y0 = WIN_Y0 + 0.008
p = E.Part("Pointer", origin=(tip_x, y0, 0.0))
a, b, c = (tip_x, y0, 0.0), (tip_x + 0.0065, y0 + 0.0035, 0.0), (tip_x + 0.0065, y0 - 0.0035, 0.0)
vb = [p.v((x, y, 0.0135)) for x, y, _ in (a, c, b)]
vf = [p.v((x, y, 0.0165)) for x, y, _ in (a, c, b)]
p.face(list(reversed(vb)), white)
p.face(vf, white)
for i in range(3):
    p.face([vb[i], vb[(i + 1) % 3], vf[(i + 1) % 3], vf[i]], white)
p.build()

p = E.Part("Glass")
p.cylinder_band(-W / 2 + 0.0025, W / 2 - 0.0025, WIN_Y0, WIN_Y1, 0.0205, 0.002, 6, glass)
p.build()

E.save("edgewise_meter")
print("POINTER_Y0", y0, "POINTER_Y1", WIN_Y1 - 0.008)
