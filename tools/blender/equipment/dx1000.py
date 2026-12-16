"""Yokogawa DX1000 paperless recorder, measured from the user's photo Yokogawa_DX1000_Paperless-Recorder.png
(144 mm front = 3.85 px/mm in that image) and matched to the P603 units (photo 2026-05-01-08-34-28-786).

Front 144 x 144 mm, dark slate moulded bezel with a rounded perimeter. YOKOGAWA logo in the top band
(13-52 mm from the left, 15-21 mm down). 5.5 in screen in a thin black frame, 108 x 86 mm, top edge
24 mm from the bezel top. Below it the hinged lid: a narrow lip with a centre tab, then the lid face. Measured on the CGS
close-up (2026-05-01-08-34-28, IRM-LR-603C) and the Yokogawa product photo: the power LED in a black
slot at the left (x -44..-38 mm), the 4-row channel label card (x -36..+25 mm, y -41..-61 mm, coloured
row tags), the small orange ESC key (8 x 4.5 mm at +33, -57), and the DISP/ENTER keypad: a light
steel-blue rounded diamond 25 mm across with a white arrow on each of its four lobes and a raised dark
navy centre button 11 mm across (centre +47, -50). Screen, LabelCard and Logo are UV-mapped 0..1.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import eqlib as E  # noqa: E402

E.reset()
bezel = E.material("DX_Bezel", "#33373B", rough=0.55)
lid = E.material("DX_Lid", "#2E3236", rough=0.55)
frame = E.material("DX_ScreenFrame", "#0D0E0F", rough=0.4)
screen = E.material("Screen", "#F2F4F6", rough=0.15, emit=0.6)
card = E.material("LabelCard", "#EEEEEA", rough=0.6)
recess = E.material("DX_Recess", "#1C1F22", rough=0.6)
pad = E.material("Keypad_Blue", "#4F86B3", rough=0.4)
pad_edge = E.material("Keypad_Edge", "#4F7FA6", rough=0.4)
centre = E.material("Keypad_Centre", "#1A2C45", rough=0.3)
arrow = E.material("Keypad_Arrow", "#F2F2F2", rough=0.4)
orange = E.material("Esc_Orange", "#E8782A", rough=0.35)
led = E.material("LED_Red", "#FF3A20", emit=1.5)
logo = E.material("Logo", "#E8E8E8", rough=0.4)

S = 0.144
p = E.Part("Bezel")
p.rbox(0.0, 0.0, S, S, 0.0, 0.012, 0.006, bezel, segs=4, bevel=0.0035)
p.build(bevel=0.0012, segments=3)

SX0, SX1, SY0, SY1 = -0.052, 0.052, -0.027, 0.050
p = E.Part("ScreenFrame")
p.rbox(0.0, (SY0 + SY1) / 2, SX1 - SX0 + 0.008, SY1 - SY0 + 0.008, 0.0115, 0.0128, 0.0015, frame, segs=2)
p.build(bevel=0.0004)
p = E.Part("Screen")
p.quad([(SX0, SY0, 0.0129), (SX1, SY0, 0.0129), (SX1, SY1, 0.0129), (SX0, SY1, 0.0129)], screen)
p.build(bevel=0.0)

p = E.Part("Logo")
p.quad([(-0.061, 0.0535, 0.0121), (-0.024, 0.0535, 0.0121), (-0.024, 0.0600, 0.0121), (-0.061, 0.0600, 0.0121)], logo)
p.build(bevel=0.0)

# hinged lid: lip with a centre tab just under the screen, then the lid face down to the bottom edge
p = E.Part("Lid")
p.box(-0.064, -0.0325, 0.0118, 0.064, -0.0295, 0.0138, lid)
p.box(-0.0065, -0.0345, 0.0125, 0.0065, -0.0305, 0.0146, lid)
p.box(-0.064, -0.0680, 0.0112, 0.064, -0.0335, 0.0124, lid)
p.build(bevel=0.0006)

p = E.Part("LabelFrame")
p.box(-0.0375, -0.0625, 0.0124, 0.0265, -0.0395, 0.0128, recess)
p.build(bevel=0.0003)
p = E.Part("LabelCard")
p.quad([(-0.036, -0.061, 0.0129), (0.025, -0.061, 0.0129), (0.025, -0.041, 0.0129), (-0.036, -0.041, 0.0129)], card)
p.build(bevel=0.0)

p = E.Part("PowerModule")
p.box(-0.0445, -0.0625, 0.0124, -0.0385, -0.0405, 0.0132, recess)
p.box(-0.0430, -0.0450, 0.0132, -0.0400, -0.0425, 0.0137, led)
p.build(bevel=0.0002)

p = E.Part("EscKey")
p.rbox(0.0330, -0.0570, 0.0080, 0.0045, 0.0124, 0.0142, 0.0018, orange, segs=2)
p.build(bevel=0.0005)

KX, KY = 0.047, -0.050


def diamond(r, z, n=48, pw=1.25):
    """Rounded diamond (superellipse) with its four lobes on the axes."""
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        c, s_ = math.cos(a), math.sin(a)
        # superellipse |c|^pw + |s|^pw = 1: a diamond with rounded tips on the axes
        u, v = c, s_
        rr = (abs(u) ** pw + abs(v) ** pw) ** (-1.0 / pw)
        pts.append((KX + r * rr * c, KY + r * rr * s_, z))
    return pts


p = E.Part("Keypad")
rings = [diamond(0.0125, 0.0124), diamond(0.0125, 0.0148), diamond(0.0118, 0.0156), diamond(0.0108, 0.0159)]
p.loft(rings, pad, cap_start=False, cap_end=True)
p.build(bevel=0.0, smooth_deg=40.0)
p = E.Part("KeypadArrows")
for k in range(4):
    a = math.pi / 2 * k
    cx, cy = KX + 0.0088 * math.cos(a), KY + 0.0088 * math.sin(a)
    tip = (cx + 0.0016 * math.cos(a), cy + 0.0016 * math.sin(a))
    l = (cx + 0.0016 * math.cos(a + 2.2), cy + 0.0016 * math.sin(a + 2.2))
    r = (cx + 0.0016 * math.cos(a - 2.2), cy + 0.0016 * math.sin(a - 2.2))
    p.face([p.v((*r, 0.01595)), p.v((*tip, 0.01595)), p.v((*l, 0.01595))], arrow)
p.build(bevel=0.0)
p = E.Part("KeypadCentre")
p.lathe([(0.0056, 0.0150), (0.0056, 0.0166), (0.0050, 0.0171), (0.0, 0.0173)], 32, centre, centre=(KX, KY))
p.build(bevel=0.0003)

E.save("dx1000")
