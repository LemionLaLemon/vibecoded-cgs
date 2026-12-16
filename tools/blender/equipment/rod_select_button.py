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
silver = E.material("Base_Silver", "#B9BCBE", metal=0.7, rough=0.35)
# Close-up 08-34-31: thick black housing (about 80 % of the pitch) standing on a thin bright base
# plate, with a small recessed white lens (about 58 % of the pitch).
p = E.Part("Housing")
p.rbox(0, 0, 0.025, 0.023, 0.0015, 0.012, 0.0025, black, segs=2, bevel=0.0012)
p.build()
p = E.Part("Base")
p.rbox(0, -0.0005, 0.0272, 0.0252, 0.0, 0.0016, 0.0015, silver, segs=2)
p.build(bevel=0.0003)
p = E.Part("Lens")
p.rbox(0, 0.0, 0.0195, 0.0175, 0.0112, 0.0124, 0.001, lens, segs=2)
p.build(bevel=0.0003)
E.save("rod_select_button")
