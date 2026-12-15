"""Yokogawa DX1000 paperless recorder, measured from the user's photo Yokogawa_DX1000_Paperless-Recorder.png
(144 mm front = 3.85 px/mm in that image) and matched to the P603 units (photo 2026-05-01-08-34-28-786).

Front 144 x 144 mm, dark slate moulded bezel with a rounded perimeter. YOKOGAWA logo in the top band
(13-52 mm from the left, 15-21 mm down). 5.5 in screen in a thin black frame, 108 x 86 mm, top edge
24 mm from the bezel top. Below it the hinged lid: a narrow lip with a centre tab (37-41 mm below
centre), then the lid face with the power LED module on the left, the 4-row channel label card
(72 x 21 mm) in a recessed frame, the orange FUNC key, and the round DISP/ENTER keypad (35 mm, teal
ring with four white arrows, dark centre). Screen, LabelCard and Logo are UV-mapped 0..1.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
bezel = E.material("DX_Bezel", "#454C52", rough=0.5)
lid = E.material("DX_Lid", "#3E454B", rough=0.5)
frame = E.material("DX_ScreenFrame", "#0D0E0F", rough=0.4)
screen = E.material("Screen", "#F2F4F6", rough=0.15, emit=0.6)
card = E.material("LabelCard", "#EEEEEA", rough=0.6)
recess = E.material("DX_Recess", "#2A2F33", rough=0.6)
ring = E.material("Keypad_Ring", "#1F4F69", rough=0.4)
centre = E.material("Keypad_Centre", "#14222C", rough=0.35)
arrow = E.material("Keypad_Arrow", "#EDEDED", rough=0.4)
orange = E.material("Func_Orange", "#E8782A", rough=0.35)
led = E.material("LED_Red", "#FF3A20", emit=1.5)
logo = E.material("Logo", "#E8E8E8", rough=0.4)

S = 0.144
p = E.Part("Bezel")
p.rbox(0.0, 0.0, S, S, 0.0, 0.012, 0.006, bezel, segs=4, bevel=0.0035)
p.build(bevel=0.0012, segments=3)

SX0, SX1, SY0, SY1 = -0.054, 0.054, -0.038, 0.048
p = E.Part("ScreenFrame")
p.rbox(0.0, (SY0 + SY1) / 2, SX1 - SX0 + 0.007, SY1 - SY0 + 0.007, 0.0115, 0.0128, 0.0015, frame, segs=2)
p.build(bevel=0.0004)
p = E.Part("Screen")
p.quad([(SX0, SY0, 0.0129), (SX1, SY0, 0.0129), (SX1, SY1, 0.0129), (SX0, SY1, 0.0129)], screen)
p.build(bevel=0.0)

p = E.Part("Logo")
p.quad([(-0.059, 0.0505, 0.0121), (-0.019, 0.0505, 0.0121), (-0.019, 0.0575, 0.0121), (-0.059, 0.0575, 0.0121)], logo)
p.build(bevel=0.0)

# hinged lid: lip with centre tab, then the lid face
p = E.Part("Lid")
p.box(-0.066, -0.0415, 0.0118, 0.066, -0.0385, 0.0138, lid)
p.box(-0.0065, -0.0435, 0.0125, 0.0065, -0.0395, 0.0146, lid)
p.box(-0.066, -0.0690, 0.0112, 0.066, -0.0425, 0.0124, lid)
p.build(bevel=0.0006)

p = E.Part("LabelFrame")
p.box(-0.057, -0.0655, 0.0124, 0.017, -0.0445, 0.0128, recess)
p.build(bevel=0.0003)
p = E.Part("LabelCard")
p.quad([(-0.055, -0.064, 0.0129), (0.015, -0.064, 0.0129), (0.015, -0.046, 0.0129), (-0.055, -0.046, 0.0129)], card)
p.build(bevel=0.0)

p = E.Part("PowerModule")
p.box(-0.0675, -0.0660, 0.0124, -0.0595, -0.0450, 0.0134, recess)
p.box(-0.0660, -0.0490, 0.0134, -0.0620, -0.0465, 0.0140, led)
p.build(bevel=0.0003)

p = E.Part("FuncKey")
p.rbox(0.0215, -0.0620, 0.0090, 0.0065, 0.0124, 0.0150, 0.0022, orange, segs=2)
p.build(bevel=0.0006)

KX, KY, KR = 0.0405, -0.0550, 0.0175
p = E.Part("Keypad")
p.lathe([(KR, 0.0124), (KR, 0.0150), (KR - 0.0012, 0.0164), (0.0098, 0.0164), (0.0094, 0.0158)], 40, ring,
        centre=(KX, KY), cap_mat=ring)
for k in range(4):
    a = math.pi / 2 * k
    cx, cy = KX + 0.0135 * math.cos(a), KY + 0.0135 * math.sin(a)
    tip = (cx + 0.0022 * math.cos(a), cy + 0.0022 * math.sin(a))
    l = (cx + 0.0018 * math.cos(a + 2.3), cy + 0.0018 * math.sin(a + 2.3))
    r = (cx + 0.0018 * math.cos(a - 2.3), cy + 0.0018 * math.sin(a - 2.3))
    p.face([p.v((*r, 0.01645)), p.v((*tip, 0.01645)), p.v((*l, 0.01645))], arrow)
p.build(bevel=0.0005)
p = E.Part("KeypadCentre")
p.lathe([(0.0090, 0.0150), (0.0090, 0.0166), (0.0080, 0.0172), (0.0, 0.0174)], 32, centre, centre=(KX, KY))
p.build(bevel=0.0004)

E.save("dx1000")
