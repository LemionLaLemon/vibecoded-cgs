"""Block of small square backlit indicators (SRM STATUS 2 x 3, IRM bypass 1 x 2, APRM/IRM bypass strip
6 x 1, CRD 4 x 6; photos 2026-05-01-08-56-44-150, 08-34-28-786): black moulded housing with rounded
edges, one recessed square window per indicator on a 22 mm pitch, frosted lens Lens_<i> (row-major).
One .blend per size: mcr/equipment/indicator_block/indicator_block_<C>x<R>.blend."""
import os
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

P = 0.022
SIZES = [(2, 3), (3, 2), (1, 2), (6, 1), (4, 6), (4, 2)]
for cols, rows in SIZES:
    E.reset()
    black = E.material("Housing_Black", "#121213", rough=0.45)
    lens = E.material("Lens", "#E6E4DA", rough=0.35)
    W, H = cols * P + 0.008, rows * P + 0.008
    p = E.Part("Housing")
    p.rbox(0, 0, W, H, 0.0, 0.012, 0.003, black, segs=3)
    p.build(bevel=0.0012, segments=2)
    p = E.Part("Mullions")
    for c in range(cols + 1):
        x = -cols * P / 2 + c * P
        p.box(x - 0.0015, -rows * P / 2, 0.012, x + 0.0015, rows * P / 2, 0.0145, black)
    for r in range(rows + 1):
        y = -rows * P / 2 + r * P
        p.box(-cols * P / 2, y - 0.0015, 0.012, cols * P / 2, y + 0.0015, 0.0145, black)
    p.build(bevel=0.0006)
    for r in range(rows):
        for c in range(cols):
            i = r * cols + c
            cx = (c - (cols - 1) / 2) * P
            cy = ((rows - 1) / 2 - r) * P
            p = E.Part("Lens_%d" % i)
            p.rbox(cx, cy, P - 0.004, P - 0.004, 0.011, 0.0135, 0.0015, lens, segs=2)
            p.build(bevel=0.0006)
    out = os.path.join(E.ROOT, "mcr", "equipment", "indicator_block")
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "indicator_block_%dx%d.blend" % (cols, rows)), compress=False)
    print("SAVED indicator_block_%dx%d" % (cols, rows))
