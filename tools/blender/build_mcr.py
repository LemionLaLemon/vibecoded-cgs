"""Parametric builder for the CGS main control room models (plan Phase 4/5 visuals).

Run from the project root:
    blender --background --factory-startup --python tools/blender/build_mcr.py -- mcr/room/layout.json assets/mcr

Writes:
    assets/mcr/mcr_room.glb        room shell, horseshoe benchboards, back-panel cabinets, consoles
    assets/mcr/comp_<name>.glb     equipment library, one model per file

Coordinates: layout.json is in floor-plan pixels. Blender X = east, Y = north, Z = up. The glTF exporter
converts to Y-up, so Godot sees X = east, Y = up, Z = south (plan +y).

Equipment is built in a panel frame: X right, Y up the panel face, Z out of the face, origin on the
mounting surface. It is rotated +90 deg about X at the end so Godot gets the same frame (Z out, Y up).

References used (not committed): the user's control-room photos in references/ and the equipment photos
(GE CR104 pilot light, GE CR104P pushbutton, GE SB-1 rotary cam switches, Yokogawa Model 180 edgewise and
radial gauges, Yokogawa DX1000 recorder). The valve control switch follows the control-room photos
(knurled chrome ring, chrome bat handle), not the GEMCO 404S catalogue picture.
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ARGV = sys.argv[sys.argv.index("--") + 1:]
LAYOUT_PATH, OUT_DIR = ARGV[0], ARGV[1]
with open(LAYOUT_PATH) as fh:
    LAYOUT = json.load(fh)
S = LAYOUT["m_per_px"]
OX, OY = LAYOUT["origin_px"]
RNG = np.random.default_rng(1981)


def px(p):
    """Plan pixel -> Blender (X east, Y north)."""
    return Vector(((p[0] - OX) * S, -(p[1] - OY) * S))


# ---------------------------------------------------------------- materials and textures

def srgb_to_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_lin(h):
    h = h.lstrip("#")
    return tuple(srgb_to_lin(int(h[i:i + 2], 16) / 255.0) for i in (0, 2, 4))


def make_image(name, arr):
    """arr: (h, w, 3) sRGB floats in 0..1, row 0 = top."""
    h, w, _ = arr.shape
    img = bpy.data.images.new(name, w, h, alpha=False)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = arr[::-1]
    img.pixels.foreach_set(rgba.ravel())
    img.file_format = "PNG"
    img.pack()
    return img


_MATS = {}


def mat(name, colour="#808080", metal=0.0, rough=0.6, emit=0.0, image=None, emit_colour=None):
    if name in _MATS:
        return _MATS[name]
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except (AttributeError, TypeError):
        pass
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*hex_lin(colour), 1.0)
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    if image is not None:
        tex = m.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = image
        tex.interpolation = "Closest" if image.size[0] <= 64 else "Linear"
        m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if emit > 0.0:
            m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
    elif emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*hex_lin(emit_colour or colour), 1.0)
    bsdf.inputs["Emission Strength"].default_value = emit
    _MATS[name] = m
    return m


def tex_edgewise():
    h, w = 256, 64
    a = np.ones((h, w, 3)) * 0.95
    for i in range(11):
        y = int(20 + i * (h - 40) / 10)
        a[y:y + 2, 10:34] = 0.05
        a[y - 3:y + 3, 38:52] = 0.15  # numerals as blocks
        if i < 10:
            ym = int(y + (h - 40) / 20)
            a[ym:ym + 1, 10:24] = 0.1
    a[18:h - 18, 8:10] = 0.05
    y = int(20 + 0.38 * (h - 40))
    a[y:y + 3, 4:40] = (0.8, 0.05, 0.05)
    return make_image("tex_edgewise", a)


def tex_dial():
    n = 256
    yy, xx = np.mgrid[0:n, 0:n]
    cx, cy = n / 2, n * 0.62
    r = np.hypot(xx - cx, yy - cy)
    ang = np.degrees(np.arctan2(-(yy - cy), xx - cx))
    a = np.ones((n, n, 3)) * 0.95
    arc = (ang > 45) & (ang < 135)
    for k in range(11):
        t = 135 - k * 9
        tick = arc & (np.abs(ang - t) < 0.7) & (r > 80) & (r < 100)
        a[tick] = 0.05
    a[arc & (r > 99) & (r < 101.5)] = 0.05
    needle = (np.abs(ang - 100) < 1.0) & (r < 98) & (r > 4)
    a[needle] = 0.05
    a[r < 10] = 0.1
    a[np.maximum(np.abs(xx - cx), np.abs(yy - n / 2)) > n / 2 - 6] = 0.05
    return make_image("tex_dial", a)


def text_bars(a, x0, y0, x1, y1, colour, rows, density=0.7, bar_h=2):
    h = y1 - y0
    for r in range(rows):
        y = y0 + int((r + 0.5) * h / rows)
        x = x0
        while x < x1:
            lw = int(RNG.integers(4, 18))
            if RNG.random() < density:
                a[y:y + bar_h, x:min(x + lw, x1)] = colour
            x += lw + int(RNG.integers(2, 6))


def tex_dx_table():
    h, w = 192, 256
    a = np.zeros((h, w, 3))
    a[:, :] = (0.02, 0.05, 0.02)
    a[0:16, :] = (0.15, 0.25, 0.55)
    for r in range(5):
        for c in range(2):
            y0, x0 = 22 + r * 33, 6 + c * 126
            a[y0:y0 + 28, x0:x0 + 118] = (0.1, 0.75, 0.2)
            text_bars(a, x0 + 6, y0 + 4, x0 + 112, y0 + 24, (0.02, 0.1, 0.02), 2, 0.8, 3)
    return make_image("tex_dx_table", a)


def tex_trend():
    h, w = 192, 256
    a = np.ones((h, w, 3)) * 0.92
    a[0:18, :] = (0.15, 0.25, 0.55)
    a[18:40, :] = 0.97
    for x in range(0, w, 32):
        a[40:160, x] = (0.6, 0.8, 0.9)
    for y in range(40, 160, 20):
        a[y, :] = (0.6, 0.8, 0.9)
    cols = [(0.85, 0.1, 0.1), (0.1, 0.6, 0.2), (0.1, 0.4, 0.8), (0.1, 0.3, 0.7)]
    for k, c in enumerate(cols):
        for y in range(40, 160):
            x = int(30 + k * 55 + 18 * math.sin((y - 40) / 20.0))
            a[y, x:x + 2] = c
    for k, c in enumerate(cols):
        a[160:192, k * 64:(k + 1) * 64] = c
        a[166:186, k * 64 + 8:k * 64 + 56] = 0.97
    return make_image("tex_trend", a)


def tex_aprm():
    h, w = 192, 256
    a = np.zeros((h, w, 3))
    a[:, :] = (0.02, 0.02, 0.03)
    a[4:20, 4:w - 4] = (0.55, 0.45, 0.1)
    text_bars(a, 8, 28, 150, 180, (0.95, 0.75, 0.2), 10, 0.75, 3)
    for k in range(6):
        hgt = int(RNG.integers(40, 140))
        a[180 - hgt:180, 160 + k * 15:170 + k * 15] = (0.9, 0.7, 0.15)
    return make_image("tex_aprm", a)


def tex_ppc():
    h, w = 192, 256
    a = np.zeros((h, w, 3))
    a[:, :] = (0.0, 0.0, 0.05)
    a[0:10, :] = (0.2, 0.2, 0.6)
    for i in range(12):
        for j in range(12):
            if (i - 5.5) ** 2 + (j - 5.5) ** 2 < 40:
                col = (0.85, 0.1, 0.1) if RNG.random() < 0.7 else (0.1, 0.8, 0.2)
                a[16 + i * 13:16 + i * 13 + 8, 6 + j * 10:6 + j * 10 + 7] = col
    text_bars(a, 132, 16, 250, 186, (0.8, 0.85, 0.8), 18, 0.7, 2)
    return make_image("tex_ppc", a)


def tex_bargraph():
    h, w = 128, 64
    a = np.zeros((h, w, 3))
    a[:, :] = (0.02, 0.03, 0.03)
    a[6:18, 6:58] = (0.1, 0.9, 0.8)
    for k in range(3):
        hgt = int(RNG.integers(30, 90))
        a[120 - hgt:120, 10 + k * 16:20 + k * 16] = (0.1, 0.85, 0.75)
    return make_image("tex_bargraph", a)


def tex_ann():
    h, w = 48, 64
    a = np.ones((h, w, 3)) * 0.93
    text_bars(a, 8, 10, 56, 38, 0.15, 3, 0.8, 2)
    a[0:2, :] = a[-2:, :] = 0.2
    a[:, 0:2] = a[:, -2:] = 0.2
    return make_image("tex_ann", a)


def tex_rod_display():
    n = 512
    a = np.zeros((n, n, 3))
    a[:, :] = (0.06, 0.05, 0.05)
    cells = 16
    pitch = n / (cells + 2)
    for i in range(cells):
        for j in range(cells):
            if (i - 7.5) ** 2 + (j - 7.5) ** 2 > 66:
                continue
            x0, y0 = int((j + 1) * pitch), int((i + 1) * pitch)
            a[y0 + 2:y0 + int(pitch) - 2, x0 + 2:x0 + int(pitch) - 2] = (0.12, 0.1, 0.1)
            for q in range(4):
                lit = RNG.random() < 0.55
                qx, qy = x0 + 4 + (q % 2) * 12, y0 + 4 + (q // 2) * 12
                a[qy:qy + 8, qx:qx + 8] = (0.95, 0.12, 0.12) if lit else (0.25, 0.08, 0.08)
    return make_image("tex_rod_display", a)


def tex_ceiling():
    n = 64
    a = np.ones((n, n, 3)) * 0.9
    a += RNG.normal(0, 0.015, (n, n, 1))
    a[0:2, :] = a[:, 0:2] = 0.72
    return make_image("tex_ceiling", np.clip(a, 0, 1))


def tex_carpet():
    n = 128
    base = np.array([0.40, 0.25, 0.33])
    a = base + RNG.normal(0, 0.035, (n, n, 1)) + RNG.normal(0, 0.02, (n, n, 3))
    return make_image("tex_carpet", np.clip(a, 0, 1))


def build_materials():
    imgs = {
        "edgewise": tex_edgewise(), "dial": tex_dial(), "dx_table": tex_dx_table(), "trend": tex_trend(),
        "aprm": tex_aprm(), "ppc": tex_ppc(), "bargraph": tex_bargraph(), "ann": tex_ann(),
        "rod": tex_rod_display(), "ceiling": tex_ceiling(), "carpet": tex_carpet(),
    }
    mat("paint", "#9EC3C5", rough=0.55)
    mat("lower", "#7DB6BC", rough=0.6)
    mat("kick", "#2B3034", rough=0.7)
    mat("steel", "#C9CDD1", metal=0.55, rough=0.32)
    mat("chrome", "#E4E6E8", metal=0.8, rough=0.18)
    mat("black", "#141516", rough=0.35)
    mat("blackmatte", "#1E1F21", rough=0.75)
    mat("darkgrey", "#3A3E42", rough=0.5)
    mat("case_grey", "#5A6570", rough=0.5)
    mat("beige", "#CFC3A3", rough=0.6)
    mat("bezel_blue", "#1D3F7C", rough=0.4)
    mat("white", "#F2F2EE", rough=0.5)
    mat("brass", "#B8963E", metal=1.0, rough=0.3)
    mat("lens", "#D21A1A", rough=0.25, emit=0.6)
    mat("button", "#2A2A2A", rough=0.35)
    mat("button_red", "#C41616", rough=0.3)
    mat("keypad_blue", "#2F7DC0", rough=0.4)
    mat("glass", "#101418", rough=0.05)
    mat("scale", image=imgs["edgewise"], rough=0.4)
    mat("dial", image=imgs["dial"], rough=0.4)
    mat("scr_dx", image=imgs["dx_table"], emit=1.0, rough=0.3)
    mat("scr_trend", image=imgs["trend"], emit=1.0, rough=0.3)
    mat("scr_aprm", image=imgs["aprm"], emit=1.0, rough=0.3)
    mat("scr_ppc", image=imgs["ppc"], emit=1.0, rough=0.3)
    mat("scr_bar", image=imgs["bargraph"], emit=1.0, rough=0.3)
    mat("ann_window", image=imgs["ann"], emit=0.25, rough=0.4)
    mat("rod_display", image=imgs["rod"], emit=1.2, rough=0.4)
    mat("ceiling", image=imgs["ceiling"], rough=0.9)
    mat("carpet", image=imgs["carpet"], rough=0.95)
    mat("wall", "#D6CFBF", rough=0.85)
    mat("troffer", "#FFFFF4", emit=3.0, rough=0.5)
    mat("desk_top", "#C9C2B2", rough=0.6)


# ---------------------------------------------------------------- mesh building

class MB:
    """bmesh helper. Faces built with explicit UVs keep them; the rest get a metre-scale box projection."""

    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.mats = []
        self.explicit = set()

    def mi(self, m):
        mt = _MATS[m] if isinstance(m, str) else m
        if mt not in self.mats:
            self.mats.append(mt)
        return self.mats.index(mt)

    def v(self, co):
        return self.bm.verts.new(co)

    def face(self, verts, m, uvs=None):
        f = self.bm.faces.new(verts)
        f.material_index = self.mi(m)
        if uvs is not None:
            for loop, uv in zip(f.loops, uvs):
                loop[self.uv].uv = uv
            self.explicit.add(f)
        return f

    def quad(self, pts, m, uvs=((0, 0), (1, 0), (1, 1), (0, 1))):
        """pts counter-clockwise seen from the front."""
        return self.face([self.v(p) for p in pts], m, uvs)

    def hexa(self, c8, m, mats=None):
        """c8: bottom ring v0..v3 (CCW from +Z), then top ring v4..v7."""
        vs = [self.v(c) for c in c8]
        idx = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        out = []
        for k, ids in enumerate(idx):
            out.append(self.face([vs[i] for i in ids], (mats[k] if mats else m)))
        return out

    def box(self, centre, size, m, T=Matrix(), mats=None):
        cx, cy, cz = centre
        sx, sy, sz = (s * 0.5 for s in size)
        c8 = []
        for z in (cz - sz, cz + sz):
            for x, y in ((cx - sx, cy - sy), (cx + sx, cy - sy), (cx + sx, cy + sy), (cx - sx, cy + sy)):
                c8.append(T @ Vector((x, y, z)))
        return self.hexa(c8, m, mats)

    def taper(self, base_c, base_wh, tip_c, tip_wh, z0, z1, m):
        """Tapered bar lying in the XY plane from base to tip, thickness z0..z1."""
        b, t = Vector(base_c), Vector(tip_c)
        d = (t - b).normalized()
        n = Vector((-d.y, d.x))
        pts = [b - n * base_wh * 0.5, t - n * tip_wh * 0.5, t + n * tip_wh * 0.5, b + n * base_wh * 0.5]
        c8 = [Vector((p.x, p.y, z0)) for p in pts] + [Vector((p.x, p.y, z1)) for p in pts]
        return self.hexa(c8, m)

    def lathe(self, prof, segs, m, T=Matrix(), knurl_rows=(), phase=0.0, mats=None):
        """Revolve (r, z) around local Z. mats: optional per-band materials (len(prof)-1)."""
        rings = []
        for i, (r, z) in enumerate(prof):
            if r < 1e-7:
                rings.append([self.v(T @ Vector((0, 0, z)))])
                continue
            ring = []
            for j in range(segs):
                a = phase + 2 * math.pi * j / segs
                rr = r * (0.93 if (i in knurl_rows and j % 2) else 1.0)
                ring.append(self.v(T @ Vector((rr * math.cos(a), rr * math.sin(a), z))))
            rings.append(ring)
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]
            mm = mats[i] if mats else m
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                for j in range(segs):
                    self.face([a[0], b[j], b[(j + 1) % segs]], mm)
            elif len(b) == 1:
                for j in range(segs):
                    self.face([a[j], a[(j + 1) % segs], b[0]], mm)
            else:
                for j in range(segs):
                    self.face([a[j], a[(j + 1) % segs], b[(j + 1) % segs], b[j]], mm)
        if len(rings[0]) > 1:
            self.face(list(reversed(rings[0])), mats[0] if mats else m)
        if len(rings[-1]) > 1:
            self.face(rings[-1], mats[-1] if mats else m)

    def finish(self, name, component=False, smooth_deg=35.0):
        if component:
            bmesh.ops.transform(self.bm, matrix=Matrix.Rotation(math.pi / 2, 4, "X"), verts=self.bm.verts)
        self.bm.normal_update()
        for f in self.bm.faces:
            if f in self.explicit:
                continue
            n = f.normal
            ax = max(range(3), key=lambda k: abs(n[k]))
            for loop in f.loops:
                co = loop.vert.co
                loop[self.uv].uv = (co.y, co.z) if ax == 0 else ((co.x, co.z) if ax == 1 else (co.x, co.y))
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(smooth_deg))
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def export(objs, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_materials="EXPORT")
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)
    print("WROTE", path)


# ---------------------------------------------------------------- equipment library (panel frame, Z out)

def comp_valve_switch():
    """Valve/pump control switch as in the control-room photos: knurled chrome ring, chrome bat handle."""
    mb = MB()
    mb.lathe([(0.031, 0.0), (0.031, 0.003), (0.029, 0.005)], 32, "chrome")
    mb.lathe([(0.027, 0.005), (0.027, 0.019)], 48, "chrome", knurl_rows=(0, 1))
    mb.lathe([(0.027, 0.019), (0.024, 0.021), (0.021, 0.021), (0.0, 0.022)], 32, "darkgrey",
             mats=["chrome", "darkgrey", "darkgrey"])
    # bat handle: a flat chrome blade standing proud of the ring, long axis along Y
    mb.box((0, 0, 0.034), (0.011, 0.040, 0.026), "chrome")
    mb.box((0, 0.0, 0.048), (0.013, 0.044, 0.004), "chrome")
    return mb.finish("comp_valve_switch", component=True)


def comp_pistol_switch():
    """GE SB-1 pistol-grip cam switch: black escutcheon, aluminium side brackets, black pistol handle."""
    mb = MB()
    mb.box((0, 0, 0.003), (0.066, 0.072, 0.006), "black")
    for sx in (-1, 1):
        mb.box((sx * 0.037, 0, 0.006), (0.008, 0.080, 0.012), "steel")
    for sx, sy in ((-1, 1), (1, -1)):
        mb.lathe([(0.0035, 0.006), (0.0035, 0.009), (0.0, 0.0095)], 10, "steel",
                 T=Matrix.Translation((sx * 0.02, sy * 0.024, 0)))
    mb.lathe([(0.014, 0.006), (0.013, 0.016), (0.0, 0.017)], 20, "black")
    mb.taper((0, 0.012), 0.020, (0, -0.058), 0.012, 0.014, 0.030, "black")
    return mb.finish("comp_pistol_switch", component=True)


def comp_j_handle():
    """J-handle switch on a square black base with four bolts (AR-EX-1A/1B photos)."""
    mb = MB()
    mb.box((0, 0, 0.005), (0.082, 0.082, 0.010), "black")
    for sx in (-1, 1):
        for sy in (-1, 1):
            mb.lathe([(0.005, 0.010), (0.005, 0.014), (0.0, 0.015)], 12, "black",
                     T=Matrix.Translation((sx * 0.03, sy * 0.03, 0)))
    mb.lathe([(0.016, 0.010), (0.014, 0.016), (0.0, 0.017)], 20, "black")
    mb.lathe([(0.010, 0.016), (0.010, 0.075), (0.0, 0.078)], 16, "black")
    mb.box((0, -0.030, 0.071), (0.020, 0.075, 0.016), "black")
    return mb.finish("comp_j_handle", component=True)


def comp_pilot_light():
    """GE CR104 pilot light: chrome hex nut, chrome ring, ribbed domed lens (lens material is recoloured)."""
    mb = MB()
    mb.lathe([(0.022, 0.0), (0.022, 0.006)], 6, "chrome", phase=math.pi / 6)
    mb.lathe([(0.019, 0.006), (0.019, 0.010), (0.016, 0.011)], 32, "chrome")
    dome = [(0.0155, 0.011)]
    for k in range(1, 9):
        a = k / 8 * math.pi / 2
        dome.append((0.0155 * math.cos(a), 0.011 + 0.019 * math.sin(a)))
    dome[-1] = (0.0, dome[-1][1])
    mb.lathe(dome, 24, "lens")
    return mb.finish("comp_pilot_light", component=True)


def comp_pushbutton():
    """GE CR104P pushbutton: legend plate, chrome bezel, flush button (button material is recoloured)."""
    mb = MB()
    mb.box((0, 0.004, 0.0008), (0.046, 0.052, 0.0016), "steel")
    mb.box((0, 0.022, 0.0018), (0.044, 0.012, 0.0006), "black")
    mb.lathe([(0.019, 0.0016), (0.019, 0.008), (0.016, 0.010), (0.0145, 0.010)], 32, "chrome")
    mb.lathe([(0.0145, 0.004), (0.0145, 0.008), (0.0, 0.0085)], 24, "button")
    return mb.finish("comp_pushbutton", component=True)


def comp_mushroom():
    """Red mushroom-head pushbutton (MSIV isolation logic A/B) in a chrome guard ring."""
    mb = MB()
    mb.lathe([(0.026, 0.0), (0.026, 0.012), (0.022, 0.013)], 32, "chrome")
    mb.lathe([(0.010, 0.012), (0.010, 0.020)], 16, "chrome")
    dome = [(0.0, 0.020), (0.028, 0.020), (0.028, 0.026)]
    for k in range(1, 6):
        a = k / 5 * math.pi / 2
        dome.append((0.028 * math.cos(a), 0.026 + 0.008 * math.sin(a)))
    dome[-1] = (0.0, dome[-1][1])
    mb.lathe(dome, 28, "button_red")
    return mb.finish("comp_mushroom", component=True)


def comp_key_switch():
    mb = MB()
    mb.lathe([(0.018, 0.0), (0.018, 0.004), (0.015, 0.012), (0.0, 0.013)], 28, "chrome")
    mb.box((0, 0, 0.013), (0.003, 0.012, 0.001), "black")
    mb.box((0, 0, 0.020), (0.0025, 0.010, 0.014), "brass")
    mb.box((0, 0, 0.032), (0.004, 0.022, 0.012), "brass")
    return mb.finish("comp_key_switch", component=True)


def comp_edgewise():
    """Yokogawa/GE Model 180 vertical edgewise meter: black case, curved white scale window."""
    mb = MB()
    w, h = 0.048, 0.170
    mb.box((0, 0, 0.012), (w, h, 0.024), "black")
    mb.box((0, h * 0.5 - 0.004, 0.025), (w, 0.008, 0.003), "steel")
    mb.box((0, -h * 0.5 + 0.004, 0.025), (w, 0.008, 0.003), "steel")
    # slightly curved scale window, 6 strips across Y
    n = 6
    for k in range(n):
        y0 = -0.072 + 0.144 * k / n
        y1 = -0.072 + 0.144 * (k + 1) / n
        z0 = 0.0245 + 0.004 * math.sin(math.pi * k / n)
        z1 = 0.0245 + 0.004 * math.sin(math.pi * (k + 1) / n)
        mb.quad([(-0.018, y0, z0), (0.018, y0, z0), (0.018, y1, z1), (-0.018, y1, z1)], "scale",
                uvs=((0, k / n), (1, k / n), (1, (k + 1) / n), (0, (k + 1) / n)))
    return mb.finish("comp_edgewise", component=True, smooth_deg=25.0)


def comp_radial_meter():
    """Yokogawa Model 180 radial (square-bezel) switchboard meter."""
    mb = MB()
    s = 0.110
    mb.box((0, 0, 0.007), (s, s, 0.014), "black")
    for sx in (-1, 1):
        for sy in (-1, 1):
            mb.lathe([(0.003, 0.014), (0.003, 0.015), (0.0, 0.0155)], 8, "steel",
                     T=Matrix.Translation((sx * 0.046, sy * 0.046, 0)))
    d = 0.046
    mb.quad([(-d, -d, 0.0145), (d, -d, 0.0145), (d, d, 0.0145), (-d, d, 0.0145)], "dial")
    return mb.finish("comp_radial_meter", component=True)


def comp_recorder():
    """Yokogawa DX1000-style paperless recorder: grey bezel, screen, keypad strip."""
    mb = MB()
    w, h = 0.144, 0.144
    mb.box((0, 0, 0.011), (w, h, 0.022), "case_grey")
    mb.quad([(-0.056, -0.018, 0.0225), (0.056, -0.018, 0.0225), (0.056, 0.064, 0.0225), (-0.056, 0.064, 0.0225)],
            "scr_dx")
    mb.box((-0.02, -0.048, 0.0225), (0.07, 0.024, 0.001), "white")
    mb.lathe([(0.016, 0.022), (0.016, 0.026), (0.0, 0.027)], 20, "keypad_blue",
             T=Matrix.Translation((0.046, -0.048, 0)))
    return mb.finish("comp_recorder", component=True)


def comp_controller():
    """Narrow process controller / indicator (P835 feedwater heater level controllers)."""
    mb = MB()
    mb.box((0, 0, 0.014), (0.072, 0.144, 0.028), "black")
    mb.quad([(-0.026, -0.010, 0.0285), (0.026, -0.010, 0.0285), (0.026, 0.060, 0.0285), (-0.026, 0.060, 0.0285)],
            "scr_bar")
    for k in range(4):
        mb.box((-0.024 + k * 0.016, -0.045, 0.029), (0.010, 0.008, 0.003), "darkgrey")
    return mb.finish("comp_controller", component=True)


def comp_lcd(name, w, h, bezel_mat, screen_mat):
    mb = MB()
    mb.box((0, 0, 0.02), (w, h, 0.04), bezel_mat)
    bw = 0.022
    mb.quad([(-w / 2 + bw, -h / 2 + bw, 0.0405), (w / 2 - bw, -h / 2 + bw, 0.0405),
             (w / 2 - bw, h / 2 - bw, 0.0405), (-w / 2 + bw, h / 2 - bw, 0.0405)], screen_mat)
    return mb.finish(name, component=True)


def comp_crt():
    """Beige CRT monitor set into the P603 vertical (rod worth minimizer display)."""
    mb = MB()
    mb.box((0, 0, 0.03), (0.42, 0.34, 0.06), "beige")
    mb.box((0, 0, 0.061), (0.34, 0.26, 0.002), "darkgrey")
    mb.quad([(-0.15, -0.11, 0.0625), (0.15, -0.11, 0.0625), (0.15, 0.11, 0.0625), (-0.15, 0.11, 0.0625)],
            "scr_ppc")
    return mb.finish("comp_crt", component=True)


def comp_annunciator():
    """Annunciator window box: black frame with 6 x 4 backlit engraved windows."""
    mb = MB()
    cols, rows, ww, wh, gap = 6, 4, 0.068, 0.050, 0.006
    w = cols * ww + (cols + 1) * gap
    h = rows * wh + (rows + 1) * gap
    mb.box((0, 0, 0.03), (w, h, 0.06), "black")
    for r in range(rows):
        for c in range(cols):
            x0 = -w / 2 + gap + c * (ww + gap)
            y0 = -h / 2 + gap + r * (wh + gap)
            mb.quad([(x0, y0, 0.0605), (x0 + ww, y0, 0.0605), (x0 + ww, y0 + wh, 0.0605), (x0, y0 + wh, 0.0605)],
                    "ann_window")
    return mb.finish("comp_annunciator", component=True)


def comp_rod_display():
    """Full-core rod position display (octagonal, P603 vertical)."""
    mb = MB()
    r = 0.42
    pts = [(r * math.cos(math.pi / 8 + k * math.pi / 4), r * math.sin(math.pi / 8 + k * math.pi / 4)) for k in range(8)]
    back = [mb.v((x, y, 0.0)) for x, y in pts]
    front = [mb.v((x, y, 0.02)) for x, y in pts]
    for k in range(8):
        mb.face([back[k], back[(k + 1) % 8], front[(k + 1) % 8], front[k]], "black")
    span = r * 2
    mb.face(front, "rod_display", uvs=[((x + r) / span, (y + r) / span) for x, y in pts])
    return mb.finish("comp_rod_display", component=True)


def comp_rod_select():
    """Rod select pushbutton matrix (desk): 185 square buttons on the BWR/5-251 core pattern."""
    mb = MB()
    cells = []
    for i in range(-8, 9):
        for j in range(-8, 9):
            cells.append((i * i + j * j, i, j))
    cells.sort()
    pick = [(i, j) for _, i, j in cells[:185]]
    p = 0.024
    mb.box((0, 0, 0.004), (17 * p + 0.02, 17 * p + 0.02, 0.008), "darkgrey")
    for i, j in pick:
        mb.box((j * p, i * p, 0.011), (0.017, 0.017, 0.006), "white")
    return mb.finish("comp_rod_select", component=True)


def comp_label_plate():
    mb = MB()
    mb.box((0, 0, 0.001), (1.0, 1.0, 0.002), "white")
    return mb.finish("comp_label_plate", component=True)


def comp_workstation():
    """C91 operator workstation: desk, two flat monitors, keyboard. Origin at floor, front edge."""
    mb = MB()
    mb.box((0, 0.38, 0.74), (1.6, 0.76, 0.03), "desk_top")
    for sx in (-1, 1):
        mb.box((sx * 0.77, 0.38, 0.37), (0.04, 0.70, 0.725), "darkgrey")
    mb.box((0, 0.72, 0.45), (1.5, 0.02, 0.55), "darkgrey")
    for k, sx in enumerate((-0.38, 0.38)):
        mb.box((sx, 0.55, 0.77), (0.22, 0.18, 0.02), "black")
        mb.box((sx, 0.58, 0.85), (0.05, 0.03, 0.16), "black")
        mb.box((sx, 0.56, 1.06), (0.56, 0.04, 0.36), "black")
        mb.quad([(sx - 0.26, 0.539, 0.90), (sx + 0.26, 0.539, 0.90), (sx + 0.26, 0.539, 1.22), (sx - 0.26, 0.539, 1.22)],
                "scr_ppc" if k == 0 else "scr_trend")
        mb.box((sx, 0.25, 0.763), (0.44, 0.15, 0.015), "white")
    return mb.finish("comp_workstation", component=False)


# ---------------------------------------------------------------- room

def build_horseshoe(objs):
    bb = LAYOUT["benchboard"]
    prof = bb["profile"]
    pm = bb["profile_mats"]
    hs = LAYOUT["horseshoe_px"]
    pts = [px(p) for p in hs["points"]]
    npts = len(pts)

    def back_of(i0, i1):
        u = (pts[i1] - pts[i0]).normalized()
        return Vector((-u.y, u.x))

    def offset_fn(i, back_cur, prev_back):
        if prev_back is None:
            return lambda d: pts[i] + back_cur * d
        m = (prev_back + back_cur).normalized()
        k = 1.0 / m.dot(back_cur)
        return lambda d: pts[i] + m * (k * d)

    for seg in hs["segments"]:
        a, b = seg["from"], seg["to"]
        back = back_of(a, b)
        prev_b = back_of(a - 1, a) if a > 0 else None
        next_b = back_of(b, b + 1) if b < npts - 1 else None
        off_a = offset_fn(a, back, prev_b)
        off_b = offset_fn(b, back, next_b)
        mb = MB()
        ring_a = [mb.v((*off_a(d), h)) for d, h in prof]
        ring_b = [mb.v((*off_b(d), h)) for d, h in prof]
        n = len(prof)
        for k in range(n):
            m = pm[k]
            if m == "none":
                continue
            k2 = (k + 1) % n
            mb.face([ring_a[k2], ring_a[k], ring_b[k], ring_b[k2]], m)
        if a == 0:
            mb.face(list(ring_a), "paint")
        if b == npts - 1:
            mb.face(list(reversed(ring_b)), "paint")
        ob = mb.finish("HS_" + seg["name"], smooth_deg=30.0)
        objs.append(ob)


def rect_box(rect):
    x0, y0, x1, y1 = rect
    a, b = px((x0, y1)), px((x1, y0))
    return Vector(((a.x + b.x) / 2, (a.y + b.y) / 2)), Vector((abs(b.x - a.x), abs(b.y - a.y)))


def build_cabinet(spec, height, objs, prefix="CAB_"):
    c, size = rect_box(spec["rect"])
    mb = MB()
    mb.box((c.x, c.y, 0.05), (size.x - 0.06, size.y - 0.06, 0.10), "kick")
    mb.box((c.x, c.y, (height + 0.10) / 2), (size.x, size.y, height - 0.10), "paint")
    mb.box((c.x, c.y, height + 0.01), (size.x + 0.02, size.y + 0.02, 0.02), "lower")
    # door seams and handles on both long faces
    long_x = size.x >= size.y
    length = size.x if long_x else size.y
    ndoor = max(1, round(length / 0.9))
    for side in (-1, 1):
        for k in range(ndoor + 1):
            t = -length / 2 + k * length / ndoor
            if long_x:
                pos = (c.x + t, c.y + side * (size.y / 2 + 0.002), (height + 0.10) / 2)
                dims = (0.006, 0.004, height - 0.16)
            else:
                pos = (c.x + side * (size.x / 2 + 0.002), c.y + t, (height + 0.10) / 2)
                dims = (0.004, 0.006, height - 0.16)
            mb.box(pos, dims, "darkgrey")
            if k < ndoor:
                th = t + length / ndoor - 0.08
                hp = (c.x + th, c.y + side * (size.y / 2 + 0.012), 1.1) if long_x else \
                     (c.x + side * (size.x / 2 + 0.012), c.y + th, 1.1)
                hd = (0.02, 0.02, 0.18)
                mb.box(hp, hd, "steel")
    objs.append(mb.finish(prefix + spec["name"]))


def build_room(objs):
    ceil = LAYOUT["ceiling_m"]
    poly = [px(p) for p in LAYOUT["room_px"]]
    # floor (carpet), UVs in metres / 1.5
    mb = MB()
    vs = [mb.v((p.x, p.y, 0.0)) for p in poly]
    mb.face(vs, "carpet", uvs=[(p.x / 1.5, p.y / 1.5) for p in poly])
    objs.append(mb.finish("Floor"))
    # ceiling (2 ft acoustic tile), faces down
    mb = MB()
    vs = [mb.v((p.x, p.y, ceil)) for p in reversed(poly)]
    mb.face(vs, "ceiling", uvs=[(p.x / 0.6096, p.y / 0.6096) for p in reversed(poly)])
    objs.append(mb.finish("Ceiling"))
    # walls, inward-facing (polygon is clockwise in plan pixels = counter-clockwise in Blender)
    mb = MB()
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        mb.face([mb.v((a.x, a.y, 0)), mb.v((a.x, a.y, ceil)), mb.v((b.x, b.y, ceil)), mb.v((b.x, b.y, 0))], "wall")
        base_n = Vector((-(b.y - a.y), b.x - a.x)).normalized() * 0.012
        mb.face([mb.v((a.x + base_n.x, a.y + base_n.y, 0)), mb.v((a.x + base_n.x, a.y + base_n.y, 0.1)),
                 mb.v((b.x + base_n.x, b.y + base_n.y, 0.1)), mb.v((b.x + base_n.x, b.y + base_n.y, 0))], "kick")
    objs.append(mb.finish("Walls"))
    # structural columns
    mb = MB()
    for rect in LAYOUT["columns_px"]:
        c, size = rect_box(rect)
        mb.box((c.x, c.y, ceil / 2), (size.x, size.y, ceil), "wall")
    objs.append(mb.finish("Columns"))
    # 2 x 4 ft recessed troffers on a 2.44 m grid inside the room bounding box
    xs = [p.x for p in poly]
    ys = [p.y for p in poly]
    mb = MB()
    x = min(xs) + 1.2
    while x < max(xs) - 0.6:
        y = min(ys) + 1.2
        while y < max(ys) - 0.6:
            if point_in_poly(Vector((x, y)), poly):
                z = ceil - 0.026
                mb.box((x, y, ceil - 0.012), (0.64, 1.26, 0.024), "steel")
                mb.quad([(x - 0.3, y + 0.6, z), (x + 0.3, y + 0.6, z),
                         (x + 0.3, y - 0.6, z), (x - 0.3, y - 0.6, z)], "troffer")
            y += 2.44
        x += 2.44
    objs.append(mb.finish("Troffers"))


def point_in_poly(p, poly):
    inside = False
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        if (a.y > p.y) != (b.y > p.y):
            xc = a.x + (p.y - a.y) * (b.x - a.x) / (b.y - a.y)
            if p.x < xc:
                inside = not inside
    return inside


def build_consoles(objs):
    ws = comp_workstation()
    for spec in LAYOUT["consoles_px"]:
        c, size = rect_box(spec["rect"])
        face = spec["face"]
        # workstation model faces -Y (south) in Blender with the operator on the -Y side
        yaw = {"S": 0.0, "N": math.pi, "E": math.pi / 2, "W": -math.pi / 2}[face]
        length = max(size.x, size.y)
        count = max(1, int(length // 1.6))
        for k in range(count):
            t = -length / 2 + (k + 0.5) * length / count
            off = Vector((t, -0.38)) if face in ("S", "N") else Vector((-0.38, t))
            if face == "N":
                off = Vector((t, 0.38))
            if face == "E":
                off = Vector((0.38, t))
            dup = ws.copy()
            dup.data = ws.data
            dup.name = "%s_%d" % (spec["name"], k)
            dup.location = (c.x + off.x, c.y + off.y, 0.0)
            dup.rotation_euler = (0, 0, yaw)
            bpy.context.scene.collection.objects.link(dup)
            objs.append(dup)
    bpy.data.objects.remove(ws, do_unlink=True)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    build_materials()

    library = {
        "valve_switch": comp_valve_switch, "pistol_switch": comp_pistol_switch, "j_handle": comp_j_handle,
        "pilot_light": comp_pilot_light, "pushbutton": comp_pushbutton, "mushroom": comp_mushroom,
        "key_switch": comp_key_switch, "edgewise": comp_edgewise, "radial_meter": comp_radial_meter,
        "recorder": comp_recorder, "controller": comp_controller, "crt": comp_crt,
        "annunciator": comp_annunciator, "rod_display": comp_rod_display, "rod_select": comp_rod_select,
        "label_plate": comp_label_plate,
        "lcd_aprm": lambda: comp_lcd("comp_lcd_aprm", 0.36, 0.28, "bezel_blue", "scr_aprm"),
        "lcd_panel": lambda: comp_lcd("comp_lcd_panel", 0.40, 0.30, "black", "scr_dx"),
        "lcd_hmi": lambda: comp_lcd("comp_lcd_hmi", 0.38, 0.30, "black", "scr_trend"),
    }
    for key, fn in library.items():
        export([fn()], "comp_%s.glb" % key)

    objs = []
    build_room(objs)
    build_horseshoe(objs)
    h = LAYOUT["cabinet_height_m"]
    for spec in LAYOUT["cabinets_px"]:
        build_cabinet(spec, h, objs)
    build_consoles(objs)
    export(objs, "mcr_room.glb")


main()
