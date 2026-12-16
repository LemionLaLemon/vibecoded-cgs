import numpy as np, sys
from PIL import Image
from scipy.ndimage import map_coordinates
import os
S = os.environ.get("PHOTOMATCH_DIR", "/tmp/photomatch/")
p = np.load(S + "p603/cam31.npy"); f, k1, k2 = p[6], p[7], p[8]
src = np.asarray(Image.open(os.path.join(os.path.dirname(__file__), "..", "..", "references", "2026-05-01-08-34-31-968.jpg")).convert("RGB"), float)
W, H = 4032, 3024; cx, cy = W/2, H/2; OW, OH = 1600, 1200
v, u = np.mgrid[0:OH, 0:OW].astype(float)
U, Vv = (u + 0.5) * W / OW, (v + 0.5) * H / OH
xn, yn = (U - cx) / f, (Vv - cy) / f
r2 = xn*xn + yn*yn; s = 1 + k1*r2 + k2*r2*r2
du, dv = cx + f*xn*s, cy + f*yn*s
out = np.stack([map_coordinates(src[..., c], [dv, du], order=1, mode="constant", cval=40) for c in range(3)], -1)
Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(S + "photo31_u.png")
r = Image.open(S + sys.argv[1]).convert("RGB")
ph = Image.open(S + "photo31_u.png")
Image.blend(ph, r, 0.5).save(S + "blend31.png")
o = Image.new("RGB", (3200, 1200)); o.paste(ph, (0, 0)); o.paste(r, (1600, 0)); o.save(S + "side31.png")
