"""Reactor mode switch on P603 (photo 2026-05-01-08-34-28-786): black square escutcheon with rounded
corners, knurled chrome lock cylinder, and a brass key lever (the Handle rotates about Z)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
# Measured 68 mm escutcheon (homography fit to photo 08-34-28).
E.set_xy_scale(0.85)
black = E.material("Escutcheon_Black", "#121314", rough=0.45)
chrome = E.material("Chrome", "#D9DBDD", metal=0.6, rough=0.2)
brass = E.material("Brass", "#C59A3A", metal=0.9, rough=0.28)
dark = E.material("Keyway", "#2A2A2A", rough=0.5)
white = E.material("Legend", "#E8E8E8", rough=0.5)

p = E.Part("Escutcheon")
p.rbox(0, 0, 0.080, 0.080, 0.0, 0.008, 0.008, black, segs=3, bevel=0.0015)
p.build()
p = E.Part("LockCylinder")
p.lathe([(0.020, 0.008), (0.020, 0.012), (0.017, 0.013), (0.017, 0.026), (0.015, 0.028), (0.0, 0.028)], 28,
        chrome, knurl_rows=(3,))
p.box(-0.0015, -0.007, 0.028, 0.0015, 0.007, 0.0285, dark)
p.build()
p = E.Part("Handle", origin=(0.0, 0.0, 0.028))
p.box(-0.004, -0.010, 0.028, 0.004, 0.010, 0.036, brass)          # key bow in the cylinder
# lever: brass rod running out to the left with a rounded end, as in the photo
p.cyl_axis((-0.004, 0.0, 0.033), (-0.060, -0.004, 0.033), 0.0045, 14, brass)
p.lathe([(0.0055, 0.0285), (0.0055, 0.0375), (0.0, 0.038)], 14, brass, centre=(-0.060, -0.004))
p.build()
E.save("mode_switch")
