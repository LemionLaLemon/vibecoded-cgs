"""One rod select pushbutton (P603 desk matrix, photo 2026-05-01-08-34-28-786): black housing 26 mm square
with a white lens carrying the rod number. Coloured/lit per instance in rod_select_matrix.gd."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
# Rod select lattice pitch 30.2 mm (camera-matched desk plane, photo 08-34-28).
E.set_xy_scale(1.0)
black = E.material("Housing_Black", "#111214", rough=0.45)
lens = E.material("Lens", "#EDEDE8", rough=0.3)
p = E.Part("Housing")
p.rbox(0, 0, 0.026, 0.024, 0.0, 0.009, 0.002, black, segs=2, bevel=0.001)
p.build()
p = E.Part("Lens")
p.rbox(0, 0.0, 0.0225, 0.0205, 0.006, 0.0105, 0.0015, lens, segs=2)
p.build()
E.save("rod_select_button")
