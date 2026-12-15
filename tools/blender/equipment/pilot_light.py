"""GE CR104 pilot light (user photo GE_CR104_Pilot-Light_Red.png; desk photos 2026-05-01-08-34-41-856):
chrome hex locknut 30 mm across flats, chrome ring, ribbed domed lens 22 mm (Lens is recoloured in Godot)."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
chrome = E.material("Chrome", "#D7D9DB", metal=0.6, rough=0.2)
lens = E.material("Lens", "#C8201A", rough=0.25)
p = E.Part("Nut")
p.lathe([(0.0173, 0.0), (0.0173, 0.004)], 6, chrome, phase=math.pi / 6)
p.lathe([(0.0150, 0.004), (0.0150, 0.0075), (0.0135, 0.0085), (0.0115, 0.0085)], 32, chrome)
p.build()
p = E.Part("Lens")
prof = [(0.0115, 0.0085)]
for k in range(1, 10):
    a = k / 9 * math.pi / 2
    prof.append((0.0115 * math.cos(a), 0.0085 + 0.0135 * math.sin(a)))
prof[-1] = (0.0, prof[-1][1])
p.lathe(prof, 24, lens)
p.build(smooth_deg=60.0)
E.save("pilot_light")
