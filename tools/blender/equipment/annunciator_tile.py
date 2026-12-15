"""One annunciator window as in the P603/P601 annunciator boxes (photo 2026-05-01-08-34-41-856, ANN PANEL
P603-A8). Cream pillow lens 74 x 56 mm with rounded edges in a black cell; legend text added in Godot.
Pitch in a box is 84 x 66 mm (annunciator_box.gd)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
# Sized from ANN PANEL P603-A8 against the DX1000 (photo 08-34-41): 70 x 55 mm pitch.
E.set_xy_scale(0.8333)
black = E.material("Cell_Black", "#141414", rough=0.55)
lens = E.material("Lens", "#EAE2C6", rough=0.35)
p = E.Part("Cell")
p.box(-0.042, -0.033, 0.0, 0.042, 0.033, 0.004, black)
p.build()
p = E.Part("Lens")
p.rbox(0.0, 0.0, 0.074, 0.056, 0.004, 0.012, 0.006, lens, segs=3, bevel=0.003)
p.build(smooth_deg=50.0)
E.save("annunciator_tile")
