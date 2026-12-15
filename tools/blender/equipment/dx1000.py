"""Yokogawa DX1000 paperless recorder as on P603 (APRM/RBM/IRM digital readouts), photos
2026-05-01-08-34-28-786 and 08-34-41-856, and the user's Yokogawa_DX1000_Paperless-Recorder.png.

144 x 144 mm DIN front. Charcoal bezel with chamfered edge, 5.5 in screen (112 x 84 mm) in the upper
part, hinged lip, lower strip with status LED, 4-row channel label card, orange FUNC key and the round
DISP/ENTER keypad. Screen and LabelCard faces are UV-mapped 0..1 for viewport textures in Godot.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
bezel = E.material("DX_Charcoal", "#3A3D41", rough=0.45)
dark = E.material("DX_Recess", "#1B1C1E", rough=0.5)
screen = E.material("Screen", "#F2F4F6", rough=0.2, emit=0.6)
card = E.material("LabelCard", "#EEEEEA", rough=0.6)
teal = E.material("Keypad_Teal", "#2C6474", rough=0.35)
teal_c = E.material("Keypad_Centre", "#203B47", rough=0.35)
orange = E.material("Func_Orange", "#E2741E", rough=0.35)
led = E.material("LED_Red", "#FF2A1A", emit=2.0)
logo = E.material("Logo", "#E8E8E8", rough=0.4)

S = 0.144
p = E.Part("Bezel")
p.rbox(0.0, 0.0, S, S, 0.0, 0.016, 0.005, bezel, segs=3, bevel=0.004)
p.build()

# screen window: recess frame and the screen face
SX0, SX1, SY0, SY1 = -0.056, 0.056, -0.030, 0.054
p = E.Part("ScreenFrame")
p.box(SX0 - 0.004, SY0 - 0.004, 0.0155, SX1 + 0.004, SY1 + 0.004, 0.0165, dark)
p.build()
p = E.Part("Screen")
p.quad([(SX0, SY0, 0.0167), (SX1, SY0, 0.0167), (SX1, SY1, 0.0167), (SX0, SY1, 0.0167)], screen)
p.build()

p = E.Part("Logo")
p.quad([(-0.060, 0.059, 0.0161), (-0.024, 0.059, 0.0161), (-0.024, 0.065, 0.0161), (-0.060, 0.065, 0.0161)], logo)
p.build()

# hinged lip under the screen, with the centre tab
p = E.Part("Lip")
p.box(-0.066, -0.040, 0.0150, 0.066, -0.035, 0.0185, bezel)
p.box(-0.010, -0.042, 0.0170, 0.010, -0.036, 0.0195, bezel)
p.build()

p = E.Part("LowerPanel")
p.box(-0.066, -0.068, 0.0158, 0.066, -0.041, 0.0163, dark)
p.build()

p = E.Part("LabelCard")
p.quad([(-0.050, -0.066, 0.0165), (0.012, -0.066, 0.0165), (0.012, -0.044, 0.0165), (-0.050, -0.044, 0.0165)], card)
p.build()

p = E.Part("StatusLED")
p.box(-0.062, -0.048, 0.0160, -0.058, -0.045, 0.0170, led)
p.box(-0.062, -0.064, 0.0160, -0.057, -0.051, 0.0168, dark)
p.build()

p = E.Part("FuncKey")
p.rbox(0.020, -0.063, 0.008, 0.005, 0.0150, 0.0175, 0.002, orange, segs=2)
p.build()

KX, KY = 0.045, -0.054
p = E.Part("Keypad")
p.lathe([(0.0175, 0.0150), (0.0175, 0.0175), (0.0160, 0.0188), (0.0105, 0.0188), (0.0105, 0.0180)],
        32, teal, centre=(KX, KY), cap_mat=teal)
for k in range(4):   # arrow bumps
    a = math.pi / 2 * k
    cx, cy = KX + 0.0135 * math.cos(a), KY + 0.0135 * math.sin(a)
    p.lathe([(0.0022, 0.0188), (0.0015, 0.0195), (0.0, 0.0197)], 3, teal_c, centre=(cx, cy), phase=a)
p.build()
p = E.Part("KeypadCentre")
p.lathe([(0.0100, 0.0175), (0.0100, 0.0190), (0.0085, 0.0196), (0.0, 0.0198)], 24, teal_c, centre=(KX, KY))
p.build()

E.save("dx1000")
