"""Valve / pump control switch as in the CGS desk photos (SEAL STEAM EVAP close-ups 2026-05-01-09-19-08-207,
09-19-11-262; RFW TURBINE A): knurled chrome collar 52 mm on a flanged base, dark insert, and a chrome
bat handle (Handle rotates about Z). The GEMCO catalogue picture was not used (user instruction)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
chrome = E.material("Chrome", "#D9DBDD", metal=0.6, rough=0.2)
dark = E.material("Insert", "#2C2E30", rough=0.45)
p = E.Part("Collar")
p.lathe([(0.030, 0.0), (0.030, 0.003), (0.028, 0.005)], 40, chrome)
p.lathe([(0.026, 0.005), (0.026, 0.020)], 56, chrome, knurl_rows=(0, 1))
p.lathe([(0.026, 0.020), (0.024, 0.022), (0.020, 0.022), (0.019, 0.019), (0.0, 0.019)], 40, chrome,
        mats=[chrome, chrome, dark, dark])
p.build(smooth_deg=40.0)
p = E.Part("Handle", origin=(0, 0, 0.019))
p.lathe([(0.009, 0.019), (0.009, 0.026), (0.0, 0.026)], 20, chrome)
c8 = []
for z in (0.024, 0.050):
    for x, y in ((-0.0055, -0.020), (0.0055, -0.020), (0.0055, 0.020), (-0.0055, 0.020)):
        c8.append((x, y, z))
p.hexa(c8, chrome)
p.box(-0.0065, -0.022, 0.048, 0.0065, 0.022, 0.053, chrome)
p.build(smooth_deg=30.0)
E.save("valve_control_switch")
