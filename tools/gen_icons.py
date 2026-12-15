"""Item icons and skill icons -> one 64px atlas."""
import math, random
from PIL import Image
from art_common import *

CELL = 64
OUT = (10, 8, 10)

def mk(ss=2):
    return Pen(CELL, CELL, 0, 0, ss)

def done(p, outline=True):
    img = p.finish()
    if outline:
        img = outline_img(img, OUT, 1)
    return img

# ---------------------------------------------------------------------------
# item icon primitives
# ---------------------------------------------------------------------------
def ico_sword(blade=(196, 200, 210), hi=(244, 246, 250), hilt=(150, 120, 66), grip=(74, 48, 30), curve=0.0, length=44, width=5.0, guard=11):
    p = mk()
    a = (16, 50); b = (16 + length * 0.82, 50 - length * 0.82)
    d = ((b[0] - a[0]), (b[1] - a[1])); L = math.hypot(*d); d = (d[0] / L, d[1] / L); n = (-d[1], d[0])
    if curve:
        # scimitar-like curve: offset mid points
        def blade_pt(t, s):
            # quadratic bend
            bend = math.sin(t * math.pi) * curve
            x = a[0] + d[0] * L * t - d[1] * bend + n[0] * s
            y = a[1] + d[1] * L * t + d[0] * bend + n[1] * s
            return (x, y)
        tip = blade_pt(1.0, 0)
        pts_top = [blade_pt(t / 6, width * (0.55 - 0.45 * t / 6)) for t in range(1, 7)]
        pts_bot = [blade_pt(t / 6, -width * (0.55 - 0.45 * t / 6)) for t in range(5, 0, -1)]
        p.poly(pts_top + [tip] + pts_bot, blade, outline=OUT, width=1.4)
        p.line([blade_pt(0.15, 0), blade_pt(0.85, 0)], hi, 1.2)
    else:
        hilt_p = (a[0] + d[0] * 7, a[1] + d[1] * 7)
        tip = (a[0] + d[0] * L, a[1] + d[1] * L)
        p.poly([(hilt_p[0] + n[0] * width, hilt_p[1] + n[1] * width), tip, (hilt_p[0] - n[0] * width, hilt_p[1] - n[1] * width)], blade, outline=OUT, width=1.4)
        p.poly([(hilt_p[0] + n[0] * width, hilt_p[1] + n[1] * width), tip, (hilt_p[0] + n[0] * 0.5, hilt_p[1] + n[1] * 0.5)], hi)
        p.line([hilt_p, tip], (110, 112, 124), 1.0)
    g = (a[0] + d[0] * 3, a[1] + d[1] * 3)
    p.capsule(g[0] + n[0] * guard, g[1] + n[1] * guard, g[0] - n[0] * guard, g[1] - n[1] * guard, 4.5, hilt, outline=OUT, outline_w=1.0)
    p.capsule((g[0] - d[0] * 2, g[1] - d[1] * 2), (a[0] - d[0] * 9, a[1] - d[1] * 9), 4.2, grip, outline=OUT, outline_w=1.0)
    pp = (a[0] - d[0] * 12, a[1] - d[1] * 12)
    p.ellipse(pp[0], pp[1], 3.4, 3.4, hilt, outline=OUT, width=1.0)
    return done(p)

def ico_axe(head=(196, 200, 210), hi=(244, 246, 250), wood=(96, 68, 40), style="single", length=42):
    p = mk()
    a = (16, 54); d = (0.69, -0.72)
    tip = (a[0] + d[0] * length, a[1] + d[1] * length)
    p.capsule(a, tip, 4.5, wood, outline=OUT, outline_w=1.0)
    p.line([(a[0] - 1, a[1] + 1), (tip[0] - 1, tip[1] + 1)], shade(wood, 1.3), 1.2)
    hd = (a[0] + d[0] * (length - 4), a[1] + d[1] * (length - 4))
    n = (-d[1], d[0])  # points right-up
    if style == "single":
        pts = [(hd[0] + n[0] * 2, hd[1] + n[1] * 2), (hd[0] + n[0] * 15 + d[0] * 5, hd[1] + n[1] * 15 + d[1] * 5),
               (hd[0] + n[0] * 17 + d[0] * -4, hd[1] + n[1] * 17 + d[1] * -4), (hd[0] + n[0] * 10 + d[0] * -8, hd[1] + n[1] * 10 + d[1] * -8)]
        p.poly(pts, head, outline=OUT, width=1.4)
        p.line([(hd[0] + n[0] * 4 + d[0] * 1, hd[1] + n[1] * 4 + d[1] * 1), (hd[0] + n[0] * 13 + d[0] * 3, hd[1] + n[1] * 13 + d[1] * 3)], hi, 1.4)
    else:  # double-bladed
        for s in (1, -1):
            pts = [(hd[0] + n[0] * s * 2 + d[0] * 3, hd[1] + n[1] * s * 2 + d[1] * 3), (hd[0] + n[0] * s * 13 + d[0] * 7, hd[1] + n[1] * s * 13 + d[1] * 7),
                   (hd[0] + n[0] * s * 15 + d[0] * -4, hd[1] + n[1] * s * 15 + d[1] * -4), (hd[0] + n[0] * s * 2 + d[0] * -6, hd[1] + n[1] * s * 2 + d[1] * -6)]
            p.poly(pts, head if s > 0 else shade(head, 0.75), outline=OUT, width=1.4)
        p.ellipse(hd[0], hd[1], 4, 4, hi, outline=OUT, width=1.0)
    return done(p)

def ico_mace(head=(170, 168, 176), hi=(230, 228, 236), wood=(86, 60, 38), style="mace", head_r=9.5):
    p = mk()
    a = (16, 52); d = (0.66, -0.75); L = 38
    tip = (a[0] + d[0] * L, a[1] + d[1] * L)
    p.capsule(a, tip, 4.6, wood, outline=OUT, outline_w=1.0)
    p.line([(a[0] - 1.2, a[1] + 1.4), (tip[0] - 1.2, tip[1] + 1.4)], shade(wood, 1.3), 1.2)
    hc = (tip[0] + d[0] * 3, tip[1] + d[1] * 3)
    if style == "club":
        p.ellipse(hc[0], hc[1], head_r, head_r * 1.15, wood, outline=OUT, width=1.6)
        p.ellipse(hc[0] - 2, hc[1] - 2, head_r * 0.45, head_r * 0.5, shade(wood, 1.3))
        for k in range(3):
            p.ellipse(hc[0] - 3 + k * 3.5, hc[1] + 2, 1.1, 1.6, shade(wood, 0.55))
    elif style == "hammer":
        p.poly([(hc[0] - 10, hc[1] - 8), (hc[0] + 8, hc[1] - 11), (hc[0] + 11, hc[1] + 6), (hc[0] - 7, hc[1] + 9)], head, outline=OUT, width=1.5)
        p.poly([(hc[0] - 9, hc[1] - 7), (hc[0] + 4, hc[1] - 9), (hc[0] + 1, hc[1] - 2), (hc[0] - 8, hc[1] - 1)], hi)
    else:
        pts = []
        spikes = 8
        for k in range(spikes * 2):
            rr = head_r * (1.4 if k % 2 == 0 else 0.9)
            ang = k * math.pi / spikes + 0.3
            pts.append((hc[0] + math.cos(ang) * rr, hc[1] + math.sin(ang) * rr))
        p.poly(pts, head, outline=OUT, width=1.5)
        p.ellipse(hc[0] - 2, hc[1] - 2, head_r * 0.55, head_r * 0.5, hi)
    return done(p)

def ico_dagger(blade=(196, 200, 210), hi=(246, 246, 250), hilt=(150, 120, 66), grip=(60, 42, 30), length=28, width=5.2):
    p = mk()
    a = (20, 50); d = (0.67, -0.74)
    hilt_p = (a[0] + d[0] * 5, a[1] + d[1] * 5); tip = (a[0] + d[0] * length, a[1] + d[1] * length)
    n = (-d[1], d[0])
    p.poly([(hilt_p[0] + n[0] * width, hilt_p[1] + n[1] * width), tip, (hilt_p[0] - n[0] * width, hilt_p[1] - n[1] * width)], blade, outline=OUT, width=1.4)
    p.line([(hilt_p[0] + n[0] * width * 0.5, hilt_p[1] + n[1] * width * 0.5), tip], hi, 1.4)
    p.capsule(a[0] + n[0] * 9, a[1] + n[1] * 9, a[0] - n[0] * 9, a[1] - n[1] * 9, 4.6, hilt, outline=OUT, outline_w=1.0)
    p.capsule(a, (a[0] - d[0] * 12, a[1] - d[1] * 12), 4.2, grip, outline=OUT, outline_w=1.0)
    return done(p)

def ico_spear(head=(196, 200, 210), hi=(246, 246, 250), wood=(96, 70, 42), length=50, leaf=True):
    p = mk()
    a = (8, 58); d = (0.62, -0.78); tip = (a[0] + d[0] * length, a[1] + d[1] * length)
    n = (-d[1], d[0])
    p.capsule(a, (tip[0] - d[0] * 9, tip[1] - d[1] * 9), 3.4, wood, outline=OUT, outline_w=1.0)
    p.line([(a[0] - 0.8, a[1] + 1), (tip[0] - d[0] * 9 - 0.8, tip[1] - d[1] * 9 + 1)], shade(wood, 1.3), 1.0)
    base = (tip[0] - d[0] * 12, tip[1] - d[1] * 12)
    if leaf:
        pts = [(base[0] + n[0] * 5, base[1] + n[1] * 5), (tip[0] + d[0] * 2, tip[1] + d[1] * 2), (base[0] - n[0] * 5, base[1] - n[1] * 5), (base[0] - d[0] * 4, base[1] - d[1] * 4)]
        p.poly(pts, head, outline=OUT, width=1.4)
        p.line([base, tip], hi, 1.3)
    else:
        p.poly([(base[0] + n[0] * 6, base[1] + n[1] * 6), tip, (base[0] - n[0] * 6, base[1] - n[1] * 6)], head, outline=OUT, width=1.4)
        p.line([base, tip], hi, 1.2)
    return done(p)

def ico_bow(wood=(120, 84, 48), hi=(170, 124, 74), string=(220, 214, 196), style="short", arrow=True):
    p = mk()
    if style == "xbow":
        # stock & limbs
        p.capsule((14, 48), (50, 20), 6, wood, outline=OUT, outline_w=1.2)
        p.line([(17, 46), (48, 22)], hi, 1.4)
        limb_c = (42, 16)
        p.capsule((22, 10), (50, 6), 4.5, (70, 56, 44), outline=OUT, outline_w=1.0)
        p.line([(24, 9), (40, 14)], string, 1.4); p.line([(40, 14), (50, 7)], string, 1.4)
        p.capsule((22, 12), (46, 22), 2.6, (214, 206, 188))
        p.ellipse(48, 22, 3, 3, (200, 200, 210), outline=OUT, width=1.0)
    else:
        # curved bow on right, string
        bend = 22 if style == "long" else 17
        ctrl = (50, 32)
        top = (34, 6); bot = (34, 58)
        for k in range(10):
            t0 = k / 10; t1 = (k + 1) / 10
            def q(t):
                x = (1 - t) ** 2 * top[0] + 2 * (1 - t) * t * (ctrl[0] + (bend - 17)) + t * t * bot[0]
                y = (1 - t) ** 2 * top[1] + 2 * (1 - t) * t * ctrl[1] + t * t * bot[1]
                return (x, y)
            p.capsule(q(t0), q(t1), 4.6 if style != "long" else 5.0, wood, outline=OUT, outline_w=1.0)
        p.line([(top[0] - 2, top[1] + 2), (top[0] - 2, bot[1] - 2)], string, 1.3)
        p.line([(top[0] - 2, bot[1] - 2), (bot[0] - 2, bot[1] - 2)], string, 1.3)
        if arrow:
            p.capsule((14, 52), (52, 14), 2.4, (190, 170, 126))
            p.poly([(54, 11), (58, 18), (50, 16)], (210, 210, 220), outline=OUT, width=0.8)
            p.line([(14, 52), (10, 48)], (110, 60, 60), 2.4); p.line([(14, 52), (18, 56)], (110, 60, 60), 2.4)
    return done(p)

