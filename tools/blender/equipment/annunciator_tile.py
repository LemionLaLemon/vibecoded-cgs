"""One annunciator window lens (P603-A8, photo 2026-05-01-08-34-41-856): cream pillow lens 60 x 45 mm with
softly rounded edges, sitting in an annunciator_frame pocket on a 70 x 55 mm pitch. Legend in Godot."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
lens = E.material("Lens", "#EAE2C6", rough=0.35)
p = E.Part("Lens")
p.rbox(0.0, 0.0, 0.0615, 0.0465, 0.0, 0.009, 0.005, lens, segs=4, bevel=0.0025)
p.build(bevel=0.0015, segments=3)
E.save("annunciator_tile")
