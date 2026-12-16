"""Bypass joystick switch (IRM BYPASS / APRM BYPASS on the P603 vertical, IRM joysticks on the CRD end of
the desk; photo 2026-05-01-08-34-31-968): black moulded octagonal escutcheon 56 mm across with a raised
octagonal boss, a knurled chrome collar and nut, and a steel lever on a ball pivot ending in a chrome
mushroom knob. The Handle part (lever and knob) pivots at the ball; Godot tilts it (joystick_switch.gd).
The lever is modelled straight out along +Z."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
black = E.material("Escutcheon_Black", "#141516", rough=0.5)
chrome = E.material("Chrome", "#D6D9DC", metal=0.95, rough=0.18)
steel = E.material("Lever_Steel", "#9EA2A6", metal=0.85, rough=0.3)


def octagon(r, z):
    return [(r * math.cos(math.pi / 8 + k * math.pi / 4), r * math.sin(math.pi / 8 + k * math.pi / 4), z) for k in range(8)]


p = E.Part("Escutcheon")
R0 = 0.028 / math.cos(math.pi / 8)
R1 = 0.020 / math.cos(math.pi / 8)
p.loft([octagon(R0, 0.0), octagon(R0, 0.003), octagon(R1 * 1.08, 0.0045), octagon(R1, 0.007)], black, cap_start=True, cap_end=True)
p.build(bevel=0.0006, smooth_deg=20.0)

p = E.Part("Collar")
# knurled ring then a smaller nut, all chrome
p.lathe([(0.0125, 0.007), (0.0125, 0.0155), (0.0110, 0.0165), (0.0085, 0.0165), (0.0085, 0.020), (0.0075, 0.021), (0.0, 0.021)],
        40, chrome, knurl_rows=(0,))
p.build(bevel=0.0003, smooth_deg=35.0)

PIV = 0.022
p = E.Part("Handle", origin=(0.0, 0.0, PIV))
prof = [(0.0, PIV - 0.0055)]
for i in range(1, 8):
    t = -math.pi / 2 + math.pi * i / 8
    prof.append((0.0065 * math.cos(t), PIV + 0.0065 * math.sin(t)))
prof += [(0.0034, PIV + 0.006), (0.0034, PIV + 0.044), (0.0045, PIV + 0.046), (0.0085, PIV + 0.048),
         (0.0090, PIV + 0.051), (0.0080, PIV + 0.0535), (0.0045, PIV + 0.0550), (0.0, PIV + 0.0553)]
p.lathe(prof, 28, steel, mats=None)
p.build(bevel=0.0, smooth_deg=50.0)
E.save("joystick_switch")