def ico_staff(wood=(100, 72, 44), glow=(120, 190, 255), orb=True, style="staff", long_=True):
    p = mk()
    a = (10, 56) if long_ else (20, 50); b = (48, 12) if long_ else (42, 22)
    p.capsule(a, b, 4.8, wood, outline=OUT, outline_w=1.2)
    p.line([(a[0] - 1, a[1]), (b[0] - 1, b[1])], shade(wood, 1.3), 1.2)
    if style == "gnarled":
        p.capsule((b[0] - 3, b[1] + 5), (b[0] + 6, b[1] - 2), 4.0, wood, outline=OUT, outline_w=1.0)
        p.capsule((b[0] + 3, b[1] + 2), (b[0] + 10, b[1] + 6), 3.2, wood, outline=OUT, outline_w=1.0)
    hc = (b[0] + 5, b[1] - 4)
    if orb:
        p.ellipse(hc[0], hc[1], 10, 10, glow + (150,))
        p.ellipse(hc[0], hc[1], 6.5, 6.5, shade(glow, 1.15), outline=OUT, width=1.2)
        p.ellipse(hc[0] - 2, hc[1] - 2, 2.2, 2.2, (255, 255, 255))
        for s in (-1, 1):
            p.capsule((hc[0] - s * 5, hc[1] + 5), (hc[0] - s * 10, hc[1] + 10), 2.6, shade(wood, 1.3), outline=OUT, outline_w=0.8)
    else:
        p.ellipse(hc[0], hc[1], 6, 6, glow + (150,))
        p.ellipse(hc[0], hc[1], 3.5, 3.5, glow, outline=OUT, width=1.0)
    return done(p)

