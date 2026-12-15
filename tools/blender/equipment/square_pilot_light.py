"""Square jewel pilot light (amber, RFW TURBINE A / RFW control, photo 2026-05-01-08-34-41-856):
chrome base 30 mm, faceted square lens 26 mm standing 18 mm proud (Lens recoloured in Godot)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
chrome = E.material("Chrome", "#D7D9DB", metal=0.6, rough=0.2)
lens = E.material("Lens", "#E0701E", rough=0.2)
p = E.Part("Base")
p.rbox(0, 0, 0.030, 0.030, 0.0, 0.005, 0.003, chrome, segs=2)
p.build()
p = E.Part("Lens")
p.rbox(0, 0, 0.026, 0.026, 0.005, 0.021, 0.002, lens, segs=1, bevel=0.004)
p.build(smooth_deg=20.0)
E.save("square_pilot_light")
