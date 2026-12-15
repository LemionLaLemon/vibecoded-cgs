"""Shared helpers for the per-equipment Blender generators in tools/blender/equipment/.

Each generator builds one piece of control-room equipment at real size (metres) from the reference
photos, as separately named parts, and saves it as mcr/equipment/<name>/<name>.blend. Godot imports
the .blend directly (as Terra Generating Station does) and the equipment's .tscn wraps it.

Frame convention used while building ("panel frame"): X to the right, Y up the panel face, Z out of
the panel towards the operator, origin at the centre of the mounting surface. save() rotates every
part +90 deg about X, so in Blender the face looks along -Y (Front view shows the face) and in Godot
the face looks along +Z with +Y up.

Run a generator with:
    blender --background --factory-startup --python tools/blender/equipment/<name>.py
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TO_BLENDER = Matrix.Rotation(math.pi / 2, 4, "X")
XY_SCALE = [1.0]
DEFAULT_BEVEL = [0.0006]   # metres; set_default_bevel() per generator   # set_xy_scale(k): scales X and Y (not depth) of everything built afterwards


def set_xy_scale(k):
    XY_SCALE[0] = k


def set_default_bevel(w):
    DEFAULT_BEVEL[0] = w


def reset():
    XY_SCALE[0] = 1.0
    DEFAULT_BEVEL[0] = 0.0006
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0


def srgb_to_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(h):
    h = h.lstrip("#")
    return (*(srgb_to_lin(int(h[i:i + 2], 16) / 255.0) for i in (0, 2, 4)), 1.0)


def material(name, colour="#808080", metal=0.0, rough=0.5, emit=0.0, alpha=1.0, transmission=0.0):
    m = bpy.data.materials.get(name)
    if m is not None:
        return m
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except (AttributeError, TypeError):
        pass
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = hex_rgba(colour)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit > 0.0:
        b.inputs["Emission Color"].default_value = hex_rgba(colour)
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = "BLENDED"
        except AttributeError:
            m.blend_method = "BLEND"
    if transmission > 0.0:
        b.inputs["Transmission Weight"].default_value = transmission
    return m


class Part:
    """One named object built with bmesh in the panel frame."""

    def __init__(self, name, origin=(0.0, 0.0, 0.0)):
        self.name = name
        k = XY_SCALE[0]
        self.origin = Vector((origin[0] * k, origin[1] * k, origin[2]))   # pivot in the panel frame; geometry is stored relative to it
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.mats = []
        self.uv_done = set()

    # -- low level
    def _mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def v(self, co):
        k = XY_SCALE[0]
        c = Vector(co)
        return self.bm.verts.new(Vector((c.x * k, c.y * k, c.z)) - self.origin)

    def face(self, verts, m, uvs=None):
        f = self.bm.faces.new(verts)
        f.material_index = self._mi(m)
        if uvs is not None:
            for loop, uv in zip(f.loops, uvs):
                loop[self.uv].uv = uv
            self.uv_done.add(f)
        return f

    # -- primitives (coordinates in the panel frame)
    def quad(self, pts, m, uvs=((0, 0), (1, 0), (1, 1), (0, 1))):
        return self.face([self.v(p) for p in pts], m, uvs)

    def hexa(self, c8, m, side_mats=None):
        """c8: v0..v3 back ring counter-clockwise seen from +Z, v4..v7 front ring."""
        vs = [self.v(c) for c in c8]
        order = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        return [self.face([vs[i] for i in o], side_mats[k] if side_mats else m) for k, o in enumerate(order)]

    def box(self, x0, y0, z0, x1, y1, z1, m, side_mats=None):
        c8 = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
              (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
        return self.hexa(c8, m, side_mats)

    def rbox(self, cx, cy, w, h, z0, z1, r, m, segs=4, front_mat=None, bevel=0.0):
        """Rounded-corner box (plan shape a rounded rectangle), extruded from z0 to z1 along Z.
        bevel > 0 chamfers the front edge inward by that amount."""
        ring = rounded_rect(cx, cy, w, h, r, segs)
        back = [self.v((x, y, z0)) for x, y in ring]
        if bevel > 0.0:
            ring2 = rounded_rect(cx, cy, w - 2 * bevel, h - 2 * bevel, max(r - bevel, 0.0004), segs)
            mid = [self.v((x, y, z1 - bevel)) for x, y in ring]
            front = [self.v((x, y, z1)) for x, y in ring2]
            self._bridge(back, mid, m)
            self._bridge(mid, front, m)
        else:
            front = [self.v((x, y, z1)) for x, y in ring]
            self._bridge(back, front, m)
        self.face(list(reversed(back)), m)
        self.face(front, front_mat or m, uvs=[((x - cx) / w + 0.5, (y - cy) / h + 0.5) for x, y in
                                               (ring2 if bevel > 0.0 else ring)])

    def _bridge(self, a, b, m):
        n = len(a)
        for i in range(n):
            self.face([a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]], m)

    def lathe(self, prof, segs, m, centre=(0.0, 0.0), mats=None, knurl_rows=(), phase=0.0, cap_mat=None):
        """Revolve (r, z) points around an axis parallel to Z through centre. Rings are joined by
        quads; r == 0 makes a pole. mats: optional per-band materials."""
        cx, cy = centre
        rings = []
        for i, (r, z) in enumerate(prof):
            if r < 1e-9:
                rings.append([self.v((cx, cy, z))])
                continue
            ring = []
            for j in range(segs):
                a = phase + 2 * math.pi * j / segs
                rr = r * (0.92 if (i in knurl_rows and j % 2) else 1.0)
                ring.append(self.v((cx + rr * math.cos(a), cy + rr * math.sin(a), z)))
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
            self.face(list(reversed(rings[0])), cap_mat or (mats[0] if mats else m))
        if len(rings[-1]) > 1:
            last = rings[-1]
            r_last = prof[-1][0]
            self.face(last, cap_mat or (mats[-1] if mats else m),
                      uvs=[(0.5 + 0.5 * math.cos(phase + 2 * math.pi * j / segs),
                            0.5 + 0.5 * math.sin(phase + 2 * math.pi * j / segs)) for j in range(segs)])
            _ = r_last

    def cyl_axis(self, p0, p1, r, segs, m, r1=None):
        """Capped cylinder (or cone when r1 is given) between two points in any direction."""
        a, b = Vector(p0), Vector(p1)
        ax = (b - a).normalized()
        ref = Vector((0, 0, 1)) if abs(ax.z) < 0.9 else Vector((1, 0, 0))
        u = ax.cross(ref).normalized()
        w = ax.cross(u)
        r1 = r if r1 is None else r1
        ra, rb = [], []
        for j in range(segs):
            t = 2 * math.pi * j / segs
            d = u * math.cos(t) + w * math.sin(t)
            ra.append(self.v(a + d * r))
            rb.append(self.v(b + d * r1))
        for j in range(segs):
            self.face([ra[j], ra[(j + 1) % segs], rb[(j + 1) % segs], rb[j]], m)
        self.face(list(reversed(ra)), m)
        self.face(rb, m)

    def loft(self, rings, m, cap_start=True, cap_end=True):
        """Skin a list of closed rings (each a list of 3-D points, same count) with quads."""
        vr = [[self.v(p) for p in ring] for ring in rings]
        n = len(rings[0])
        for a, b in zip(vr, vr[1:]):
            for k in range(n):
                self.face([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]], m)
        if cap_start:
            self.face(list(reversed(vr[0])), m)
        if cap_end:
            self.face(vr[-1], m)

    def cylinder_band(self, x0, x1, y0, y1, z_base, bulge, cols, m):
        """Convex face curved about a vertical axis (edgewise meter drum scale). UV u across X, v up Y."""
        rows = []
        for yy in (y0, y1):
            row = []
            for k in range(cols + 1):
                u = k / cols
                x = x0 + (x1 - x0) * u
                z = z_base + bulge * math.sin(math.pi * u)
                row.append(self.v((x, yy, z)))
            rows.append(row)
        for k in range(cols):
            self.face([rows[0][k], rows[0][k + 1], rows[1][k + 1], rows[1][k]], m,
                      uvs=[(k / cols, 0), ((k + 1) / cols, 0), ((k + 1) / cols, 1), (k / cols, 1)])

    # -- finish
    def build(self, smooth_deg=30.0, bevel=None, segments=2):
        """bevel: edge bevel width in metres (Bevel modifier limited by angle, hardened normals, plus a
        Weighted Normal modifier), applied by Godot's .blend importer. None picks DEFAULT_BEVEL;
        0 disables it (flat faces such as screens and labels)."""
        bmesh.ops.transform(self.bm, matrix=TO_BLENDER, verts=self.bm.verts)
        self.bm.normal_update()
        for f in self.bm.faces:
            if f in self.uv_done:
                continue
            n = f.normal
            ax = max(range(3), key=lambda k: abs(n[k]))
            for loop in f.loops:
                c = loop.vert.co
                loop[self.uv].uv = (c.y * 20, c.z * 20) if ax == 0 else ((c.x * 20, c.z * 20) if ax == 1 else (c.x * 20, c.y * 20))
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        me.shade_smooth()
        width = DEFAULT_BEVEL[0] if bevel is None else bevel
        if width <= 0.0:
            me.set_sharp_from_angle(angle=math.radians(smooth_deg))
        ob = bpy.data.objects.new(self.name, me)
        ob.location = TO_BLENDER @ self.origin
        bpy.context.scene.collection.objects.link(ob)
        if width > 0.0:
            bv = ob.modifiers.new("Bevel", "BEVEL")
            bv.width = width
            bv.segments = segments
            bv.limit_method = "ANGLE"
            bv.angle_limit = math.radians(smooth_deg)
            bv.harden_normals = True
            bv.miter_outer = "MITER_ARC"
            wn = ob.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
            wn.keep_sharp = True
            wn.weight = 100
        return ob


def rounded_rect(cx, cy, w, h, r, segs=4):
    pts = []
    r = min(r, w / 2, h / 2)
    corners = [(cx + w / 2 - r, cy + h / 2 - r, 0), (cx - w / 2 + r, cy + h / 2 - r, 90),
               (cx - w / 2 + r, cy - h / 2 + r, 180), (cx + w / 2 - r, cy - h / 2 + r, 270)]
    for ccx, ccy, a0 in corners:
        if r <= 1e-9:
            pts.append((ccx, ccy))
            continue
        for k in range(segs + 1):
            a = math.radians(a0 + 90 * k / segs)
            pts.append((ccx + r * math.cos(a), ccy + r * math.sin(a)))
    return pts


def save(name):
    out_dir = os.path.join(ROOT, "mcr", "equipment", name)
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, name + ".blend")
    bpy.ops.wm.save_as_mainfile(filepath=path, compress=False)
    print("SAVED", path)
    return path
