"""Square illuminated pushbutton, chrome bezel (P603 rod motion / SDV / CONTINUOUS WITHDRAW, photo
2026-05-01-08-34-28-786). Bezel 36 mm, lens 28 mm with legend (Godot Label3D). The Button part moves in."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
# Legend-strip buttons ~36 mm (strips 110 mm wide carry two columns).
E.set_xy_scale(1.0)
chrome = E.material("Bezel_Chrome", "#CBCED1", metal=0.85, rough=0.25)
dark = E.material("Bezel_Inner", "#1A1A1A", rough=0.5)
lens = E.material("Lens", "#E8C24A", rough=0.3)
p = E.Part("Bezel")
p.rbox(0, 0, 0.036, 0.036, 0.0, 0.010, 0.003, chrome, segs=2, bevel=0.0015)
p.box(-0.0155, -0.0155, 0.0095, 0.0155, 0.0155, 0.0101, dark)
p.build()
p = E.Part("Button", origin=(0, 0, 0.010))
p.rbox(0, 0, 0.029, 0.029, 0.006, 0.014, 0.002, lens, segs=2, bevel=0.001)
p.build()
E.save("square_pushbutton")
