"""Fit a pinhole camera with radial distortion to photo 08-34-31 in P603 local coordinates."""
import numpy as np
from scipy.optimize import least_squares
DF, DB, VB, VT = (0.07, 0.946), (0.697, 1.012), (0.712, 1.020), (0.788, 2.468)
def unit(a): return a/np.linalg.norm(a)
vup = unit(np.array([0, VT[1]-VB[1], -(VT[0]-VB[0])])); vbase = lambda x: np.array([x, VB[1], -VB[0]])
dup = unit(np.array([0, DB[1]-DF[1], -(DB[0]-DF[0])])); dbase = lambda x: np.array([x, DB[1], -DB[0]])
V = lambda x, h: vbase(x) + vup*h
D = lambda x, d: dbase(x) - dup*d
K = 1.8228  # displayed 2212 -> original 4032
pts = [  # (displayed px, 3-D)
 ((1027, 806), V(0, 0.396)), ((767, 806), V(-0.318, 0.398)), ((1296, 806), V(0.331, 0.394)),
 ((781, 991), V(-0.314, 0.147)), ((1286, 991), V(0.326, 0.139)),
 ((362, 876), V(-0.827, 0.307)), ((541, 876), V(-0.598, 0.301)), ((1523, 868), V(0.615, 0.299)),
 ((1696, 868), V(0.819, 0.298)), ((1906, 868), V(1.077, 0.300)),
 ((367, 568), V(-0.776, 0.712)), ((1660, 568), V(0.740, 0.683)),
 ((1020, 335), V(0.0, 0.925)),
 ((550, 1125), D(-0.60, 0.092)), ((1505, 1125), D(0.60, 0.092)),
 ((418, 1245), D(-0.667, 0.28)), ((533, 1245), D(-0.548, 0.28)), ((1503, 1245), D(0.544, 0.28)), ((1620, 1245), D(0.667, 0.28)),
 ((262, 1485), D(-0.685, 0.553)), ((395, 1485), D(-0.558, 0.553)), ((1600, 1478), D(0.558, 0.553)), ((1735, 1478), D(0.685, 0.553)),
 ((1020, 1330), D(0.0, 0.346)),
]
uv = np.array([p[0] for p in pts], float)*K; X = np.array([p[1] for p in pts])
W, H = 4032, 3024; cx, cy = W/2, H/2
def rod(r):
    th = np.linalg.norm(r)
    if th < 1e-12: return np.eye(3)
    k = r/th; Kx = np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]])
    return np.eye(3)+np.sin(th)*Kx+(1-np.cos(th))*Kx@Kx
def proj(p, X):
    R = rod(p[0:3]); t = p[3:6]; f, k1, k2 = p[6], p[7], p[8]
    c = (X - t) @ R.T          # camera coords: x right, y down, z forward
    xn, yn = c[:,0]/c[:,2], c[:,1]/c[:,2]
    r2 = xn*xn+yn*yn; s = 1+k1*r2+k2*r2*r2
    return np.stack([cx+f*xn*s, cy+f*yn*s], 1)
def res(p): return (proj(p, X)-uv).ravel()
# init: camera at (0, 2.0, 1.4) looking at (0,1.25,-0.6)
pos = np.array([0, 2.0, 1.4]); tgt = np.array([0, 1.25, -0.6])
fz = unit(tgt-pos); fx = unit(np.cross(fz, [0,1,0])); fy = np.cross(fz, fx)
R0 = np.stack([fx, fy, fz])
# rodrigues from R0
th = np.arccos((np.trace(R0)-1)/2); r0 = th/(2*np.sin(th))*np.array([R0[2,1]-R0[1,2], R0[0,2]-R0[2,0], R0[1,0]-R0[0,1]])
p0 = np.concatenate([r0, pos, [2600, 0, 0]])
sol = least_squares(res, p0, loss="soft_l1", f_scale=15)
r = res(sol.x).reshape(-1,2); print("rms px (4032):", np.sqrt((r**2).sum(1).mean()).round(1)); print(np.round(np.hypot(r[:,0],r[:,1]),0))
R = rod(sol.x[0:3]); t = sol.x[3:6]; f = sol.x[6]
fwd = R[2]; up = -R[1]
print("pos", t.round(3), "fwd", fwd.round(4), "up", up.round(4), "f", round(f,1), "k1 k2", sol.x[7:9].round(4))
vfov = np.degrees(2*np.arctan(H/2/f)); print("vfov", round(vfov,2))
import os
np.save(os.path.join(os.environ.get("PHOTOMATCH_DIR", "/tmp/photomatch/"), "p603/cam31.npy"), sol.x)
print("ARG --p603local=%s" % ",".join("%.4f" % v for v in list(t)+list(fwd)+list(up)+[vfov]))