def ico_armor(col=(120, 96, 66), hi=None, dark=None, trim=(180, 150, 90), style="leather"):
    p = mk()
    hi = hi or shade(col, 1.28); dark = dark or shade(col, 0.62)
    # torso outline (front)
    pts = [(22, 14), (30, 8), (34, 12), (40, 12), (44, 8), (52, 14), (58, 26), (52, 34), (48, 28), (48, 54), (24, 54), (26, 38), (20, 44), (14, 32)]
    p.poly(pts, col, outline=OUT, width=2.0)
    # shading side
    p.poly([(36, 14), (44, 8), (52, 14), (58, 26), (52, 34), (48, 28), (48, 54), (36, 54)], dark)
    p.poly([(24, 14), (29, 9), (33, 16), (28, 40), (21, 42), (16, 31)], hi)
    if style == "quilted":
        for k in range(5):
            p.line([(27 + k * 4, 18), (33 + k * 4, 52)], dark, 1.0)
            p.line([(24, 24 + k * 6), (48, 24 + k * 6)], dark, 1.0)
    elif style == "leather":
        p.line([(36, 14), (36, 52)], dark, 2.0)
        p.line([(24, 36), (48, 36)], (60, 42, 28), 2.4)
        p.line([(25, 22), (34, 30)], hi, 1.4)
        for k in range(3):
            p.ellipse(38, 22 + k * 8, 1.6, 1.6, (220, 200, 150))
    elif style == "ring":
        for yy in range(18, 52, 7):
            for xx in range(26, 48, 6):
                p.ellipse(xx + (3 if (yy // 7) % 2 else 0), yy, 2.2, 2.2, (150, 150, 160), outline=OUT, width=0.5)
    elif style == "chain":
        for yy in range(16, 54, 5):
            for xx in range(24, 50, 5):
                p.ellipse(xx + (2 if (yy // 5) % 2 else 0), yy, 2.0, 1.6, hi if (xx + yy) % 3 else dark)
    elif style == "scale":
        for row in range(5):
            for c in range(4):
                xx = 26 + c * 6 + (3 if row % 2 else 0)
                p.arc(xx - 3, 16 + row * 7, xx + 3, 22 + row * 7, 0, 180, hi if row % 2 == 0 else dark, width=1.0)
    elif style == "splint":
        for k in range(4):
            p.line([(27 + k * 6, 14), (29 + k * 6, 54)], (70, 60, 54), 2.4)
            p.line([(26 + k * 6, 16), (28 + k * 6, 52)], hi, 1.0)
    elif style == "plate":
        p.poly([(33, 14), (37, 14), (37, 52), (33, 52)], hi)
        p.ellipse(37, 32, 7, 10, None, outline=trim, width=1.6)
    # shoulder pads & collar
    for s, cx in ((-1, 20), (1, 54)):
        p.ellipse(cx, 20, 7, 6, col if s > 0 else hi, outline=OUT, width=1.4)
    p.line([(28, 11), (36, 17), (44, 11)], trim, 2.0)
    p.line([(24, 54), (48, 54)], trim, 2.2)
    return done(p)

def ico_helmet(col=(160, 162, 172), hi=(228, 230, 238), dark=None, trim=(190, 160, 90), style="helm"):
    p = mk()
    hi = hi or shade(col, 1.3); dark = dark or shade(col, 0.6)
    if style == "cap":
        p.ellipse(32, 30, 16, 12, col, outline=OUT, width=1.8)
        p.poly([(16, 30), (48, 30), (54, 40), (10, 40)], dark, outline=OUT, width=1.5)
        p.arc(20, 18, 44, 38, 190, 330, hi, width=2.2)
    elif style == "skullcap":
        p.arc(14, 22, 50, 56, 180, 360, col, width=14, outline=OUT, outline_width=1.4)
        p.poly([(14, 40), (50, 40), (50, 48), (14, 48)], dark, outline=OUT, width=1.4)
        p.line([(18, 36), (30, 28)], hi, 2.4)
        p.ellipse(32, 36, 3, 3, trim, outline=OUT, width=1.0)
    elif style == "mask":
        p.poly([(18, 18), (46, 18), (50, 34), (40, 54), (24, 54), (14, 34)], (214, 204, 176), outline=OUT, width=2.0)
        p.ellipse(24, 30, 5, 3.5, (24, 18, 16)); p.ellipse(40, 30, 5, 3.5, (24, 18, 16))
        p.line([(32, 34), (32, 44)], dark, 2.0)
        p.line([(26, 48), (32, 50), (38, 48)], dark, 1.6)
        p.line([(20, 18), (32, 10), (44, 18)], trim, 2.6)
    elif style == "great":
        p.arc(14, 10, 50, 54, 180, 360, col, width=18, outline=OUT, outline_width=1.6)
        p.poly([(14, 32), (50, 32), (48, 54), (16, 54)], col, outline=OUT, width=1.6)
        p.poly([(16, 32), (48, 32), (48, 38), (16, 38)], (20, 16, 16))
        for k in (23, 32, 41):
            p.line([(k, 39), (k, 52)], (20, 16, 16), 2.0)
        p.line([(32, 12), (32, 32)], hi, 2.6)
        p.line([(32, 32), (32, 54)], trim, 2.2)
    elif style == "crown":
        p.poly([(16, 48), (16, 22), (24, 34), (32, 14), (40, 34), (48, 22), (48, 48)], (226, 190, 90), outline=OUT, width=2.0)
        p.line([(18, 44), (46, 44)], (150, 110, 40), 2.4)
        for k, c in ((24, (190, 40, 50)), (32, (60, 120, 220)), (40, (190, 40, 50))):
            p.ellipse(k, 40, 2.6, 2.6, c, outline=OUT, width=0.8)
        p.line([(22, 26), (24, 36)], (255, 236, 160), 1.6)
    else:
        p.arc(14, 14, 50, 58, 180, 360, col, width=17, outline=OUT, outline_width=1.6)
        p.poly([(15, 36), (49, 36), (47, 50), (17, 50)], col, outline=OUT, width=1.6)
        p.poly([(29, 34), (35, 34), (35, 56), (32, 60), (29, 56)], col, outline=OUT, width=1.4)
        p.line([(20, 34), (32, 22)], hi, 2.4)
        p.line([(23, 34), (41, 34)], dark, 1.6)
        p.line([(15, 36), (49, 36)], trim, 2.0)
    return done(p)

def ico_shield(col=(140, 60, 44), trim=(190, 160, 90), style="kite", emblem=None):
    p = mk()
    hi = shade(col, 1.25); dark = shade(col, 0.66)
    if style == "buckler":
        p.ellipse(32, 32, 17, 18, col, outline=OUT, width=2.0)
        p.ellipse(32, 32, 17, 18, None, outline=trim, width=2.2)
        p.ellipse(32, 32, 6, 6, trim, outline=OUT, width=1.2)
        p.arc(20, 20, 44, 44, 200, 300, hi, width=2.2)
    elif style == "kite":
        pts = [(14, 12), (50, 12), (48, 34), (32, 58), (16, 34)]
        p.poly(pts, col, outline=OUT, width=2.2)
        p.poly([(14, 12), (32, 12), (32, 58), (16, 34)], hi)
        p.line([(30, 12), (30, 56)], trim, 2.0)
        p.line([(14, 24), (50, 24)], trim, 2.0)
        p.ellipse(30, 30, 5, 5, trim, outline=OUT, width=1.2)
        p.line([(14, 12), (50, 12)], trim, 2.4)
    elif style == "tower":
        pts = [(12, 10), (52, 10), (52, 44), (44, 56), (20, 56), (12, 44)]
        p.poly(pts, col, outline=OUT, width=2.2)
        p.poly([(12, 10), (32, 10), (32, 56), (20, 56), (12, 44)], hi)
        p.line([(32, 10), (32, 56)], trim, 2.2); p.line([(12, 30), (52, 30)], trim, 2.2)
        p.line([(12, 12), (52, 12)], trim, 2.4)
        for k in (18, 32, 46):
            p.ellipse(k, 14, 1.8, 1.8, (230, 220, 200))
    else:  # large / oval
        p.ellipse(32, 32, 16, 22, col, outline=OUT, width=2.0)
        p.ellipse(32, 32, 16, 22, None, outline=trim, width=2.2)
        p.ellipse(26, 28, 7, 12, hi)
        p.line([(32, 12), (32, 52)], trim, 2.0); p.line([(17, 30), (47, 30)], trim, 2.0)
        p.ellipse(32, 30, 4.5, 4.5, trim, outline=OUT, width=1.0)
    return done(p)

def ico_gloves(col=(112, 82, 52), trim=(160, 132, 86), style="leather"):
    p = mk()
    hi = shade(col, 1.28); dark = shade(col, 0.62)
    if style == "gauntlets":
        p.poly([(20, 54), (22, 30), (26, 12), (36, 10), (46, 14), (50, 34), (48, 54)], col, outline=OUT, width=2.0)
        p.poly([(22, 30), (26, 12), (36, 10), (38, 30)], hi)
        for k in range(3):
            p.line([(30 + k * 5, 14), (30 + k * 5, 34)], dark, 1.6)
        p.line([(22, 36), (48, 36)], trim, 2.4)
        p.ellipse(36, 46, 4, 4, trim, outline=OUT, width=1.0)
    elif style == "chain":
        p.poly([(22, 54), (22, 28), (27, 14), (45, 14), (48, 30), (46, 54)], col, outline=OUT, width=2.0)
        for yy in range(20, 52, 5):
            for xx in range(25, 46, 5):
                p.ellipse(xx, yy, 2.0, 1.7, hi if xx % 2 else dark)
        p.line([(22, 30), (48, 30)], trim, 2.0)
    else:
        p.poly([(20, 52), (22, 30), (26, 14), (36, 12), (44, 16), (48, 34), (46, 52)], col, outline=OUT, width=2.0)
        p.poly([(22, 30), (26, 14), (36, 12), (37, 30)], hi)
        p.poly([(24, 36), (38, 38), (40, 52), (20, 52)], dark)
        p.line([(22, 34), (48, 34)], trim, 2.2)
        p.line([(36, 16), (37, 32)], dark, 1.4)
        if style == "heavy":
            p.line([(26, 24), (34, 26)], trim, 1.6)
    return done(p)

def ico_boots(col=(104, 74, 46), trim=(170, 140, 90), style="leather"):
    p = mk()
    hi = shade(col, 1.3); dark = shade(col, 0.6)
    if style == "greaves":
        p.poly([(22, 54), (24, 12), (40, 12), (42, 34), (54, 44), (54, 54)], col, outline=OUT, width=2.0)
        p.poly([(24, 12), (32, 12), (31, 44), (54, 46), (54, 54), (22, 54)], hi)
        p.line([(24, 30), (42, 30)], trim, 2.2)
        p.line([(33, 14), (33, 30)], dark, 1.8)
        p.ellipse(38, 40, 3, 3, trim, outline=OUT, width=1.0)
    elif style == "chain":
        p.poly([(22, 54), (24, 16), (40, 16), (41, 36), (52, 46), (52, 54)], col, outline=OUT, width=2.0)
        for yy in range(20, 52, 5):
            for xx in range(24, 50, 5):
                p.ellipse(xx, yy, 2.0, 1.7, hi if xx % 2 else dark)
        p.line([(24, 26), (41, 26)], trim, 2.0)
        p.line([(22, 54), (52, 54)], trim, 2.2)
    else:
        p.poly([(22, 52), (24, 16), (40, 16), (41, 38), (52, 46), (52, 54), (22, 54)], col, outline=OUT, width=2.0)
        p.poly([(24, 16), (32, 16), (31, 42), (44, 48), (44, 54), (22, 54)], hi)
        p.line([(24, 28), (41, 28)], trim, 2.4)
        p.line([(24, 50), (52, 50)], dark, 2.2)
        if style == "heavy":
            p.capsule((24, 20), (40, 20), 4.5, trim, outline=OUT, outline_w=0.8)
    return done(p)

def ico_belt(col=(104, 74, 46), trim=(190, 160, 90), style="sash"):
    p = mk()
    hi = shade(col, 1.3); dark = shade(col, 0.62)
    if style == "sash":
        p.poly([(10, 26), (54, 22), (56, 40), (12, 44)], col, outline=OUT, width=2.0)
        p.line([(12, 30), (54, 26)], hi, 2.2)
        p.line([(13, 41), (55, 37)], dark, 2.0)
        p.capsule((30, 26), (24, 48), 5.0, col, outline=OUT, outline_w=1.0)
    elif style == "plated":
        for k in range(3):
            x = 12 + k * 15
            p.poly([(x, 22), (x + 14, 21), (x + 14, 43), (x, 44)], col, outline=OUT, width=1.8)
            p.line([(x + 3, 26), (x + 10, 25)], hi, 1.8)
        p.ellipse(32, 32, 7, 7, trim, outline=OUT, width=1.4)
        p.ellipse(32, 32, 3, 3, dark)
    else:
        p.poly([(12, 24), (52, 24), (52, 40), (12, 40)], col, outline=OUT, width=2.0)
        p.line([(13, 28), (51, 28)], hi, 2.0)
        p.ellipse(32, 32, 7, 8, trim, outline=OUT, width=1.4)
        p.ellipse(32, 32, 3, 4, dark)
        for k in (19, 45):
            p.ellipse(k, 32, 1.8, 1.8, (30, 24, 20))
    return done(p)

def ico_ring(metal=(200, 196, 190), gem=(190, 40, 50), band=9, big=False):
    p = mk()
    hi = shade(metal, 1.3); dark = shade(metal, 0.6)
    p.ellipse(32, 36, 15, 15, None, outline=OUT, width=band + 2.5)
    p.ellipse(32, 36, 15, 15, None, outline=metal, width=band)
    p.arc(20, 24, 44, 48, 200, 300, hi, width=2.4)
    p.arc(20, 24, 44, 48, 20, 120, dark, width=2.0)
    r = 8 if big else 6
    p.ellipse(32, 19, r, r + 1, gem, outline=OUT, width=1.6)
    p.ellipse(29, 16, r * 0.35, r * 0.3, (255, 255, 255))
    p.ellipse(35, 22, r * 0.3, r * 0.3, shade(gem, 0.6))
    return done(p)

def ico_amulet(metal=(206, 180, 100), gem=(90, 160, 230), style=0):
    p = mk()
    p.arc(10, 6, 54, 46, 20, 160, metal, width=3.0, outline=OUT, outline_width=1.0)
    p.arc(10, 6, 54, 46, 20, 80, shade(metal, 1.3), width=1.4)
    if style == 0:
        p.poly([(32, 26), (42, 38), (32, 56), (22, 38)], gem, outline=OUT, width=1.8)
        p.line([(32, 28), (26, 38)], (255, 255, 255), 1.6)
        p.line([(32, 28), (38, 38)], shade(gem, 0.7), 1.4)
    elif style == 1:
        p.ellipse(32, 40, 11, 12, gem, outline=OUT, width=1.8)
        p.ellipse(28, 36, 4, 4, (255, 255, 255))
        p.ellipse(32, 40, 13, 14, None, outline=metal, width=2.2)
    else:
        p.poly([(24, 32), (40, 32), (40, 46), (32, 56), (24, 46)], metal, outline=OUT, width=1.8)
        p.ellipse(32, 41, 5, 5, gem, outline=OUT, width=1.2)
        p.line([(26, 35), (38, 35)], shade(metal, 1.3), 1.6)
    return done(p)

def ico_potion(liquid=(200, 40, 40), hi=(255, 170, 150), size="small", shape="round", stopper=(140, 100, 60)):
    p = mk()
    glass = (196, 210, 220, 110)
    w = {"small": 1.0, "large": 1.28}[size]
    if shape == "round":
        cx, cy, r = 32, 38, 13 * w
        p.ellipse(cx, cy, r, r, glass, outline=OUT, width=1.8)
        # liquid fill lower ~70%
        p.d.chord([(cx - r + 2) * p.ss, (cy - r + 2) * p.ss, (cx + r - 2) * p.ss, (cy + r - 2) * p.ss], 0, 180, fill=c255(liquid))
        p.ellipse(cx, cy + 1, r - 4, r - 4, liquid)
        p.d.rectangle([(cx - r + 2) * p.ss, (cy - 1) * p.ss, (cx + r - 2) * p.ss, (cy + r - 3) * p.ss], fill=c255(liquid))
        p.ellipse(cx - r * 0.35, cy - r * 0.35, r * 0.3, r * 0.22, hi + (220,))
        p.ellipse(cx + r * 0.3, cy + r * 0.25, r * 0.18, r * 0.28, shade(liquid, 0.7))
        # neck & stopper
        p.poly([(cx - 5, cy - r + 2), (cx - 4, cy - r - 7), (cx + 4, cy - r - 7), (cx + 5, cy - r + 2)], glass, outline=OUT, width=1.4)
        p.ellipse(cx, cy - r - 9, 5.4, 3.8, stopper, outline=OUT, width=1.3)
        p.line([(cx - 5, cy - r - 2), (cx + 5, cy - r - 2)], shade(liquid, 0.7), 1.6)
    elif shape == "flask":
        # conical flask
        p.poly([(22, 52), (32, 26), (32, 14), (40, 14), (40, 26), (50, 52)], glass, outline=OUT, width=1.8)
        p.poly([(24, 52), (30, 36), (44, 36), (50, 52)], liquid)
        p.ellipse(30, 42, 3.4, 5.4, hi + (220,))
        p.ellipse(34, 12, 5.2, 3.6, stopper, outline=OUT, width=1.3)
        p.line([(28, 30), (36, 30)], shade(liquid, 0.7), 1.8)
    else:  # tall
        p.poly([(22, 52), (23, 26), (32, 20), (41, 26), (42, 52)], glass, outline=OUT, width=1.8)
        p.poly([(24, 51), (25, 34), (40, 34), (41, 51)], liquid)
        p.ellipse(28, 40, 2.6, 5, hi + (220,))
        p.poly([(29, 22), (29, 12), (37, 12), (37, 22)], glass, outline=OUT, width=1.3)
        p.ellipse(33, 10, 5.4, 3.6, stopper, outline=OUT, width=1.3)
        p.line([(25, 33), (39, 33)], shade(liquid, 0.7), 1.6)
    return done(p)

def ico_scroll(seal=(190, 40, 40), ribbon=(206, 180, 100)):
    p = mk()
    p.poly([(14, 22), (50, 20), (52, 46), (16, 48)], (220, 206, 172), outline=OUT, width=2.0)
    p.ellipse(14, 22, 4, 4.5, (182, 162, 124), outline=OUT, width=1.4)
    p.ellipse(50, 20, 4, 4.5, (182, 162, 124), outline=OUT, width=1.4)
    p.ellipse(16, 48, 4, 4.5, (182, 162, 124), outline=OUT, width=1.4)
    p.ellipse(52, 46, 4, 4.5, (182, 162, 124), outline=OUT, width=1.4)
    for k in range(4):
        p.line([(24, 27 + k * 5), (42, 26 + k * 5)], (86, 66, 46), 1.4)
    p.ellipse(33, 36, 5, 5, seal, outline=OUT, width=1.2)
    p.line([(33, 40), (30, 52)], ribbon, 2.4); p.line([(33, 40), (37, 52)], ribbon, 2.4)
    return done(p)

def ico_tome(cover=(110, 40, 36), trim=(200, 170, 90), symbol=(220, 200, 140)):
    p = mk()
    p.poly([(12, 16), (48, 12), (54, 18), (54, 52), (18, 56), (12, 50)], cover, outline=OUT, width=2.2)
    p.poly([(18, 20), (48, 16), (48, 48), (18, 52)], shade(cover, 1.2))
    p.line([(12, 16), (18, 20), (18, 52), (12, 50)], (214, 204, 180), 1.4)
    p.poly([(18, 20), (48, 16), (48, 48), (18, 52)], None, outline=trim, width=1.8)
    p.ellipse(33, 34, 7, 7, None, outline=symbol, width=2.0)
    p.line([(26, 34), (40, 34)], symbol, 1.8); p.line([(33, 27), (33, 41)], symbol, 1.8)
    p.line([(48, 16), (54, 18), (54, 52), (48, 48)], (60, 44, 30), 2.0)
    return done(p)

def ico_gold(pile=True):
    p = mk()
    cols = [(226, 190, 90), (250, 226, 140), (160, 126, 50)]
    for (cx, cy, rx, ry, c) in [(22, 46, 8, 4, cols[0]), (34, 48, 8, 4.2, cols[1]), (44, 44, 7, 3.8, cols[0]), (28, 40, 8, 4, cols[1]), (40, 38, 8, 4, cols[0]), (33, 32, 8, 4, cols[1]), (30, 26, 7, 3.6, cols[0])]:
        p.ellipse(cx, cy, rx, ry, c, outline=(70, 48, 16), width=1.2)
        p.arc(cx - rx * 0.7, cy - ry, cx + rx * 0.7, cy + ry, 200, 340, (255, 246, 190), width=1.2)
    p.ellipse(48, 50, 5, 3, cols[1], outline=(70, 48, 16), width=1.0)
    return done(p)

def ico_rune(stone=(176, 158, 124), glyph=(58, 38, 26)):
    p = mk()
    p.poly([(18, 20), (46, 16), (52, 28), (50, 48), (26, 54), (14, 42)], stone, outline=OUT, width=2.2)
    p.poly([(22, 24), (42, 21), (46, 30), (44, 44), (28, 48), (20, 39)], shade(stone, 1.14))
    p.line([(32, 26), (32, 44)], glyph, 2.4)
    p.line([(32, 30), (26, 33)], glyph, 2.0)
    p.line([(32, 34), (38, 31)], glyph, 2.0)
    p.line([(32, 38), (27, 42)], glyph, 2.0)
    p.line([(32, 40), (37, 43)], glyph, 2.0)
    p.poly([(46, 16), (52, 28), (47, 26)], shade(stone, 0.72), outline=OUT, width=1.2)
    p.arc(18, 22, 40, 48, 190, 250, (235, 228, 210), width=1.4)
    return done(p)

def ico_gem(col=(210, 50, 60), hi=(255, 180, 180)):
    p = mk()
    p.poly([(32, 10), (48, 24), (44, 50), (32, 58), (20, 50), (16, 24)], shade(col, 0.82), outline=OUT, width=2.0)
    p.poly([(32, 12), (46, 25), (32, 34), (18, 25)], col, outline=OUT, width=1.4)
    p.poly([(18, 26), (32, 35), (22, 49)], shade(col, 1.18))
    p.poly([(32, 35), (46, 26), (42, 49)], shade(col, 0.9))
    p.poly([(22, 50), (32, 36), (42, 50), (32, 57)], shade(col, 0.62))
    p.line([(32, 12), (32, 35)], hi, 1.4)
    p.line([(22, 49), (32, 35)], hi, 1.2)
    p.ellipse(25, 21, 3.0, 2.2, (255, 255, 255))
    return done(p)

def ico_charm(style="small", col=(150, 110, 70), trim=(214, 186, 120), glint=(120, 200, 240)):
    p = mk()
    if style == "small":
        p.ellipse(32, 34, 14, 16, col, outline=OUT, width=2.0)
        p.ellipse(32, 34, 10, 12, None, outline=trim, width=2.2)
        p.ellipse(32, 34, 4.2, 5.2, glint, outline=OUT, width=1.2)
    elif style == "large":
        p.poly([(22, 10), (42, 10), (48, 44), (32, 56), (16, 44)], col, outline=OUT, width=2.0)
        p.poly([(25, 15), (39, 15), (43, 42), (32, 51), (21, 42)], None, outline=trim, width=2.0)
        p.poly([(32, 22), (38, 33), (32, 44), (26, 33)], glint, outline=OUT, width=1.3)
    else:
        p.poly([(20, 8), (44, 8), (50, 40), (42, 56), (22, 56), (14, 40)], col, outline=OUT, width=2.2)
        p.poly([(24, 13), (40, 13), (45, 39), (39, 50), (25, 50), (19, 39)], None, outline=trim, width=2.0)
        p.ellipse(32, 30, 5, 5, glint, outline=OUT, width=1.4)
        p.line([(32, 24), (32, 36)], trim, 1.6)
        p.line([(27, 30), (37, 30)], trim, 1.6)
    return done(p)

def ico_jewel(col=(120, 190, 240)):
    p = mk()
    p.ellipse(32, 34, 16, 18, (196, 168, 84), outline=OUT, width=2.2)
    p.ellipse(32, 34, 12, 14, None, outline=(240, 214, 130), width=2.0)
    p.poly([(32, 22), (40, 34), (32, 46), (24, 34)], col, outline=OUT, width=1.4)
    p.line([(32, 22), (32, 34)], (255, 255, 255), 1.3)
    p.ellipse(28, 30, 2.2, 3.0, (255, 255, 255))
    return done(p)

def ico_orb(col=(90, 150, 240), metal=(214, 184, 100)):
    p = mk()
    p.ellipse(32, 26, 16, 16, shade(col, 0.5), outline=OUT, width=2.2)
    p.ellipse(32, 26, 13, 13, col)
    p.ellipse(26, 20, 4.5, 3.2, (255, 255, 255))
    p.ellipse(37, 31, 3.5, 5.0, shade(col, 0.7))
    p.poly([(20, 28), (18, 42), (26, 52), (34, 40)], metal, outline=OUT, width=1.8)
    p.poly([(32, 44), (32, 58), (38, 54), (42, 46)], metal, outline=OUT, width=1.6)
    return done(p)

def ico_head(col=(170, 160, 140), glow=(150, 220, 120)):
    p = mk()
    p.ellipse(32, 28, 15, 15, col, outline=OUT, width=2.2)
    p.poly([(21, 34), (43, 34), (41, 52), (24, 52)], shade(col, 0.9), outline=OUT, width=1.8)
    p.ellipse(26, 26, 4.0, 4.6, (24, 18, 16), outline=OUT, width=1.2)
    p.ellipse(38, 26, 4.0, 4.6, (24, 18, 16), outline=OUT, width=1.2)
    p.ellipse(26, 26, 1.8, 2.0, glow)
    p.ellipse(38, 26, 1.8, 2.0, glow)
    p.poly([(32, 32), (29, 38), (35, 38)], (24, 18, 16))
    for k in range(4):
        p.line([(26 + k * 4, 44), (26 + k * 4, 51)], (58, 46, 34), 1.6)
    return done(p)

def ico_pelt(col=(120, 94, 62), trim=(190, 160, 100), horn=(212, 204, 176)):
    p = mk()
    p.poly([(16, 20), (24, 12), (32, 18), (40, 12), (48, 20), (46, 38), (32, 54), (18, 38)], col, outline=OUT, width=2.2)
    p.poly([(32, 18), (42, 26), (40, 40), (32, 48), (24, 40), (22, 26)], shade(col, 1.1), outline=trim, width=1.8)
    p.poly([(14, 16), (22, 8), (24, 18)], horn, outline=OUT, width=1.6)
    p.poly([(50, 16), (42, 8), (40, 18)], horn, outline=OUT, width=1.6)
    p.ellipse(26, 30, 3.4, 2.6, (20, 16, 14))
    p.ellipse(38, 30, 3.4, 2.6, (20, 16, 14))
    p.ellipse(32, 42, 5.0, 4.0, (30, 22, 18))
    p.ellipse(32, 40, 2.6, 2.2, (200, 70, 60))
    return done(p)

def ico_claw(col=(190, 194, 204), hi=(244, 246, 250), grip=(96, 64, 40)):
    p = mk()
    p.line([(22, 54), (28, 30)], grip, 5.0)
    p.line([(40, 56), (35, 32)], grip, 5.0)
    p.poly([(28, 30), (18, 14), (26, 22), (30, 26)], col, outline=OUT, width=1.6)
    p.poly([(32, 28), (32, 10), (36, 22), (35, 28)], hi, outline=OUT, width=1.6)
    p.poly([(36, 30), (48, 16), (42, 26), (38, 30)], col, outline=OUT, width=1.6)
    p.ellipse(31, 46, 5.5, 8.0, grip, outline=OUT, width=1.8)
    p.line([(22, 54), (40, 56)], hi, 1.4)
    return done(p)

# item icon registry ---------------------------------------------------------
def build_item_icons():
    D = {}
    steel = (196, 200, 210); dark_steel = (128, 132, 148); rust = (168, 148, 118); gold = (226, 196, 110)
    D["sword_short"] = ico_sword(steel, hilt=(150, 120, 66), length=34, width=4.6)
    D["sword_long"] = ico_sword(steel, hilt=(170, 140, 80), length=42, width=4.6)
    D["sword_broad"] = ico_sword(steel, hilt=(150, 120, 66), length=42, width=6.4)
    D["sword_claymore"] = ico_sword(steel, hilt=(140, 112, 64), length=48, width=5.6)
    D["sword_great"] = ico_sword((176, 182, 196), hilt=(130, 104, 60), length=52, width=8.0)
    D["sword_scimitar"] = ico_sword((206, 206, 212), hilt=gold, curve=9, length=44, width=5.4)
    D["sword_rusty"] = ico_sword(rust, hi=(206, 190, 160), hilt=(96, 80, 56), length=36, width=4.8)
    D["axe_hand"] = ico_axe(steel, length=30)
    D["axe_war"] = ico_axe((186, 190, 200), length=40)
    D["axe_double"] = ico_axe((196, 200, 210), style="double", length=42)
    D["axe_great"] = ico_axe((176, 182, 196), style="double", length=50)
    D["mace_club"] = ico_mace(style="club", head_r=9)
    D["mace_spiked"] = ico_mace((166, 164, 170), style="mace", head_r=8.5)
    D["mace_morningstar"] = ico_mace((190, 188, 196), style="mace", head_r=10)
    D["mace_war"] = ico_mace((176, 174, 182), style="mace", head_r=11)
    D["mace_maul"] = ico_mace((150, 150, 160), style="hammer")
    D["dagger"] = ico_dagger(length=24, width=4.8)
    D["dagger_dirk"] = ico_dagger(length=29, width=5.4)
    D["dagger_kris"] = ico_dagger((206, 206, 214), hilt=gold, length=28, width=6.2)
    D["bow_short"] = ico_bow(style="short", arrow=False)
    D["bow_hunter"] = ico_bow(wood=(132, 92, 52), style="short", arrow=True)
    D["bow_long"] = ico_bow(wood=(116, 80, 46), style="long", arrow=True)
    D["bow_composite"] = ico_bow(wood=(86, 62, 40), hi=(210, 180, 120), style="long", arrow=True)
    D["xbow_light"] = ico_bow(wood=(128, 92, 54), style="xbow")
    D["xbow_heavy"] = ico_bow(wood=(88, 64, 44), style="xbow")
    D["javelin"] = ico_spear(length=44, leaf=False)
    D["spear"] = ico_spear(length=52, leaf=True)
    D["pilum"] = ico_spear((170, 166, 160), wood=(92, 70, 46), length=50, leaf=False)
    D["staff_short"] = ico_staff(long_=False, style="gnarled")
    D["staff_long"] = ico_staff(long_=True)
    D["staff_gnarled"] = ico_staff(wood=(88, 70, 46), style="gnarled", long_=True)
    D["staff_battle"] = ico_staff(wood=(80, 60, 44), glow=(255, 170, 60), long_=True)
    D["wand"] = ico_staff(wood=(70, 52, 40), glow=(150, 120, 240), long_=False, orb=False)
    D["wand_grim"] = ico_staff(wood=(60, 46, 40), glow=(120, 230, 140), long_=False, orb=True)
    D["wand_dragon"] = ico_staff(wood=(84, 56, 40), glow=(255, 140, 50), long_=False, orb=True)
    A = [("armor_quilted", (128, 108, 84), "quilted", (170, 140, 90)), ("armor_leather", (120, 90, 58), "leather", (160, 130, 80)),
         ("armor_hard_leather", (112, 82, 52), "leather", (180, 150, 90)), ("armor_ring", (128, 126, 132), "ring", (180, 160, 100)),
         ("armor_chain", (142, 144, 154), "chain", (190, 170, 110)), ("armor_scale", (116, 126, 116), "scale", (176, 160, 100)),
         ("armor_splint", (96, 96, 104), "splint", (154, 138, 96)), ("armor_plate", (156, 160, 172), "plate", (206, 176, 96)),
         ("armor_light_plate", (168, 170, 180), "plate", (200, 170, 90)), ("robe_cloth", (62, 70, 130), "quilted", (190, 160, 90))]
    for name, col, style, trim in A:
        D[name] = ico_armor(col, trim=trim, style=style)
    H = [("helm_cap", (110, 84, 56), "cap", (160, 130, 80)), ("helm_skullcap", (150, 152, 160), "skullcap", (190, 160, 90)),
         ("helm_helm", (160, 162, 172), "helm", (200, 170, 90)), ("helm_mask", (150, 146, 140), "mask", (200, 170, 90)),
         ("helm_great", (150, 154, 166), "great", (200, 170, 90)), ("helm_crown", (200, 170, 90), "crown", (160, 120, 50))]
    for name, col, style, trim in H:
        D[name] = ico_helmet(col, trim=trim, style=style)
    S = [("shield_buckler", (122, 86, 50), (160, 130, 80), "buckler"), ("shield_small", (120, 104, 82), (170, 150, 100), "small"),
         ("shield_large", (108, 76, 52), (166, 140, 88), "large"), ("shield_kite", (120, 52, 40), (196, 168, 96), "kite"),
         ("shield_tower", (86, 88, 100), (180, 160, 100), "tower")]
    for name, col, trim, style in S:
        D[name] = ico_shield(col, trim, style)
    G = [("gloves_leather", (112, 82, 52), (160, 132, 86), "leather"), ("gloves_heavy", (102, 74, 48), (170, 140, 90), "heavy"),
         ("gloves_chain", (136, 138, 148), (180, 160, 100), "chain"), ("gloves_gauntlets", (156, 160, 172), (200, 170, 90), "gauntlets")]
    for name, col, trim, style in G:
        D[name] = ico_gloves(col, trim, style)
    B = [("boots_leather", (104, 76, 48), (160, 132, 86), "leather"), ("boots_heavy", (92, 66, 44), (176, 146, 92), "heavy"),
         ("boots_chain", (136, 138, 148), (180, 160, 100), "chain"), ("boots_greaves", (156, 160, 172), (200, 170, 90), "greaves")]
    for name, col, trim, style in B:
        D[name] = ico_boots(col, trim, style)
    BL = [("belt_sash", (104, 76, 48), (170, 140, 88), "sash"), ("belt_light", (120, 90, 58), (186, 156, 96), "leather"),
          ("belt_heavy", (96, 70, 46), (190, 160, 96), "leather"), ("belt_plated", (146, 150, 162), (200, 170, 90), "plated")]
    for name, col, trim, style in BL:
        D[name] = ico_belt(col, trim, style)
    D["ring_silver"] = ico_ring((200, 204, 214), (90, 160, 230))
    D["ring_gold"] = ico_ring((226, 190, 96), (190, 40, 50))
    D["ring_ruby"] = ico_ring((196, 190, 176), (200, 36, 44), big=True)
    D["ring_sapphire"] = ico_ring((196, 190, 176), (60, 110, 220), big=True)
    D["ring_emerald"] = ico_ring((226, 190, 96), (50, 170, 90), big=True)
    D["amulet_1"] = ico_amulet(gem=(190, 50, 60), style=0)
    D["amulet_2"] = ico_amulet(gem=(90, 160, 230), style=1)
    D["amulet_3"] = ico_amulet(gem=(70, 190, 110), style=2)
    # potions
    red = [(190, 44, 40), (214, 76, 60), (226, 40, 44), (238, 60, 66), (250, 80, 86)]
    blue = [(44, 70, 180), (70, 110, 220), (50, 110, 236), (84, 150, 250), (110, 180, 255)]
    names_h = ["potion_minor_heal", "potion_light_heal", "potion_heal", "potion_greater_heal", "potion_super_heal"]
    names_m = ["potion_minor_mana", "potion_light_mana", "potion_mana", "potion_greater_mana", "potion_super_mana"]
    for i in range(5):
        colr = red[i]; colb = blue[i]
        size = "small" if i < 2 else ("large" if i >= 3 else "medium")
        shape = "round" if i < 3 else ("flask" if i == 3 else "tall")
        D[names_h[i]] = ico_potion(colr, shade(colr, 1.8), "large" if i >= 3 else "small", shape)
        D[names_m[i]] = ico_potion(colb, shade(colb, 1.8), "large" if i >= 3 else "small", shape)
    D["potion_rejuv"] = ico_potion((160, 60, 190), (240, 190, 255), "small", "tall")
    D["potion_full_rejuv"] = ico_potion((220, 160, 50), (255, 240, 180), "large", "tall")
    D["potion_antidote"] = ico_potion((60, 170, 80), (180, 250, 190), "small", "flask")
    D["potion_thawing"] = ico_potion((240, 120, 40), (255, 220, 170), "small", "flask")
    D["potion_stamina"] = ico_potion((220, 200, 70), (255, 250, 190), "small", "round")
    D["scroll_tp"] = ico_scroll(seal=(60, 100, 200), ribbon=(170, 190, 230))
    D["scroll_id"] = ico_scroll(seal=(190, 40, 40), ribbon=(220, 190, 120))
    D["tome_tp"] = ico_tome((40, 56, 110), (190, 170, 110), (150, 190, 250))
    D["tome_id"] = ico_tome((110, 40, 36), (200, 170, 90), (240, 220, 160))
    D["gold"] = ico_gold()
    # ---- bestiary v4 item kinds: runes, gems, charms, jewels, class items ----
    D["rune"] = ico_rune()
    D["gem_ruby"] = ico_gem((206, 52, 62), (255, 180, 180))
    D["gem_sapphire"] = ico_gem((60, 110, 224), (170, 210, 255))
    D["gem_emerald"] = ico_gem((56, 164, 96), (170, 250, 190))
    D["gem_diamond"] = ico_gem((208, 214, 224), (255, 255, 255))
    D["gem_topaz"] = ico_gem((222, 180, 60), (255, 244, 180))
    D["gem_amethyst"] = ico_gem((150, 90, 210), (224, 190, 255))
    D["gem_skull"] = ico_gem((214, 208, 190), (255, 255, 240))
    D["charm_small"] = ico_charm("small")
    D["charm_large"] = ico_charm("large")
    D["charm_grand"] = ico_charm("grand")
    D["jewel"] = ico_jewel()
    D["orb"] = ico_orb()
    D["head"] = ico_head()
    D["pelt"] = ico_pelt()
    D["claw"] = ico_claw()
    D["scepter"] = ico_mace((214, 184, 100), (250, 232, 160), wood=(96, 64, 40), style="mace", head_r=8.0)
    D["pal_shield"] = ico_shield((180, 160, 110), trim=(220, 196, 130), style="kite")
    return D

# ---------------------------------------------------------------------------
# skill icons
# ---------------------------------------------------------------------------
SKILL_ICONS = {
    # amazon
    "magic_arrow": ("arrow", (200, 190, 255)), "cold_arrow": ("arrow_ice", (120, 200, 255)),
    "multiple_shot": ("multi_arrow", (230, 210, 140)), "exploding_arrow": ("fire_arrow", (255, 150, 60)),
    "ice_arrow": ("arrow_ice", (150, 230, 255)), "strafe": ("many_arrows", (240, 210, 150)),
    "inner_sight": ("eye", (170, 190, 255)), "critical_strike": ("crit", (255, 190, 80)),
    "penetrate": ("pierce", (220, 220, 180)), "dodge": ("evade", (160, 230, 170)),
    "pierce": ("pierce", (255, 220, 120)), "valkyrie": ("valkyrie", (255, 220, 150)),
    "jab": ("jab", (230, 220, 190)), "poison_javelin": ("poison_spear", (120, 230, 110)),
    "power_strike": ("spear_bolt", (150, 200, 255)), "lightning_bolt": ("lightning_spear", (250, 240, 120)),
    "charged_strike": ("charged_spear", (255, 250, 180)), "lightning_strike": ("lightning_strike", (255, 255, 200)),
    # sorceress
    "fire_bolt": ("fire", (255, 150, 60)), "warmth": ("sun", (255, 180, 80)),
    "fireball": ("fireball", (255, 120, 40)), "fire_wall": ("fire_wall", (255, 100, 30)),
    "meteor": ("meteor", (255, 110, 40)), "fire_mastery": ("fire_mastery", (255, 140, 50)),
    "charged_bolt": ("charged_bolt", (250, 230, 100)), "static_field": ("static", (150, 200, 255)),
    "nova": ("nova", (140, 200, 255)), "lightning": ("lightning", (250, 240, 120)),
    "teleport": ("portal", (190, 150, 255)), "chain_lightning": ("chain_lightning", (255, 250, 160)),
    "lightning_mastery": ("lightning_mastery", (250, 230, 100)),
    "ice_bolt": ("ice", (140, 210, 255)), "frozen_armor": ("ice_shield", (160, 220, 255)),
    "frost_nova": ("ice_nova", (150, 220, 255)), "ice_blast": ("ice_blast", (120, 200, 255)),
    "glacial_spike": ("ice_spike", (170, 230, 255)), "blizzard": ("blizzard", (190, 230, 255)),
    "frozen_orb": ("ice_orb", (150, 220, 255)),
    # necromancer
    "amplify_damage": ("curse", (200, 60, 70)), "weaken": ("weaken", (150, 110, 170)),
    "iron_maiden": ("iron_maiden", (200, 90, 110)), "life_tap": ("life_tap", (220, 60, 80)),
    "decrepify": ("curse", (140, 160, 90)), "lower_resist": ("lower_resist", (170, 90, 200)),
    "raise_skeleton": ("skeleton", (200, 195, 170)), "skeleton_mastery": ("bone", (220, 214, 190)),
    "clay_golem": ("golem", (190, 140, 90)), "golem_mastery": ("golem", (210, 160, 100)),
    "summon_resist": ("shield", (160, 210, 150)), "revive": ("revive", (140, 230, 170)),
    "teeth": ("teeth", (220, 220, 200)), "bone_armor": ("bone_shield", (220, 214, 190)),
    "corpse_explosion": ("explode", (255, 140, 60)), "bone_spear": ("bone_spear", (220, 214, 190)),
    "bone_spirit": ("bone_spirit", (200, 240, 220)), "poison_nova": ("poison_nova", (120, 220, 100)),
    # paladin
    "sacrifice": ("heart_sword", (220, 80, 80)), "zeal": ("zeal", (255, 210, 120)),
    "charge": ("charge", (220, 200, 150)), "vengeance": ("vengeance", (200, 160, 255)),
    "blessed_hammer": ("hammer", (255, 220, 110)), "fist_of_heavens": ("foh", (255, 240, 160)),
    "prayer": ("prayer", (220, 220, 255)), "resist_fire": ("res_fire", (255, 140, 70)),
    "defiance": ("defiance", (200, 200, 220)), "holy_shield": ("holy_shield", (255, 220, 120)),
    "resist_lightning": ("res_light", (250, 240, 140)), "salvation": ("salvation", (255, 255, 210)),
    "might": ("might", (255, 150, 80)), "holy_fire": ("holy_fire", (255, 160, 60)),
    "holy_shock": ("holy_shock", (255, 240, 140)), "holy_freeze": ("holy_freeze", (150, 210, 255)),
    "fanaticism": ("fanaticism", (255, 120, 80)), "conviction": ("conviction", (200, 140, 255)),
    # barbarian
    "bash": ("bash", (230, 200, 150)), "double_swing": ("double_swing", (230, 210, 160)),
    "leap": ("leap", (200, 180, 130)), "concentrate": ("concentrate", (230, 190, 110)),
    "whirlwind": ("whirlwind", (220, 220, 230)), "berserk": ("berserk", (255, 90, 70)),
    "sword_mastery": ("sword", (220, 220, 230)), "axe_mastery": ("axe", (230, 200, 160)),
    "mace_mastery": ("mace", (220, 200, 170)), "iron_skin": ("iron_skin", (190, 190, 200)),
    "increased_stamina": ("stamina", (230, 210, 110)), "increased_speed": ("speed", (200, 230, 160)),
    "howl": ("howl", (200, 190, 230)), "find_potion": ("find_potion", (230, 120, 120)),
    "shout": ("shout", (240, 200, 120)), "battle_cry": ("battle_cry", (240, 160, 100)),
    "battle_orders": ("battle_orders", (250, 210, 110)), "war_cry": ("war_cry", (250, 140, 90)),
}

def draw_glyph(p, glyph, c, cl, cd):
    # helper shapes -----------------------------------------------------------
    def glow_circle(cx, cy, r):
        p.ellipse(cx, cy, r * 1.7, r * 1.7, c + (55,))
        p.ellipse(cx, cy, r * 1.25, r * 1.25, c + (90,))
    def sword_shape(cx, cy, ang, ln, col, w=3.2):
        d = (math.cos(ang), math.sin(ang)); n = (-d[1], d[0])
        tip = (cx + d[0] * ln, cy + d[1] * ln); base = (cx - d[0] * ln * 0.25, cy - d[1] * ln * 0.25)
        p.poly([(base[0] + n[0] * w, base[1] + n[1] * w), tip, (base[0] - n[0] * w, base[1] - n[1] * w)], col, outline=(8, 6, 10), width=1.4)
        p.line([base, tip], cd, 1.2)
        g = (cx + d[0] * ln * 0.0, cy + d[1] * ln * 0.0)
        p.capsule(cx + n[0] * w * 2.6, cy + n[1] * w * 2.6, cx - n[0] * w * 2.6, cy - n[1] * w * 2.6, 3.4, cd)
        p.capsule(base, (base[0] - d[0] * 8, base[1] - d[1] * 8), 3.4, (70, 50, 34))
    def arrow_shape(cx, cy, ang, ln, col, ice=False):
        d = (math.cos(ang), math.sin(ang)); n = (-d[1], d[0])
        tip = (cx + d[0] * ln, cy + d[1] * ln); base = (cx - d[0] * ln, cy - d[1] * ln)
        p.capsule(base, tip, 2.8, (196, 176, 130))
        p.poly([(tip[0] + d[0] * 2, tip[1] + d[1] * 2), (tip[0] - d[0] * 9 + n[0] * 5, tip[1] - d[1] * 9 + n[1] * 5), (tip[0] - d[0] * 9 - n[0] * 5, tip[1] - d[1] * 9 - n[1] * 5)], col, outline=(8, 6, 10), width=1.2)
        for s in (-1, 1):
            p.line([(base[0], base[1]), (base[0] + d[0] * 7 + n[0] * s * 4, base[1] + d[1] * 7 + n[1] * s * 4)], (200, 90, 80), 2.0)
        if ice:
            for k in range(3):
                px = cx + n[0] * (k - 1) * 6 - d[0] * 2; py = cy + n[1] * (k - 1) * 6 - d[1] * 2
                p.line([(px - 4, py - 4), (px + 4, py + 4)], cl, 1.2); p.line([(px - 4, py + 4), (px + 4, py - 4)], cl, 1.2)
    if glyph in ("fire", "fireball", "fire_mastery", "holy_fire", "fire_arrow"):
        if glyph == "fire_arrow":
            arrow_shape(32, 34, -0.75, 22, c)
            p.ellipse(43, 20, 10, 10, c + (120,)); p.ellipse(43, 19, 6, 6, (255, 220, 130))
        else:
            if glyph == "fireball":
                glow_circle(32, 36, 12)
                p.ellipse(32, 36, 11, 11, (255, 100, 30), outline=(8, 6, 10), width=1.8)
                p.ellipse(28, 31, 6, 6, (255, 190, 80)); p.ellipse(25, 27, 3, 3, (255, 250, 200))
                for k in (-1, 0, 1):
                    p.poly([(32 + k * 9, 28), (28 + k * 9, 12), (36 + k * 9, 26)], (255, 130, 40))
            else:
                for k in (-1, 0, 1):
                    x = 32 + k * 9
                    p.poly([(x - 7, 50), (x - 4, 30), (x + (k * 3), 10 + abs(k) * 8), (x + 5, 30), (x + 8, 50)], c, outline=(8, 6, 10), width=1.2)
                    p.poly([(x - 3, 48), (x, 26), (x + 3, 48)], (255, 220, 120))
                if glyph == "fire_mastery":
                    p.ellipse(32, 24, 16, 16, None, outline=cl, width=2.0)
    elif glyph in ("fire_wall", "meteor"):
        if glyph == "meteor":
            for k in range(3):
                p.line([(14 + k * 6, 12), (30 + k * 6, 30)], (255, 170, 80), 2.4)
            glow_circle(36, 38, 11)
            p.ellipse(36, 38, 11, 11, (250, 110, 40), outline=(8, 6, 10), width=1.8)
            p.ellipse(32, 33, 5, 5, (255, 210, 100))
            p.line([(22, 46), (50, 46)], (255, 150, 60), 2.4)
        else:
            for k in range(5):
                x = 12 + k * 10
                p.poly([(x - 5, 52), (x - 2, 30), (x, 16 + (k % 2) * 6), (x + 3, 32), (x + 5, 52)], c, outline=(8, 6, 10), width=1.0)
                p.line([(x, 46), (x, 28)], (255, 220, 130), 1.6)
            p.line([(8, 53), (56, 53)], cd, 2.6)
    elif glyph in ("sun",):
        glow_circle(32, 32, 10)
        p.ellipse(32, 32, 10, 10, c, outline=(8, 6, 10), width=1.6)
        for k in range(8):
            a = k * math.pi / 4
            p.capsule(32 + math.cos(a) * 15, 32 + math.sin(a) * 15, 32 + math.cos(a) * 22, 32 + math.sin(a) * 22, 3.2, c, outline=(8, 6, 10), outline_w=0.8)
    elif glyph in ("lightning", "charged_bolt", "static", "chain_lightning", "lightning_mastery", "spear_bolt", "lightning_spear", "charged_spear", "lightning_strike", "holy_shock", "res_light"):
        if glyph == "charged_bolt":
            for k, (x, y) in enumerate([(18, 22), (34, 16), (46, 30), (24, 40), (40, 46)]):
                p.ellipse(x, y, 5, 5, c + (150,)); p.ellipse(x, y, 3.2, 3.2, cl if k % 2 else c, outline=(8, 6, 10), width=0.8)
        elif glyph == "chain_lightning":
            pts = [(10, 42), (22, 24), (30, 36), (40, 14), (46, 30), (54, 40)]
            p.line(pts, c, 4.0); p.line(pts, (255, 255, 230), 1.6)
            for (x, y) in pts:
                p.ellipse(x, y, 2.6, 2.6, cl)
        elif glyph in ("spear_bolt", "lightning_spear", "charged_spear", "lightning_strike"):
            d = (0.62, -0.78)
            p.capsule((12, 54), (44, 18), 3.4, (196, 176, 130), outline=(8, 6, 10), outline_w=1.0)
            glow_circle(46, 16, 7)
            p.ellipse(46, 16, 7, 7, c, outline=(8, 6, 10), width=1.4)
            for k in range(4):
                a = k * math.pi / 2 + 0.4
                p.line([(46, 16), (46 + math.cos(a) * 15, 16 + math.sin(a) * 15)], cl, 1.6)
            if glyph == "charged_spear":
                p.ellipse(32, 34, 20, 20, None, outline=c, width=2.0)
        else:
            pts = [(36, 8), (22, 30), (32, 30), (26, 56), (46, 26), (35, 26), (44, 8)]
            p.poly(pts, c, outline=(8, 6, 10), width=1.8)
            p.line([(34, 14), (28, 28), (35, 28)], cl, 1.6)
            if glyph == "static":
                for k in range(10):
                    a = k * 0.63
                    p.ellipse(32 + math.cos(a) * (17 + (k % 3) * 3), 32 + math.sin(a) * (17 + (k % 3) * 3), 1.8, 1.8, cl)
            if glyph == "lightning_mastery":
                p.ellipse(32, 32, 23, 23, None, outline=cl, width=1.8)
    elif glyph in ("ice", "ice_blast", "ice_spike", "ice_orb", "ice_nova", "frost_nova", "ice_shield", "holy_freeze", "arrow_ice", "blizzard"):
        if glyph in ("arrow_ice",):
            arrow_shape(32, 34, -0.75, 24, c, ice=True)
        elif glyph in ("ice_orb",):
            glow_circle(32, 32, 13)
            p.ellipse(32, 32, 13, 13, c, outline=(8, 6, 10), width=1.8)
            p.ellipse(27, 27, 5, 5, (240, 250, 255))
            for k in range(6):
                a = k * math.pi / 3 + 0.2
                p.line([(32, 32), (32 + math.cos(a) * 11, 32 + math.sin(a) * 11)], cl, 1.4)
        elif glyph in ("ice_nova", "frost_nova", "blizzard"):
            for k in range(8):
                a = k * math.pi / 4
                x0 = 32 + math.cos(a) * 6; y0 = 32 + math.sin(a) * 6
                x1 = 32 + math.cos(a) * 23; y1 = 32 + math.sin(a) * 23
                p.line([(x0, y0), (x1, y1)], c, 2.6)
                p.line([(x0, y0), (x1, y1)], (235, 250, 255), 1.0)
                b = a + 0.6
                p.line([(x1, y1), (x1 - math.cos(b) * 6, y1 - math.sin(b) * 6)], c, 2.0)
            if glyph == "blizzard":
                for k in range(10):
                    p.ellipse(12 + (k * 17) % 40, 10 + (k * 13) % 44, 1.6, 1.6, (240, 250, 255))
        elif glyph == "ice_shield":
            p.poly([(32, 8), (52, 16), (50, 38), (32, 56), (14, 38), (12, 16)], c, outline=(8, 6, 10), width=2.0)
            p.line([(32, 12), (32, 52)], cl, 2.0); p.line([(17, 30), (47, 30)], cl, 2.0)
            for k in range(3):
                p.line([(32 - 8 - k * 2, 20 + k * 8), (32 + 8 + k * 2, 20 + k * 8)], (220, 245, 255), 1.0)
        else:
            # snowflake / ice bolt
            for k in range(3):
                a = k * math.pi / 3
                dx = math.cos(a) * 22; dy = math.sin(a) * 22
                p.line([(32 - dx, 32 - dy), (32 + dx, 32 + dy)], c, 3.2)
                p.line([(32 - dx, 32 - dy), (32 + dx, 32 + dy)], (240, 250, 255), 1.2)
                for s in (-1, 1):
                    ex = 32 + dx * 0.58 * s; ey = 32 + dy * 0.58 * s
                    b = a + 0.8 * s
                    p.line([(ex, ey), (ex - math.cos(b) * 8 * s, ey - math.sin(b) * 8 * s)], c, 2.0)
            glow_circle(32, 32, 5)
            if glyph in ("ice_blast", "holy_freeze"):
                p.ellipse(32, 32, 10, 10, None, outline=cl, width=2.0)
    elif glyph in ("arrow", "multi_arrow", "many_arrows", "crit", "pierce", "jab"):
        if glyph == "crit":
            p.ellipse(32, 32, 19, 19, None, outline=c, width=2.6)
            p.ellipse(32, 32, 10, 10, c, outline=(8, 6, 10), width=1.4)
            for k in range(4):
                a = k * math.pi / 2 + 0.4
                p.line([(32 + math.cos(a) * 20, 32 + math.sin(a) * 20), (32 + math.cos(a) * 28, 32 + math.sin(a) * 28)], c, 2.4)
        elif glyph == "multi_arrow":
            for k, off in enumerate((-0.28, 0.0, 0.28)):
                arrow_shape(32 + k * 6 - 6, 34 - k * 2 + 3, -0.85 + off, 22, c)
        elif glyph == "many_arrows":
            for k in range(5):
                arrow_shape(16 + k * 8, 46 - k * 7, -0.85, 14 + (k % 2) * 5, c)
        elif glyph == "pierce":
            arrow_shape(32, 32, -0.78, 24, c)
            p.line([(18, 44), (46, 44)], cd, 3.0)
            p.poly([(32, 6), (24, 20), (40, 20)], cd, outline=(8, 6, 10), width=1.0)
        elif glyph == "jab":
            for k in range(3):
                d = (0.62, -0.78)
                o = (k - 1) * 8
                p.capsule((14 + o, 54 - o * 0.4), (44 + o, 18 - o * 0.4), 3.0, (200, 180, 130), outline=(8, 6, 10), outline_w=0.9)
                p.poly([(46 + o, 14 - o * 0.4), (38 + o, 20 - o * 0.4), (44 + o, 24 - o * 0.4)], c, outline=(8, 6, 10), width=0.9)
        else:
            arrow_shape(32, 34, -0.78, 24, c)
            p.ellipse(42, 18, 8, 8, c + (80,))
    elif glyph == "eye":
        p.ellipse(32, 30, 22, 13, c + (60,))
        p.poly([(10, 30), (32, 14), (54, 30), (32, 46)], c + (170,), outline=(8, 6, 10), width=1.4)
        p.ellipse(32, 30, 8, 8, (20, 18, 30)); p.ellipse(32, 30, 4, 4, cl)
        p.ellipse(30, 28, 1.6, 1.6, (255, 255, 255))
    elif glyph in ("evade", "speed", "leap"):
        if glyph == "leap":
            p.capsule((18, 48), (34, 26), 5, c, outline=(8, 6, 10), outline_w=1.2)
            p.capsule((34, 26), (40, 40), 4.2, c, outline=(8, 6, 10), outline_w=1.2)
            p.arc(10, 40, 46, 58, 200, 340, cl, width=2.4)
            arrow_shape(40, 30, -0.7, 16, c)
        else:
            for k in range(3):
                p.arc(8 + k * 5, 14, 44 + k * 5, 50, 200, 300, c if k == 2 else cl, width=3.0)
            p.capsule((16, 46), (26, 30), 4.6, cl, outline=(8, 6, 10), outline_w=1.0)
            p.capsule((26, 30), (38, 44), 4.0, cl, outline=(8, 6, 10), outline_w=1.0)
    elif glyph in ("sword", "bash", "double_swing", "concentrate", "berserk", "sacrifice", "heart_sword", "zeal", "charge", "vengeance", "whirlwind", "axe", "mace", "might", "fanaticism", "holy_shield", "defiance", "iron_skin"):
        if glyph in ("axe",):
            p.capsule((14, 52), (44, 14), 4.6, (110, 80, 48), outline=(8, 6, 10), outline_w=1.2)
            p.poly([(36, 12), (52, 16), (50, 34), (36, 26)], c, outline=(8, 6, 10), width=1.6)
            p.line([(40, 16), (47, 28)], cl, 1.6)
        elif glyph in ("mace",):
            p.capsule((14, 52), (38, 24), 4.6, (110, 80, 48), outline=(8, 6, 10), outline_w=1.2)
            glow_circle(42, 20, 8)
            pts = []
            for k in range(16):
                rr = 12 if k % 2 == 0 else 8
                a = k * math.pi / 8
                pts.append((42 + math.cos(a) * rr, 20 + math.sin(a) * rr))
            p.poly(pts, c, outline=(8, 6, 10), width=1.6)
        elif glyph in ("holy_shield", "defiance", "iron_skin"):
            col = c if glyph == "holy_shield" else (c if glyph == "defiance" else (170, 174, 190))
            p.poly([(32, 6), (54, 14), (52, 38), (32, 58), (12, 38), (10, 14)], col, outline=(8, 6, 10), width=2.2)
            p.poly([(32, 6), (32, 58), (12, 38), (10, 14)], shade(col, 1.25))
            p.line([(32, 10), (32, 54)], cl, 2.0); p.line([(14, 26), (50, 26)], cl, 2.0)
            if glyph == "iron_skin":
                g = (150, 150, 166)
                p.capsule((32, 10), (48, 22), 8, g, outline=(8, 6, 10), outline_w=1.0)
        elif glyph == "zeal":
            for k, ang in enumerate((-1.1, -0.5, -0.9)):
                sword_shape(22 + k * 9, 40 - k * 8, ang, 20, c)
            glow_circle(40, 18, 5)
        elif glyph == "whirlwind":
            for k in range(3):
                p.arc(8 + k * 2, 8 + k * 2, 56 - k * 2, 56 - k * 2, k * 120, k * 120 + 250, cl if k else c, width=3.4)
            p.ellipse(32, 32, 4, 4, (255, 255, 255))
        elif glyph in ("charge", "leap"):
            arrow_shape(30, 36, -0.72, 21, c)
            for k in range(3):
                p.line([(12, 48 - k * 3), (26, 40 - k * 3)], cl, 2.0)
        elif glyph in ("might", "fanaticism"):
            glow_circle(32, 32, 9)
            p.ellipse(32, 32, 10, 10, c, outline=(8, 6, 10), width=1.8)
            for k in range(8):
                a = k * math.pi / 4 + (0.2 if glyph == "fanaticism" else 0)
                p.capsule(32 + math.cos(a) * 12, 32 + math.sin(a) * 12, 32 + math.cos(a) * 22, 32 + math.sin(a) * 22, 3.0, c if k % 2 else cl, outline=(8, 6, 10), outline_w=0.7)
        elif glyph == "double_swing":
            sword_shape(20, 40, -0.7, 24, c); sword_shape(44, 40, -2.44, 24, c)
            p.ellipse(32, 44, 5, 5, cd)
        elif glyph == "sacrifice":
            p.poly([(32, 52), (12, 30), (16, 16), (26, 12), (32, 22), (38, 12), (48, 16), (52, 30)], c, outline=(8, 6, 10), width=1.8)
            p.ellipse(28, 26, 4, 5, cl)
        elif glyph == "heart_sword":
            sword_shape(32, 38, -1.57, 26, c)
            p.poly([(32, 54), (18, 40), (20, 32), (27, 30), (32, 36), (37, 30), (44, 32), (46, 40)], (210, 60, 60), outline=(8, 6, 10), width=1.4)
        elif glyph == "vengeance":
            sword_shape(32, 36, -1.57, 26, c)
            for k, col in enumerate(((255, 90, 60), (255, 240, 120), (110, 190, 255))):
                p.ellipse(14 + k * 18, 50, 4, 4, col, outline=(8, 6, 10), width=1.0)
            p.ellipse(32, 32, 22, 22, None, outline=(255, 200, 120), width=1.8)
        else:
            sword_shape(32, 34, -0.78, 26, c, w=3.6 if glyph in ("concentrate", "bash") else 3.0)
            if glyph == "berserk":
                p.ellipse(32, 32, 24, 24, (255, 90, 60, 70))
                for k in range(4):
                    p.line([(14 + k * 12, 50), (20 + k * 12, 44)], (255, 130, 80), 2.0)
            if glyph == "concentrate":
                p.ellipse(32, 30, 18, 18, None, outline=cl, width=1.8)
                p.ellipse(32, 30, 3, 3, cl)
    elif glyph in ("hammer", "foh"):
        if glyph == "foh":
            glow_circle(32, 26, 12)
            p.ellipse(32, 26, 12, 12, c + (120,))
            p.line([(32, 46), (32, 12)], (250, 240, 180), 4.0)
            p.line([(20, 28), (44, 28)], (250, 240, 180), 4.0)
            for k in range(6):
                a = k * math.pi / 3
                p.line([(32 + math.cos(a) * 16, 26 + math.sin(a) * 16), (32 + math.cos(a) * 23, 26 + math.sin(a) * 23)], (255, 240, 170), 2.2)
            p.ellipse(32, 26, 4, 4, (255, 255, 240))
        else:
            p.capsule((14, 52), (36, 24), 4.6, (120, 90, 50), outline=(8, 6, 10), outline_w=1.2)
            p.poly([(26, 24), (36, 8), (52, 14), (50, 32), (38, 36)], c, outline=(8, 6, 10), width=1.8)
            p.line([(34, 14), (46, 20)], cl, 1.8)
            glow_circle(32, 32, 8)
    elif glyph in ("curse", "weaken", "iron_maiden", "life_tap", "lower_resist", "conviction"):
        if glyph in ("life_tap",):
            p.poly([(32, 54), (14, 34), (16, 20), (26, 14), (32, 22), (38, 14), (48, 20), (50, 34)], c, outline=(8, 6, 10), width=1.8)
            p.ellipse(28, 28, 4, 5, cl)
            p.capsule((46, 44), (52, 30), 4.0, (230, 230, 230), outline=(8, 6, 10), outline_w=0.8)
        elif glyph == "conviction":
            p.poly([(32, 8), (52, 14), (52, 34), (32, 56), (12, 34), (12, 14)], (40, 30, 54), outline=c, width=2.4)
            p.line([(22, 22), (42, 42)], cl, 3.0); p.line([(42, 22), (22, 42)], cl, 3.0)
            p.ellipse(32, 32, 5, 5, c)
        elif glyph == "weaken":
            p.ellipse(32, 30, 13, 15, c, outline=(8, 6, 10), width=1.8)
            p.ellipse(27, 26, 3.4, 4, (20, 14, 20)); p.ellipse(37, 26, 3.4, 4, (20, 14, 20))
            p.arc(24, 34, 40, 44, 20, 160, cl, width=2.2)
            p.line([(32, 46), (32, 54)], cd, 2.6)
        elif glyph == "iron_maiden":
            p.ellipse(32, 28, 13, 15, (170, 174, 190), outline=(8, 6, 10), width=1.8)
            for k in (-1, 0, 1):
                p.poly([(28 + k * 6, 42), (32 + k * 6, 54), (36 + k * 6, 42)], c, outline=(8, 6, 10), width=1.0)
            for k in (-1, 1):
                p.ellipse(32 + k * 6, 26, 3, 4, (20, 14, 20))
        elif glyph == "lower_resist":
            p.poly([(32, 8), (52, 16), (50, 38), (32, 56), (14, 38), (12, 16)], (50, 40, 60), outline=c, width=2.2)
            p.line([(32, 18), (32, 46)], cl, 2.6)
            p.poly([(24, 38), (32, 48), (40, 38)], c, outline=(8, 6, 10), width=1.2)
        else:
            p.ellipse(32, 32, 13, 15, c, outline=(8, 6, 10), width=1.8)
            p.ellipse(27, 28, 3.8, 4.2, (20, 14, 20)); p.ellipse(37, 28, 3.8, 4.2, (20, 14, 20))
            p.arc(23, 36, 41, 46, 190, 350, cl, width=2.4)
            for k in range(3):
                p.line([(12 + k * 3, 12 + k * 4), (18 + k * 3, 20 + k * 4)], cd, 2.0)
    elif glyph in ("skeleton", "bone", "teeth", "bone_shield", "bone_spear", "bone_spirit", "revive", "golem", "valkyrie"):
        if glyph in ("skeleton", "revive"):
            p.ellipse(32, 24, 12, 12, (212, 204, 186), outline=(8, 6, 10), width=1.8)
            p.ellipse(27, 24, 3.4, 4, (20, 16, 18)); p.ellipse(37, 24, 3.4, 4, (20, 16, 18))
            p.line([(32, 30), (32, 36)], (60, 50, 44), 2.0)
            for k in range(3):
                p.line([(26 + k * 6, 38), (26 + k * 6, 54)], (212, 204, 186), 2.6)
            p.line([(22, 44), (42, 44)], (212, 204, 186), 2.6)
            if glyph == "revive":
                p.ellipse(32, 26, 22, 22, None, outline=cl, width=2.0)
                p.ellipse(32, 8, 3, 3, cl)
        elif glyph in ("teeth",):
            for k in range(4):
                x = 14 + k * 12
                p.poly([(x - 5, 14), (x + 5, 14), (x, 30)], (214, 206, 184), outline=(8, 6, 10), width=1.4)
                p.poly([(x - 4, 50), (x + 4, 50), (x, 34)], (214, 206, 184), outline=(8, 6, 10), width=1.4)
        elif glyph == "bone_shield":
            p.poly([(32, 6), (54, 14), (52, 38), (32, 58), (12, 38), (10, 14)], (60, 56, 50), outline=(8, 6, 10), width=2.2)
            for k in range(4):
                p.arc(22, 16 + k * 8, 42, 30 + k * 8, 190, 350, (216, 208, 188), width=2.6)
            p.line([(32, 10), (32, 54)], (216, 208, 188), 2.4)
        elif glyph == "bone_spear":
            p.capsule((12, 54), (44, 22), 4.0, (212, 204, 186), outline=(8, 6, 10), outline_w=1.2)
            p.ellipse(46, 20, 10, 6, (224, 218, 200), outline=(8, 6, 10), width=1.4)
            p.ellipse(40, 26, 7, 5, c, outline=(8, 6, 10), width=1.2)
        elif glyph == "bone_spirit":
            glow_circle(32, 32, 10)
            p.ellipse(32, 32, 11, 11, (40, 60, 56), outline=c, width=2.0)
            p.ellipse(28, 30, 3, 4, cl); p.ellipse(36, 30, 3, 4, cl)
            p.line([(32, 30), (32, 38)], cl, 2.0)
        elif glyph == "golem":
            p.ellipse(32, 34, 16, 18, c, outline=(8, 6, 10), width=2.2)
            p.ellipse(24, 48, 6, 7, shade(c, 0.75), outline=(8, 6, 10), width=1.4)
            p.ellipse(40, 48, 6, 7, shade(c, 0.75), outline=(8, 6, 10), width=1.4)
            p.ellipse(27, 30, 2.6, 3.4, (255, 210, 100)); p.ellipse(37, 30, 2.6, 3.4, (255, 210, 100))
            p.line([(26, 40), (38, 40)], (40, 30, 24), 2.2)
            for k in range(3):
                p.line([(24 + k * 8, 16), (26 + k * 8, 10)], shade(c, 1.3), 3.0)
        elif glyph == "valkyrie":
            p.ellipse(32, 20, 8, 9, (232, 200, 150), outline=(8, 6, 10), width=1.6)
            p.poly([(24, 28), (40, 28), (44, 50), (20, 50)], (220, 214, 200), outline=(8, 6, 10), width=1.8)
            p.capsule((44, 54), (44, 8), 3.0, (230, 220, 180), outline=(8, 6, 10), outline_w=1.0)
            p.poly([(40, 8), (44, 2), (48, 8), (44, 14)], c, outline=(8, 6, 10), width=1.0)
            for s in (-1, 1):
                p.poly([(24 + s * 4, 30), (24 + s * 18, 22), (24 + s * 14, 40)], (240, 236, 220), outline=(8, 6, 10), width=1.2)
        else:  # bone
            p.capsule((14, 50), (50, 14), 7, (214, 206, 186), outline=(8, 6, 10), outline_w=1.6)
            p.ellipse(14, 50, 6, 6, (214, 206, 186), outline=(8, 6, 10), width=1.4)
            p.ellipse(50, 14, 6, 6, (214, 206, 186), outline=(8, 6, 10), width=1.4)
    elif glyph in ("poison_nova", "poison_spear", "explode"):
        if glyph == "explode":
            glow_circle(32, 32, 12)
            for k in range(8):
                a = k * math.pi / 4
                p.poly([(32 + math.cos(a) * 6, 32 + math.sin(a) * 6), (32 + math.cos(a + 0.45) * 16, 32 + math.sin(a + 0.45) * 16),
                        (32 + math.cos(a) * 25, 32 + math.sin(a) * 25), (32 + math.cos(a - 0.45) * 16, 32 + math.sin(a - 0.45) * 16)], c if k % 2 else (255, 200, 90), outline=(8, 6, 10), width=1.0)
            p.ellipse(32, 32, 7, 7, (255, 240, 180))
        elif glyph == "poison_spear":
            p.capsule((12, 54), (44, 20), 3.8, (200, 180, 130), outline=(8, 6, 10), outline_w=1.0)
            glow_circle(44, 20, 8)
            p.ellipse(44, 20, 8, 8, c, outline=(8, 6, 10), width=1.4)
            for k in range(3):
                p.ellipse(22 + k * 7, 46 - k * 8, 2.4, 2.4, cl)
        else:
            glow_circle(32, 32, 8)
            for k in range(8):
                a = k * math.pi / 4
                p.ellipse(32 + math.cos(a) * 16, 32 + math.sin(a) * 16, 5.5, 5.5, c + (170,), outline=(8, 6, 10), width=1.2)
                p.ellipse(32 + math.cos(a) * 16 - 1.5, 32 + math.sin(a) * 16 - 1.5, 2, 2, cl)
            p.ellipse(32, 32, 8, 8, (40, 70, 30), outline=c, width=1.8)
    elif glyph in ("portal", "teleport"):
        glow_circle(32, 32, 10)
        for k in range(3):
            p.ellipse(32, 32, 22 - k * 5, 22 - k * 5, None, outline=cl if k == 1 else c, width=2.6)
        p.ellipse(32, 32, 5, 5, (240, 240, 255))
        for k in range(10):
            a = k * 0.8
            p.ellipse(32 + math.cos(a) * 16, 32 + math.sin(a) * 16, 1.8, 1.8, cl)
    elif glyph in ("prayer", "salvation", "res_fire", "iron_maiden_done"):
        if glyph == "res_fire":
            for k in (-1, 0, 1):
                x = 32 + k * 9
                p.poly([(x - 6, 50), (x - 3, 30), (x + k * 2, 13 + abs(k) * 8), (x + 4, 30), (x + 7, 50)], c, outline=(8, 6, 10), width=1.2)
                p.poly([(x - 2.5, 48), (x, 28), (x + 2.5, 48)], (255, 220, 120))
            p.ellipse(32, 32, 24, 24, None, outline=cl, width=1.8)
        elif glyph == "salvation":
            glow_circle(32, 32, 10)
            p.ellipse(32, 32, 10, 10, c, outline=(8, 6, 10), width=1.8)
            for k in range(12):
                a = k * math.pi / 6
                p.line([(32 + math.cos(a) * 14, 32 + math.sin(a) * 14), (32 + math.cos(a) * 23, 32 + math.sin(a) * 23)], cl, 2.2)
        else:  # prayer
            p.ellipse(32, 32, 22, 22, c + (50,))
            p.line([(32, 50), (32, 14)], (250, 244, 220), 4.0)
            p.line([(22, 28), (42, 28)], (250, 244, 220), 4.0)
            for k in range(4):
                a = k * math.pi / 2 + 0.78
                p.line([(32 + math.cos(a) * 16, 32 + math.sin(a) * 16), (32 + math.cos(a) * 24, 32 + math.sin(a) * 24)], cl, 2.0)
    else:
        # warcries & misc
        if glyph in ("howl", "shout", "battle_cry", "battle_orders", "war_cry"):
            p.ellipse(24, 28, 10, 12, (210, 170, 130), outline=(8, 6, 10), width=1.8)
            p.ellipse(26, 26, 3, 4, (20, 14, 14))
            p.poly([(36, 34), (54, 44), (36, 44)], (200, 90, 80), outline=(8, 6, 10), width=1.2)
            for k in range(3):
                p.arc(26 + k * 5, 16 - k * 2, 58 + k * 5, 50 + k * 2, 290, 70, c, width=2.4)
            if glyph in ("battle_orders", "battle_cry"):
                p.line([(52, 10), (52, 26)], cl, 3.0); p.line([(46, 16), (58, 16)], cl, 2.4)
        elif glyph == "find_potion":
            p.ellipse(32, 38, 13, 13, (200, 210, 220, 120), outline=(8, 6, 10), width=1.8)
            p.ellipse(32, 42, 11, 9, c, outline=(8, 6, 10), width=1.2)
            p.ellipse(28, 32, 4, 2.4, cl)
            p.ellipse(32, 18, 5, 4, (150, 110, 70), outline=(8, 6, 10), width=1.2)
        elif glyph in ("stamina",):
            p.poly([(36, 8), (18, 34), (30, 34), (24, 56), (46, 26), (34, 26)], c, outline=(8, 6, 10), width=1.8)
            p.line([(34, 14), (27, 30)], cl, 1.6)
        else:
            p.ellipse(32, 32, 14, 14, c, outline=(8, 6, 10), width=1.8)
            p.ellipse(32, 32, 6, 6, cl)
    return

def build_skill_icon(sid, glyph, col):
    p = Pen(CELL, CELL, 0, 0, ss=2)
    # dark rounded backdrop
    p.rounded_bg = None
    p.poly([(6, 4), (58, 4), (60, 6), (60, 58), (58, 60), (6, 60), (4, 58), (4, 6)], (22, 20, 26), outline=(64, 56, 48), width=2.2)
    p.ellipse(32, 30, 28, 26, col + (36,))
    p.ellipse(32, 26, 18, 15, col + (30,))
    # inner frame line
    p.poly([(9, 7), (55, 7), (57, 9), (57, 55), (55, 57), (9, 57), (7, 55), (7, 9)], None, outline=(96, 82, 60), width=1.0)
    draw_glyph(p, glyph, col, shade(col, 1.5), shade(col, 0.6))
    img = p.finish()
    return img

def build_icons(manifest):
    items = build_item_icons()
    all_icons = {}
    for k, v in items.items():
        all_icons[k] = v
    for sid, (glyph, col) in SKILL_ICONS.items():
        all_icons["skill_" + sid] = build_skill_icon(sid, glyph, col)
    names = list(all_icons.keys())
    cols = 12
    rows = (len(names) + cols - 1) // cols
    atlas = Image.new("RGBA", (cols * CELL, rows * CELL), (0, 0, 0, 0))
    regions = {}
    for i, name in enumerate(names):
        x = (i % cols) * CELL; y = (i // cols) * CELL
        atlas.alpha_composite(all_icons[name], (x, y))
        regions[name] = [x, y]
    save_img(atlas, "icons.png")
    manifest["icons"] = regions
    manifest["icon_size"] = CELL
    save_manifest(manifest)
    print("icons", len(names), atlas.size)
    # preview
    prev = Image.new("RGBA", atlas.size, (30, 28, 34, 255))
    prev.alpha_composite(atlas)
    prev.save(os.path.join(ROOT, "shots", "preview_icons.png"))

if __name__ == "__main__":
    m = load_manifest()
    build_icons(m)
