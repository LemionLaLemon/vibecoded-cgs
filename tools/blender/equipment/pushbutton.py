"""GE CR104P pushbutton (user photo GE_CR104P_Pushbutton.jpg; RESET buttons, photo 2026-05-01-08-34-41-856):
chrome bezel 32 mm with a knurled-look rim, flush button 24 mm (Button recoloured; moves in on press)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
chrome = E.material("Chrome", "#D7D9DB", metal=0.6, rough=0.2)
btn = E.material("Button", "#151515", rough=0.35)
p = E.Part("Bezel")
p.lathe([(0.016, 0.0), (0.016, 0.003), (0.0155, 0.009), (0.0135, 0.011), (0.0125, 0.011), (0.0125, 0.005)],
        36, chrome)
p.build()
p = E.Part("Button", origin=(0, 0, 0.005))
p.lathe([(0.0122, 0.005), (0.0122, 0.0105), (0.011, 0.0115), (0.0, 0.0117)], 28, btn)
p.build(smooth_deg=45.0)
E.save("pushbutton")
