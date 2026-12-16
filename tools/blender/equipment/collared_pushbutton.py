"""Reactor manual scram pushbutton with a red anodised collar (P603 REACTOR SCRAM LOGIC A1/B1, photo
2026-05-01-08-34-28-786). Collar tube 46 mm outside, 38 mm inside, 30 mm tall, copper-red anodised; red button recessed inside."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
red = E.material("Collar_Red", "#7A3A2E", metal=0.75, rough=0.3)
red_in = E.material("Collar_Inner", "#4A2019", metal=0.5, rough=0.5)
btn = E.material("Button_Red", "#6E1410", rough=0.4)
p = E.Part("Collar")
p.lathe([(0.026, 0.0), (0.026, 0.004), (0.023, 0.005), (0.023, 0.028), (0.022, 0.030),
         (0.019, 0.030), (0.019, 0.008)], 40, red, mats=[red, red, red, red, red, red_in], cap_mat=red_in)
p.build(smooth_deg=40.0)
p = E.Part("Button", origin=(0, 0, 0.008))
p.lathe([(0.017, 0.008), (0.017, 0.013), (0.015, 0.0155), (0.0, 0.016)], 32, btn)
p.build(smooth_deg=40.0)
E.save("collared_pushbutton")
