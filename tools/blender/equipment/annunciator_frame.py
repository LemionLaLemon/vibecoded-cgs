"""Annunciator box frame (ANN PANEL P603-A8 style, photo 2026-05-01-08-34-41-856): deep black housing with
rounded edges, a chamfered border and a grid of mullions forming one recessed pocket per window (70 x 55 mm
pitch). One .blend per size used on the boards: mcr/equipment/annunciator_frame/annunciator_frame_<R>x<C>.blend.
Window lenses are annunciator_tile instances placed by annunciator_box.gd."""
import os
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

PX, PY = 0.070, 0.055
BORDER = 0.018
DEPTH = 0.070
MULLION = 0.006
SIZES = [(6, 8), (4, 6), (3, 4)]

for rows, cols in SIZES:
    E.reset()
    black = E.material("Frame_Black", "#101011", rough=0.5)
    inner = E.material("Pocket_Black", "#1A1A1B", rough=0.7)
    W = cols * PX + 2 * BORDER
    H = rows * PY + 2 * BORDER
    p = E.Part("Housing")
    p.rbox(0, 0, W, H, 0.0, DEPTH - 0.012, 0.010, black, segs=3)
    # pocket floor
    p.box(-W / 2 + BORDER, -H / 2 + BORDER, DEPTH - 0.0125, W / 2 - BORDER, H / 2 - BORDER, DEPTH - 0.012, inner)
    p.build(bevel=0.003, segments=3)
    p = E.Part("Border")
    o = E.rounded_rect(0, 0, W, H, 0.010, 3)
    i = E.rounded_rect(0, 0, W - 2 * BORDER + 0.002, H - 2 * BORDER + 0.002, 0.001, 3)
    vo0 = [p.v((x, y, DEPTH - 0.012)) for x, y in o]
    vo1 = [p.v((x, y, DEPTH)) for x, y in o]
    vi1 = [p.v((x, y, DEPTH)) for x, y in i]
    vi0 = [p.v((x, y, DEPTH - 0.012)) for x, y in i]
    n = len(o)
    for k in range(n):
        k2 = (k + 1) % n
        p.face([vo0[k], vo0[k2], vo1[k2], vo1[k]], black)
        p.face([vo1[k], vo1[k2], vi1[k2], vi1[k]], black)
        p.face([vi1[k], vi1[k2], vi0[k2], vi0[k]], black)
    p.build(bevel=0.0025, segments=3)
    p = E.Part("Mullions")
    x0, y0 = -W / 2 + BORDER, -H / 2 + BORDER
    for c in range(1, cols):
        x = x0 + c * PX
        p.box(x - MULLION / 2, y0, DEPTH - 0.012, x + MULLION / 2, -y0, DEPTH - 0.002, black)
    for r in range(1, rows):
        y = y0 + r * PY
        p.box(x0, y - MULLION / 2, DEPTH - 0.012, -x0, y + MULLION / 2, DEPTH - 0.002, black)
    p.build(bevel=0.0012)
    out = os.path.join(E.ROOT, "mcr", "equipment", "annunciator_frame")
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "annunciator_frame_%dx%d.blend" % (rows, cols)), compress=False)
    print("SAVED annunciator_frame_%dx%d" % (rows, cols))
