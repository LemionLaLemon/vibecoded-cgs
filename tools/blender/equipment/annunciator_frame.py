"""Annunciator box frame (ANN PANEL P603-A8, photos 2026-05-01-08-34-41-856 and the A8 close-up): a flat
black box standing 28 mm proud of the panel, 20 mm border on the top and sides and a 40 mm bottom border
that carries the nameplate, softly rounded corners, and a black grid with 6 mm gaps between the cream
windows (70 x 55 mm pitch). One .blend per size: annunciator_frame_<R>x<C>.blend. The windows are
annunciator_tile instances placed by annunciator_box.gd."""
import os
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

PX, PY = 0.070, 0.055
BORDER = 0.020
BORDER_BOTTOM = 0.040
DEPTH = 0.028
SIZES = [(6, 8), (4, 6), (3, 4)]

for rows, cols in SIZES:
    E.reset()
    black = E.material("Frame_Black", "#121213", rough=0.55)
    W = cols * PX + 2 * BORDER
    H = rows * PY + BORDER + BORDER_BOTTOM
    cy = (BORDER_BOTTOM - BORDER) / 2.0      # box centre sits below the window grid centre
    p = E.Part("Housing")
    p.rbox(0, -cy, W, H, 0.0, DEPTH, 0.006, black, segs=4)
    p.build(bevel=0.002, segments=3)
    out = os.path.join(E.ROOT, "mcr", "equipment", "annunciator_frame")
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "annunciator_frame_%dx%d.blend" % (rows, cols)), compress=False)
    print("SAVED annunciator_frame_%dx%d" % (rows, cols))
