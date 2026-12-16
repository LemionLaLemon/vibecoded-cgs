"""Crop of the undistorted photo with a labelled pixel grid: grid31.py x0 y0 x1 y1 step scale out"""
import sys
from PIL import Image, ImageDraw
import os
S = os.environ.get("PHOTOMATCH_DIR", "/tmp/photomatch/")
x0, y0, x1, y1, step, k = map(int, sys.argv[1:7]); out = sys.argv[7]
im = Image.open(S + (sys.argv[8] if len(sys.argv) > 8 else "photo31_u.png")).crop((x0, y0, x1, y1)).resize(((x1 - x0) * k, (y1 - y0) * k))
d = ImageDraw.Draw(im)
for x in range((x0 // step + 1) * step, x1, step):
    d.line([((x - x0) * k, 0), ((x - x0) * k, im.height)], fill=(255, 0, 255), width=1); d.text(((x - x0) * k + 2, 2), str(x), fill=(255, 0, 255))
for y in range((y0 // step + 1) * step, y1, step):
    d.line([(0, (y - y0) * k), (im.width, (y - y0) * k)], fill=(255, 0, 255), width=1); d.text((2, (y - y0) * k + 2), str(y), fill=(255, 0, 255))
im.save(S + out)
