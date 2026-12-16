"""One annunciator window (P603-A8 close-up, photo 2026-05-01-08-34-41-856): a cream moulded window 64 x 49 mm
with a raised rounded rim about 3.5 mm wide and the legend face set 1.5 mm down inside it, sitting on the
black box face on a 70 x 55 mm pitch. Lens is the whole window (lit/unlit colour); legend in Godot."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
lens = E.material("Lens", "#EAE2C6", rough=0.4)
W, H, T = 0.064, 0.049, 0.008
RIM = 0.0035
p = E.Part("Lens")
o = E.rounded_rect(0, 0, W, H, 0.004, 4)
i = E.rounded_rect(0, 0, W - 2 * RIM, H - 2 * RIM, 0.002, 4)
z0, z1, zf = 0.0, T, T - 0.0015
vo0 = [p.v((x, y, z0)) for x, y in o]
vo1 = [p.v((x, y, z1)) for x, y in o]
vi1 = [p.v((x, y, z1)) for x, y in i]
vi0 = [p.v((x, y, zf)) for x, y in i]
n = len(o)
for k in range(n):
    k2 = (k + 1) % n
    p.face([vo0[k], vo0[k2], vo1[k2], vo1[k]], lens)
    p.face([vo1[k], vo1[k2], vi1[k2], vi1[k]], lens)
    p.face([vi1[k], vi1[k2], vi0[k2], vi0[k]], lens)
p.face(vi0, lens)
p.build(bevel=0.0008, segments=2, smooth_deg=35.0)
E.save("annunciator_tile")
