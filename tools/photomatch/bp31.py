"""Back-project pixels of the undistorted 1600x1200 photo 08-34-31 onto the P603 vertical face or desk.
Usage as module: vert(u, v) -> (x, h above junction); desk(u, v) -> (x, d from junction)."""
import numpy as np
import os
S = os.environ.get("PHOTOMATCH_DIR", "/tmp/photomatch/")
p = np.load(S + "p603/cam31.npy")
DF, DB, VB, VT = (0.07, 0.946), (0.697, 1.012), (0.712, 1.020), (0.788, 2.468)
def unit(a): return a / np.linalg.norm(a)
vup = unit(np.array([0, VT[1] - VB[1], -(VT[0] - VB[0])])); vn = np.array([0, -vup[2], vup[1]])
vb = np.array([0, VB[1], -VB[0]])
dup = unit(np.array([0, DB[1] - DF[1], -(DB[0] - DF[0])])); dn = np.array([0, -dup[2], dup[1]])
db = np.array([0, DB[1], -DB[0]])
def rod(r):
    th = np.linalg.norm(r); k = r / th
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return np.eye(3) + np.sin(th) * K + (1 - np.cos(th)) * K @ K
R = rod(p[0:3]); t = p[3:6]; f = p[6]
W, H = 4032, 3024
def ray(u, v):
    U, V = u * W / 1600, v * H / 1200
    d = np.array([(U - W / 2) / f, (V - H / 2) / f, 1.0])
    return R.T @ d
def hit(u, v, base, n):
    d = ray(u, v); s = (base - t) @ n / (d @ n); return t + s * d
def vert(u, v):
    P = hit(u, v, vb, vn); return P[0], (P - vb) @ vup
def desk(u, v):
    P = hit(u, v, db, dn); return P[0], -((P - db) @ dup)
def to_px(P):
    c = R @ (np.asarray(P) - t); return (W / 2 + f * c[0] / c[2]) * 1600 / W, (H / 2 + f * c[1] / c[2]) * 1200 / H
def vpx(x, h): return to_px(vb + np.array([x, 0, 0]) + vup * h)
def dpx(x, d): return to_px(db + np.array([x, 0, 0]) - dup * d)
