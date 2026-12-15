"""J-handle control switch on a square base (REACTOR VESSEL LEVEL CONTROL, photo 2026-05-01-08-34-41-856;
AR-EX-1A/1B close-ups 2026-05-01-09-19-48-014): black base 70 mm with radiused corners and four bolt heads,
raised boss, black handle rising 70 mm then bent over. Handle rotates about Z."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
black = E.material("Black", "#141516", rough=0.4)
p = E.Part("Base")
p.rbox(0, 0, 0.070, 0.070, 0.0, 0.008, 0.010, black, segs=3, bevel=0.002)
for sx in (-1, 1):
    for sy in (-1, 1):
        p.lathe([(0.0042, 0.008), (0.0042, 0.011), (0.003, 0.0125), (0.0, 0.0127)], 12, black,
                centre=(sx * 0.025, sy * 0.025))
p.lathe([(0.016, 0.008), (0.016, 0.012), (0.012, 0.016), (0.0, 0.016)], 24, black)
p.build()
p = E.Part("Handle", origin=(0, 0, 0.016))
p.lathe([(0.0085, 0.016), (0.0080, 0.060), (0.0090, 0.066), (0.0, 0.067)], 16, black)
p.cyl_axis((0, 0.0, 0.062), (0, 0.032, 0.070), 0.0075, 14, black, r1=0.0065)
p.lathe([(0.0068, 0.067), (0.0068, 0.074), (0.0, 0.075)], 14, black, centre=(0, 0.032))
p.build(smooth_deg=50.0)
E.save("j_handle_switch")
