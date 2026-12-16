"""One full-core-display indicator module (photo 2026-05-01-09-00-20-481): black square housing on a
36 mm pitch with a two-part lens (upper and lower legend halves, e.g. ACCUM over SCRAM, FULL IN over
FULL OUT, rod number over DRIFT). The lenses are coloured per instance in full_core_display.gd."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
# Sized against the DX1000 (photo 08-34-31): octagon ~0.88 m (chord 0.87 m in the 08-34-28 fit), modules on 26.2 mm pitch.
E.set_xy_scale(0.7215)
black = E.material("Housing_Black", "#0D0D0F", rough=0.45)
lens = E.material("Lens", "#DDDDDD", rough=0.25)
bezel = E.material("Bezel_Silver", "#A9ABAD", metal=0.7, rough=0.3)
p = E.Part("Housing")
p.rbox(0, 0, 0.034, 0.034, 0.0, 0.008, 0.003, black, segs=2, bevel=0.0012)
p.build()
# thin bright bezel round the lens window (the silver squares that outline every module in photo 08-34-31)
p = E.Part("Bezel")
o = E.rounded_rect(0, 0, 0.0272, 0.0272, 0.0015, 2)
i = E.rounded_rect(0, 0, 0.0244, 0.0244, 0.0008, 2)
vo = [p.v((x, y, 0.0086)) for x, y in o]
vi = [p.v((x, y, 0.0086)) for x, y in i]
for k in range(len(o)):
    p.face([vo[k], vo[(k + 1) % len(o)], vi[(k + 1) % len(o)], vi[k]], bezel)
p.build(bevel=0.0)
p = E.Part("LensTop")
p.quad([(-0.0118, 0.0005, 0.0083), (0.0118, 0.0005, 0.0083), (0.0118, 0.0118, 0.0083), (-0.0118, 0.0118, 0.0083)], lens)
p.build()
p = E.Part("LensBottom")
p.quad([(-0.0118, -0.0118, 0.0083), (0.0118, -0.0118, 0.0083), (0.0118, -0.0005, 0.0083), (-0.0118, -0.0005, 0.0083)], lens)
p.build()
E.save("rod_display_cell")
