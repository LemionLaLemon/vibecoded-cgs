"""Reactor manual scram pushbutton with a red anodised collar (P603 REACTOR SCRAM LOGIC A1/B1, photo
2026-05-01-08-34-28-786). Collar tube 46 mm outside, 38 mm inside, 42 mm tall; red button recessed inside."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
red = E.material("Collar_Red", "#8E2A22", metal=0.6, rough=0.35)
red_in = E.material("Collar_Inner", "#5E1A15", metal=0.4, rough=0.5)
btn = E.material("Button_Red", "#B3231B", rough=0.35)
p = E.Part("Collar")
p.lathe([(0.026, 0.0), (0.026, 0.004), (0.023, 0.005), (0.023, 0.040), (0.022, 0.042),
         (0.019, 0.042), (0.019, 0.008)], 40, red, mats=[red, red, red, red, red, red_in], cap_mat=red_in)
p.build(smooth_deg=40.0)
p = E.Part("Button", origin=(0, 0, 0.008))
p.lathe([(0.017, 0.008), (0.017, 0.020), (0.015, 0.023), (0.0, 0.024)], 32, btn)
p.build(smooth_deg=40.0)
E.save("collared_pushbutton")
