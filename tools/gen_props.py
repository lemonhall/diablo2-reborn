"""Procedural props: trees, rocks, town & dungeon objects, portals, waypoints."""
import math, random
import numpy as np
from PIL import Image, ImageDraw
from art_common import *

R = random.Random(4242)

def mk(w, h, ss=2):
    return Pen(w, h, 0, 0, ss)

def finish_prop(pen, outline=(10, 8, 10, 255), grow=1):
    img = pen.finish()
    if outline is not None:
        img = outline_img(img, outline, grow, soft=False)
    return img

# ---------------------------------------------------------------------------
# foliage helpers
# ---------------------------------------------------------------------------
def foliage_blob(pen, cx, cy, rx, ry, rng, dark, base, light, n=16, outline=(12, 20, 10)):
    # dark under-layer
    pen.ellipse(cx, cy, rx, ry, dark, outline=outline, width=1.0)
    for _ in range(n):
        a = rng.uniform(0, math.tau); d = rng.uniform(0, 0.82)
        px = cx + math.cos(a) * rx * d; py = cy + math.sin(a) * ry * d
        r = rng.uniform(0.20, 0.36) * min(rx, ry) * 1.9
        pen.ellipse(px, py, r, r * 0.75, base if rng.random() < 0.7 else dark)
    # lit top-left
    for _ in range(n // 2):
        a = rng.uniform(math.pi, math.pi * 1.62); d = rng.uniform(0.25, 0.85)
        px = cx + math.cos(a) * rx * d; py = cy + math.sin(a) * ry * d
        r = rng.uniform(0.14, 0.26) * min(rx, ry) * 1.9
        pen.ellipse(px, py, r, r * 0.65, light)
    # leaf speckle
    for _ in range(n * 2):
        a = rng.uniform(0, math.tau); d = rng.uniform(0.1, 0.95)
        px = cx + math.cos(a) * rx * d; py = cy + math.sin(a) * ry * d
        pen.ellipse(px, py, 1.0, 0.8, light if rng.random() < 0.55 else dark)

def tree_oak(w=168, h=210, seed=1, pal=0):
    rng = random.Random(seed)
    p = mk(w, h)
    bx, by = w / 2, h - 4
    pals = [((38, 30, 20), (74, 56, 36), (110, 86, 54)), ((42, 30, 22), (86, 60, 38), (132, 96, 58))]
    trunk, trunk_hi, trunk_hi2 = pals[pal % len(pals)]
    # roots
    p.poly([(bx - 16, by - 6), (bx - 26, by), (bx - 4, by - 8)], trunk, outline=(12, 9, 8), width=2)
    p.poly([(bx + 14, by - 8), (bx + 28, by), (bx + 6, by - 12)], trunk, outline=(12, 9, 8), width=2)
    # trunk
    p.poly([(bx - 10, by), (bx - 7, by - 70), (bx + 8, by - 72), (bx + 12, by)], trunk, outline=(12, 9, 8), width=2)
    p.line([(bx - 4, by - 8), (bx - 3, by - 60)], trunk_hi, 3)
    p.line([(bx + 3, by - 10), (bx + 4, by - 56)], trunk_hi2, 1.5)
    # branches
    p.capsule(bx - 4, by - 62, bx - 34, by - 92, 8, trunk, outline=(12, 9, 8), outline_w=1.5)
    p.capsule(bx + 4, by - 64, bx + 34, by - 96, 8, trunk, outline=(12, 9, 8), outline_w=1.5)
    p.capsule(bx, by - 70, bx + 4, by - 108, 9, trunk, outline=(12, 9, 8), outline_w=1.5)
    # canopy
    greens = [((22, 38, 20), (44, 70, 30), (84, 108, 50)),
              ((26, 34, 20), (56, 62, 32), (104, 100, 52)),
              ((20, 40, 28), (38, 76, 46), (76, 116, 66)),
              ((30, 30, 24), (66, 56, 34), (118, 94, 52))][pal % 4]
    # shadowed back blobs
    for (dx, dy, rx, ry) in [(-30, -108, 42, 34), (32, -112, 42, 36), (0, -132, 46, 38), (-6, -92, 52, 30), (10, -150, 34, 28)]:
        foliage_blob(p, bx + dx + rng.uniform(-4, 4), by + dy + rng.uniform(-4, 4), rx, ry, rng, *greens, n=10)
    # overlapping top highlights
    for _ in range(26):
        a = rng.uniform(math.pi, math.tau); d = rng.uniform(0.1, 0.8)
        px = bx + math.cos(a) * 56 * d; py = by - 122 + math.sin(a) * 48 * d
        r = rng.uniform(2.2, 5.0)
        p.ellipse(px, py, r, r * 0.8, shade(greens[2], 1.18) if rng.random() < 0.6 else greens[1])
    return finish_prop(p)

def tree_dead(w=150, h=190, seed=2, snow=False, pal=0):
    rng = random.Random(seed)
    p = mk(w, h)
    bx, by = w / 2, h - 4
    bark = (62, 52, 46) if not snow else (74, 66, 60)
    bark_hi = (110, 96, 84) if not snow else (150, 140, 132)
    out = (14, 10, 10)
    def branch(x, y, ang, ln, wd, depth):
        x2 = x + math.cos(ang) * ln; y2 = y - math.sin(ang) * ln
        p.capsule(x, y, x2, y2, wd, bark, outline=out, outline_w=1.2)
        p.line([(x - wd * 0.15, y), (x2 - wd * 0.15, y2)], bark_hi, max(0.8, wd * 0.16))
        if depth > 0:
            for k in range(2 if depth > 1 else rng.randint(2, 3)):
                a2 = ang + rng.uniform(-0.75, 0.75) + (0.15 if k % 2 else -0.15)
                branch(x2, y2, max(0.15, min(math.pi - 0.15, a2)), ln * rng.uniform(0.62, 0.8), max(2.0, wd * 0.62), depth - 1)
    p.poly([(bx - 13, by), (bx - 7, by - 52), (bx + 7, by - 54), (bx + 14, by)], bark, outline=out, width=2)
    p.line([(bx - 4, by - 6), (bx - 3, by - 46)], bark_hi, 2.5)
    branch(bx, by - 50, math.pi / 2 + 0.12, 42, 12, 3)
    branch(bx - 2, by - 56, math.pi / 2 + 0.75, 34, 8, 3)
    branch(bx + 2, by - 52, math.pi / 2 - 0.6, 34, 8, 2)
    if snow:
        for _ in range(16):
            x = bx + rng.uniform(-45, 45); y = by - 40 - rng.uniform(0, 90)
            p.ellipse(x, y, rng.uniform(2, 5), rng.uniform(1, 2.2), (226, 234, 244))
    return finish_prop(p)

def tree_pine(w=150, h=220, seed=3, snow=False, pal=0):
    rng = random.Random(seed)
    p = mk(w, h)
    bx, by = w / 2, h - 4
    trunk = (44, 32, 24); trunk_hi = (86, 64, 44)
    p.poly([(bx - 8, by), (bx - 5, by - 44), (bx + 5, by - 44), (bx + 8, by)], trunk, outline=(12, 9, 8), width=2)
    p.line([(bx - 1, by - 4), (bx - 1, by - 38)], trunk_hi, 2)
    g = [((14, 30, 26), (28, 56, 44), (58, 92, 66)), ((16, 34, 22), (32, 62, 36), (66, 100, 52)),
         ((18, 26, 34), (34, 52, 66), (70, 92, 108))][pal % 3]
    if snow:
        g = ((40, 58, 74), (70, 96, 118), (150, 178, 202))
    out = (10, 16, 14)
    layers = 6
    for i in range(layers):
        t = i / (layers - 1)
        cy = by - 44 - t * 150
        half = (1 - t) * 58 + 12
        top = cy - 30
        p.poly([(bx, top), (bx + half, cy + 12), (bx + half * 0.35, cy + 6), (bx + half * 0.5, cy + 16),
                (bx, cy + 10), (bx - half * 0.5, cy + 16), (bx - half * 0.35, cy + 6), (bx - half, cy + 12)],
               g[1], outline=out, width=1.5)
        # shaded right side
        p.poly([(bx, top), (bx + half, cy + 12), (bx + half * 0.35, cy + 6), (bx + half * 0.5, cy + 16), (bx, cy + 10)], g[0])
        # lit left strokes
        for k in range(6):
            sx = bx - half * rng.uniform(0.1, 0.85); sy = cy + rng.uniform(-18, 4)
            p.line([(sx, sy + 8), (sx + half * 0.15, sy)], g[2] if not snow else (238, 244, 250), 2.2)
        if snow:
            p.poly([(bx, top), (bx + half * 0.6, cy - 2), (bx + half * 0.2, cy + 2), (bx, cy - 4),
                    (bx - half * 0.4, cy - 2), (bx - half * 0.6, cy - 2)], (232, 240, 250))
    return finish_prop(p)

def tree_palm(w=150, h=190, seed=4):
    rng = random.Random(seed)
    p = mk(w, h)
    bx, by = w / 2, h - 4
    # curved trunk
    for i in range(14):
        t = i / 13
        x = bx + 18 * t * t; y = by - 110 * t
        p.circle if False else p.ellipse(x, y, 7 - 3.2 * t, 6.5 - 3 * t, (64, 48, 30) if i % 2 else (82, 62, 40), outline=(16, 10, 8), width=1.2)
    px, py = bx + 18, by - 110
    for k in range(8):
        a = -math.pi * 0.5 + (k - 3.5) * 0.42 + rng.uniform(-0.1, 0.1)
        ln = rng.uniform(46, 62)
        ex = px + math.cos(a) * ln; ey = py + math.sin(a) * ln * 0.75 + 26
        mx = px + math.cos(a) * ln * 0.6; my = py + math.sin(a) * ln * 0.3 - 10
        pts = [(px, py), (mx, my - 5), (ex, ey), (mx, my + 5)]
        p.poly(pts, (40, 74, 36) if k % 2 else (56, 92, 42), outline=(12, 24, 12), width=1.2)
        p.line([(px, py), (mx, my), (ex, ey)], (96, 130, 62), 1.6)
    return finish_prop(p)

def tree_swamp(w=165, h=205, seed=5):
    rng = random.Random(seed)
    p = mk(w, h)
    bx, by = w / 2, h - 4
    trunk = (40, 40, 30); hi = (78, 76, 54)
    out = (10, 12, 10)
    p.poly([(bx - 20, by), (bx - 9, by - 40), (bx - 6, by - 82), (bx + 10, by - 84), (bx + 16, by - 44), (bx + 26, by)], trunk, outline=out, width=2)
    p.line([(bx - 4, by - 6), (bx - 2, by - 70)], hi, 3)
    p.capsule(bx - 2, by - 76, bx - 42, by - 104, 9, trunk, outline=out, outline_w=1.5)
    p.capsule(bx + 4, by - 80, bx + 42, by - 112, 9, trunk, outline=out, outline_w=1.5)
    greens = ((20, 38, 24), (42, 68, 40), (76, 104, 60))
    for (dx, dy, rx, ry) in [(-36, -112, 36, 26), (38, -118, 36, 26), (0, -140, 42, 30), (0, -104, 46, 22)]:
        foliage_blob(p, bx + dx, by + dy, rx, ry, rng, *greens, n=8)
    # drooping moss
    for _ in range(16):
        x = bx + rng.uniform(-60, 60); y = by - 108 + rng.uniform(-12, 20)
        ln = rng.uniform(14, 44)
        p.line([(x, y), (x + rng.uniform(-4, 4), y + ln)], (70, 92, 52) if rng.random() < 0.5 else (44, 66, 40), 1.6)
    return finish_prop(p)

def rock(w=80, h=64, seed=6, pal=0):
    rng = random.Random(seed)
    p = mk(w, h)
    pals = [((44, 42, 40), (92, 88, 80), (146, 140, 128)), ((52, 44, 34), (104, 90, 70), (160, 142, 110)),
            ((40, 48, 56), (86, 98, 110), (142, 158, 172)), ((58, 58, 60), (120, 118, 116), (182, 178, 170))]
    dark, mid, light = pals[pal % 4]
    out = (12, 10, 10)
    cx, by = w / 2, h - 3
    pts = [(cx - 0.42 * w, by), (cx - 0.34 * w, by - 0.34 * h), (cx - 0.12 * w, by - 0.62 * h),
           (cx + 0.14 * w, by - 0.56 * h), (cx + 0.36 * w, by - 0.24 * h), (cx + 0.44 * w, by)]
    p.poly(pts, mid, outline=out, width=2)
    # facets
    p.poly([(cx - 0.34 * w, by - 0.34 * h), (cx - 0.12 * w, by - 0.62 * h), (cx + 0.02 * w, by - 0.3 * h), (cx - 0.2 * w, by - 0.06 * h)], light)
    p.poly([(cx + 0.02 * w, by - 0.3 * h), (cx + 0.36 * w, by - 0.24 * h), (cx + 0.44 * w, by), (cx + 0.1 * w, by)], dark)
    p.poly([(cx + 0.02 * w, by - 0.3 * h), (cx + 0.14 * w, by - 0.56 * h), (cx + 0.36 * w, by - 0.24 * h)], mid)
    for _ in range(3):
        x = cx + rng.uniform(-0.3, 0.3) * w; y = by - rng.uniform(0.1, 0.5) * h
        p.line([(x, y), (x + rng.uniform(-6, 6), y + rng.uniform(-6, 6))], dark, 1.2)
    return finish_prop(p)

def stalagmite(w=56, h=90, seed=8, pal=0):
    rng = random.Random(seed)
    p = mk(w, h)
    pals = [((40, 34, 28), (86, 72, 56), (136, 118, 92)), ((44, 50, 60), (90, 100, 114), (150, 164, 180)),
            ((40, 48, 44), (76, 92, 82), (128, 148, 132))]
    dark, mid, light = pals[pal % 3]
    out = (10, 10, 10)
    cx, by = w / 2, h - 3
    pts = [(cx - 0.36 * w, by), (cx - 0.14 * w, by - 0.45 * h), (cx - 0.04 * w, by - 0.92 * h), (cx + 0.10 * w, by - 0.56 * h), (cx + 0.38 * w, by)]
    p.poly(pts, mid, outline=out, width=2)
    p.poly([(cx - 0.36 * w, by), (cx - 0.14 * w, by - 0.45 * h), (cx - 0.04 * w, by - 0.92 * h), (cx - 0.02 * w, by - 0.2 * h)], light)
    p.poly([(cx + 0.0 * w, by - 0.5 * h), (cx + 0.38 * w, by), (cx + 0.06 * w, by)], dark)
    return finish_prop(p)

def bush(w=70, h=56, seed=11, pal=0, flowers=False):
    rng = random.Random(seed)
    p = mk(w, h)
    sets = [((18, 34, 18), (40, 66, 30), (82, 106, 48)), ((22, 36, 22), (46, 74, 40), (92, 118, 60)),
            ((28, 28, 20), (60, 54, 32), (110, 92, 52)), ((36, 46, 50), (78, 96, 100), (140, 160, 160))]
    dark, mid, light = sets[pal % 4]
    for (dx, dy, rx, ry) in [(-0.16 * w, -0.32 * h, 0.34 * w, 0.32 * h), (0.16 * w, -0.34 * h, 0.34 * w, 0.32 * h), (0, -0.5 * h, 0.36 * w, 0.34 * h)]:
        foliage_blob(p, w / 2 + dx, h - 4 + dy, rx, ry, rng, dark, mid, light, n=7)
    if flowers:
        for _ in range(7):
            x = w / 2 + rng.uniform(-0.28, 0.28) * w; y = h * rng.uniform(0.3, 0.8)
            p.ellipse(x, y, 1.8, 1.8, rng.choice([(226, 210, 140), (206, 120, 130), (170, 176, 226), (236, 230, 210)]))
    return finish_prop(p)

def tuft(w=28, h=24, seed=13, pal=0):
    rng = random.Random(seed)
    p = mk(w, h, ss=2)
    cols = [(66, 86, 40), (86, 104, 52), (48, 64, 32)] if pal == 0 else [(120, 122, 90), (150, 148, 110), (90, 92, 66)]
    for i in range(9):
        x = w / 2 + rng.uniform(-w * 0.3, w * 0.3)
        p.line([(x, h - 3), (x + rng.uniform(-5, 5), h - rng.uniform(8, h - 3))], rng.choice(cols), 1.6)
    return finish_prop(p)

def mushrooms(w=40, h=36, seed=14, pal=0):
    rng = random.Random(seed)
    p = mk(w, h)
    for _ in range(rng.randint(3, 5)):
        x = w / 2 + rng.uniform(-12, 12); y = h - 4
        s = rng.uniform(0.6, 1.0)
        p.poly([(x - 2 * s, y), (x - 1.2 * s, y - 10 * s), (x + 1.2 * s, y - 10 * s), (x + 2 * s, y)], (196, 184, 150), outline=(30, 24, 18), width=1)
        cap = (150, 30, 26) if pal == 0 else (86, 62, 110) if pal == 1 else (150, 120, 70)
        p.ellipse(x, y - 11 * s, 6.5 * s, 4.2 * s, cap, outline=(30, 18, 14), width=1)
        p.ellipse(x - 2 * s, y - 12.5 * s, 1.3 * s, 1 * s, (236, 220, 200))
    return finish_prop(p)

def bones(w=52, h=36, seed=15, kind="pile"):
    rng = random.Random(seed)
    p = mk(w, h)
    bone = (206, 198, 178); bone_s = (130, 122, 106); out = (26, 20, 16)
    if kind == "skull":
        cx, cy = w / 2, h - 16
        p.ellipse(cx, cy, 12, 10.5, bone, outline=out, width=1.6)
        p.poly([(cx - 7, cy + 6), (cx + 7, cy + 6), (cx + 6, cy + 14), (cx - 6, cy + 14)], bone, outline=out, width=1.4)
        p.ellipse(cx - 4.5, cy - 1, 3.2, 3.6, (18, 14, 12)); p.ellipse(cx + 4.5, cy - 1, 3.2, 3.6, (18, 14, 12))
        p.poly([(cx, cy + 2), (cx - 1.5, cy + 5), (cx + 1.5, cy + 5)], (18, 14, 12))
        for k in range(4):
            p.line([(cx - 4 + k * 2.6, cy + 10), (cx - 4 + k * 2.6, cy + 14)], bone_s, 1)
    elif kind == "ribcage":
        cx, by = w / 2, h - 4
        p.line([(cx, by), (cx + 2, by - 22)], bone, 3)
        for k in range(4):
            y = by - 6 - k * 4.5; rr = 11 - k * 1.6
            p.d.arc([(cx - rr) * p.ss, (y - rr * 0.6) * p.ss, (cx + rr) * p.ss, (y + rr * 0.6) * p.ss], 190, 350, fill=c255(bone), width=p.ss * 2)
    else:
        for _ in range(6):
            x = rng.uniform(w * 0.2, w * 0.8); y = rng.uniform(h * 0.5, h - 4)
            ang = rng.uniform(-0.5, 0.5); ln = rng.uniform(8, 15)
            x2 = x + math.cos(ang) * ln; y2 = y + math.sin(ang) * ln * 0.5
            p.capsule(x, y, x2, y2, 3.4, bone, outline=out, outline_w=0.8)
            p.ellipse(x, y, 2.8, 2.4, bone); p.ellipse(x2, y2, 2.8, 2.4, bone)
    return finish_prop(p)

# ---------------------------------------------------------------------------
# town props
# ---------------------------------------------------------------------------
def crate(w=48, h=48, seed=20):
    rng = random.Random(seed)
    p = mk(w, h)
    wood = (92, 64, 36); hi = (132, 96, 54); dark = (52, 34, 18); out = (16, 10, 8)
    p.poly([(6, 14), (34, 6), (42, 12), (14, 20)], hi, outline=out, width=1.5)  # top
    p.poly([(6, 14), (14, 20), (14, h - 4), (6, h - 12)], wood, outline=out, width=1.5)  # left
    p.poly([(14, 20), (42, 12), (42, h - 10), (14, h - 4)], (74, 50, 28), outline=out, width=1.5)  # right/front
    for k in range(3):
        y = 24 + k * 8
        p.line([(15, y), (41, y - 5)], dark, 1.4)
        p.line([(7, 18 + k * 8), (13, 22 + k * 8)], dark, 1.2)
    p.line([(14, 20), (42, 12)], hi, 2)
    p.line([(18, 22), (18, h - 6)], (54, 36, 20), 1.2)
    return finish_prop(p)

def barrel(w=36, h=54, seed=21):
    p = mk(w, h)
    wood = (84, 58, 34); hi = (126, 90, 52); dark = (46, 30, 16); out = (14, 10, 8)
    p.ellipse(w / 2, 10, 13, 5, hi, outline=out, width=1.5)
    p.ellipse(w / 2, 10, 9, 3.2, dark)
    p.poly([(5, 10), (4, 22), (5, 40), (10, h - 4), (26, h - 4), (31, 40), (32, 22), (31, 10), (18, 14)], wood, outline=out, width=1.6)
    p.poly([(5, 10), (4, 22), (5, 40), (10, h - 4), (14, h - 4), (12, 36), (11, 18), (12, 12)], hi)
    for y in (16, 28, 40):
        p.line([(5, y), (31, y)], (104, 96, 86), 2.2)
        p.line([(5, y + 2), (31, y + 2)], dark, 1)
    return finish_prop(p)

def chest(w=64, h=56, seed=22, gold=False, open_=False):
    p = mk(w, h)
    wood = (96, 62, 30) if not gold else (78, 54, 24); hi = (140, 98, 48); dark = (48, 30, 14); out = (14, 9, 6)
    metal = (150, 132, 84) if not gold else (238, 196, 86); metal_hi = (232, 214, 150) if not gold else (255, 236, 160)
    # bottom box
    p.poly([(6, 26), (58, 26), (58, h - 5), (6, h - 5)], (72, 46, 22), outline=out, width=1.8)
    p.poly([(6, 26), (14, 20), (58, 20), (58, 26)], hi if not open_ else dark, outline=out, width=1.2)
    for x in (14, 36, 52):
        p.line([(x, 26), (x, h - 5)], dark, 1.6)
    # lid arc
    if not open_:
        p.ellipse(32, 21, 27, 14, wood, outline=out, width=1.8)
        p.rectangle if False else None
        p.d.rectangle([(6 * p.ss, 21 * p.ss), (58 * p.ss, (27) * p.ss)], fill=c255(wood))
        p.line([(6, 22), (58, 22)], dark, 1.4)
    else:
        p.poly([(6, 20), (58, 20), (58, 26), (6, 26)], dark, outline=out, width=1.5)
        p.ellipse(32, 20, 25, 10, (20, 14, 8))
    # bands
    for x in (12, 32, 52):
        p.line([(x, 9 if not open_ else 20), (x, h - 5)], metal, 2.6)
        p.line([(x, 10 if not open_ else 21), (x, 24)], metal_hi, 1)
    p.ellipse(32, 30, 4.2, 5, metal_hi, outline=(30, 20, 8), width=1.2)
    p.ellipse(32, 30, 1.6, 2.2, (30, 22, 10))
    return finish_prop(p)

def stash_chest(w=120, h=96):
    p = mk(w, h)
    wooden = chest(96, 80, 23, gold=True)
    # draw big ornate chest manually
    out = (12, 8, 6)
    wood = (64, 40, 22); hi = (108, 72, 36); metal = (214, 170, 74); mhi = (255, 228, 140)
    p.poly([(8, 40), (112, 40), (112, h - 6), (8, h - 6)], wood, outline=out, width=2.2)
    p.ellipse(60, 38, 52, 28, (80, 52, 28), outline=out, width=2.2)
    p.d.rectangle([(8 * p.ss, 38 * p.ss), (112 * p.ss, 44 * p.ss)], fill=c255((80, 52, 28)))
    for x in (16, 36, 60, 84, 104):
        p.line([(x, 12 + (0 if x == 60 else 4)), (x, h - 6)], metal, 3.4)
        p.line([(x - 0.8, 14), (x - 0.8, h - 8)], mhi, 1.1)
    p.line([(8, 44), (112, 44)], metal, 4); p.line([(8, 42), (112, 42)], mhi, 1.2)
    p.ellipse(60, 50, 9, 11, metal, outline=(24, 16, 8), width=1.6)
    p.ellipse(60, 50, 4, 6, (40, 28, 12))
    for x in (36, 84):
        p.ellipse(x, 30, 5, 5, metal, outline=(24, 16, 8), width=1.2)
    return finish_prop(p)

def tent(w=220, h=160, seed=30, color=(150, 136, 108), trim=(112, 40, 32), runes=False):
    rng = random.Random(seed)
    p = mk(w, h)
    out = (16, 10, 8)
    c_hi = shade(color, 1.18); c_dark = shade(color, 0.62)
    # main tent body: peaked
    apex = (w / 2, 18)
    p.poly([(apex[0], apex[1]), (w - 14, h - 22), (w - 40, h - 4), (40, h - 4), (14, h - 22)], color, outline=out, width=2.4)
    # left lit side
    p.poly([(apex[0], apex[1]), (14, h - 22), (40, h - 4), (w / 2, h - 28)], c_hi)
    # right shaded side
    p.poly([(apex[0], apex[1]), (w - 14, h - 22), (w - 40, h - 4), (w / 2, h - 28)], c_dark)
    # seams
    for k in range(1, 5):
        t = k / 5
        p.line([(apex[0], apex[1] + 8), (apex[0] + (w * 0.5 - 16) * t, h - 24 - (h - 50) * 0.3 * (1 - t))], c_dark, 1.6)
    # entrance
    p.poly([(w / 2 - 28, h - 6), (w / 2 - 12, h - 82), (w / 2, h - 62), (w / 2 + 12, h - 82), (w / 2 + 28, h - 6)], (20, 14, 12), outline=out, width=2)
    p.poly([(w / 2 - 26, h - 8), (w / 2 - 16, h - 50), (w / 2 - 4, h - 30), (w / 2 - 10, h - 8)], trim, outline=out, width=1.4)
    p.poly([(w / 2 + 26, h - 8), (w / 2 + 16, h - 50), (w / 2 + 4, h - 30), (w / 2 + 10, h - 8)], shade(trim, 0.7), outline=out, width=1.4)
    # poles
    p.line([(apex[0], apex[1] + 6), (apex[0], 2)], (88, 66, 44), 4)
    p.line([(apex[0] - 1, 4), (apex[0] - 1, apex[1])], (140, 108, 70), 1.3)
    p.ellipse(apex[0], 4, 4, 3, (184, 158, 90), outline=out, width=1.2)
    # trim band along bottom
    p.line([(24, h - 20), (w - 24, h - 20)], trim, 4)
    if runes:
        for _ in range(10):
            x = rng.uniform(40, w - 44); y = rng.uniform(50, h - 34)
            p.ellipse(x, y, 3.0, 3.0, (110, 170, 220))
            p.ellipse(x, y, 1.4, 1.4, (210, 240, 255))
    return finish_prop(p)

def wagon(w=190, h=130, seed=31):
    rng = random.Random(seed)
    p = mk(w, h)
    out = (14, 10, 8)
    wood = (92, 62, 34); hi = (138, 98, 54); dark = (46, 30, 16); cloth = (156, 140, 108)
    # canopy
    p.ellipse(96, 50, 70, 38, cloth, outline=out, width=2)
    p.d.rectangle([(26 * p.ss, 50 * p.ss), (166 * p.ss, 76 * p.ss)], fill=c255(cloth))
    p.line([(30, 50), (166, 50)], (100, 86, 62), 2)
    for x in (56, 96, 136):
        p.arc = None
        p.d.arc([(x - 30) * p.ss, 18 * p.ss, (x + 30) * p.ss, 96 * p.ss], 200, 340, fill=c255((100, 86, 62)), width=p.ss * 2)
    # bed
    p.poly([(22, 72), (170, 68), (176, 94), (26, 100)], wood, outline=out, width=2)
    p.poly([(22, 72), (170, 68), (168, 76), (24, 80)], hi)
    for k in range(4):
        p.line([(44 + k * 34, 74), (48 + k * 34, 98)], dark, 1.6)
    # wheel
    for wx, wy in ((56, 108), (146, 102)):
        p.ellipse(wx, wy, 22, 22, wood, outline=out, width=2.4)
        p.ellipse(wx, wy, 15, 15, (26, 20, 14))
        p.ellipse(wx, wy, 5, 5, hi, outline=out, width=1.2)
        for k in range(6):
            a = k * math.pi / 3
            p.line([(wx, wy), (wx + math.cos(a) * 20, wy + math.sin(a) * 20)], wood, 3)
        p.ellipse(wx, wy, 22, 22, (0, 0, 0, 0), outline=out, width=2.4)
    # shaft
    p.line([(168, 80), (w - 6, 96)], (74, 52, 32), 4)
    return finish_prop(p)

def campfire_frames(w=64, h=64, n=4):
    frames = []
    for f in range(n):
        rng = random.Random(100 + f)
        p = mk(w, h)
        # logs
        p.capsule(14, 54, 48, 44, 8, (58, 38, 22), outline=(12, 8, 6), outline_w=1.2)
        p.capsule(18, 44, 50, 55, 8, (76, 50, 28), outline=(12, 8, 6), outline_w=1.2)
        p.ellipse(32, 54, 24, 6, (26, 20, 16, 200))
        # flames (animated shapes)
        for k in range(7):
            bx = 32 + rng.uniform(-12, 12); bh = rng.uniform(18, 40) * (1.15 if k in (1, 2, 3) else 0.85)
            bw = rng.uniform(5, 9)
            sway = math.sin(f * 1.6 + k) * 4
            pts = [(bx - bw, 50), (bx - bw * 0.4 + sway, 50 - bh * 0.55), (bx + sway, 50 - bh), (bx + bw * 0.5 + sway, 50 - bh * 0.4), (bx + bw, 50)]
            p.poly(pts, (232, 96, 24))
            p.poly([(bx - bw * 0.55, 50), (bx + sway * 0.6, 50 - bh * 0.78), (bx + bw * 0.55, 50)], (255, 178, 48))
            p.poly([(bx - bw * 0.3, 50), (bx + sway * 0.3, 50 - bh * 0.5), (bx + bw * 0.3, 50)], (255, 236, 150))
        frames.append(finish_prop(p, outline=None))
    strip = Image.new("RGBA", (w * n, h), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        strip.alpha_composite(im, (i * w, 0))
    return strip

def torch_frames(w=32, h=92, n=4, standing=True):
    frames = []
    for f in range(n):
        rng = random.Random(200 + f)
        p = mk(w, h)
        out = (12, 8, 6)
        if standing:
            p.poly([(11, h - 4), (14, 30), (18, 30), (21, h - 4)], (62, 44, 28), outline=out, width=1.6)
            p.line([(15, 34), (14, h - 8)], (108, 82, 50), 2)
            p.poly([(9, 34), (16, 22), (23, 34), (16, 40)], (44, 34, 26), outline=out, width=1.4)
        else:
            p.poly([(10, h - 6), (14, 20), (18, 20), (22, h - 6)], (52, 38, 26), outline=out, width=1.4)
        for k in range(4):
            bx = 16 + rng.uniform(-4, 4); bh = rng.uniform(16, 30)
            sway = math.sin(f * 1.8 + k * 1.3) * 3
            bw = rng.uniform(3.5, 6)
            pts = [(bx - bw, 20), (bx - bw * 0.3 + sway, 20 - bh * 0.6), (bx + sway, 20 - bh), (bx + bw * 0.4 + sway, 20 - bh * 0.4), (bx + bw, 20)]
            p.poly(pts, (236, 104, 30))
            p.poly([(bx - bw * 0.5, 20), (bx + sway * 0.5, 20 - bh * 0.8), (bx + bw * 0.5, 20)], (255, 186, 56))
            p.poly([(bx - bw * 0.25, 20), (bx, 20 - bh * 0.5), (bx + bw * 0.25, 20)], (255, 238, 160))
        frames.append(finish_prop(p, outline=None))
    strip = Image.new("RGBA", (w * n, h), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        strip.alpha_composite(im, (i * w, 0))
    return strip

def waypoint_frames(w=168, h=110, n=6):
    frames = []
    for f in range(n):
        p = mk(w, h)
        # iso stone pad
        out = (12, 10, 10)
        p.poly([(84, 8), (160, 54), (84, 98), (8, 54)], (74, 72, 70), outline=out, width=2.4)
        p.poly([(84, 16), (146, 54), (84, 88), (22, 54)], (52, 52, 56), outline=(26, 24, 26), width=2)
        p.poly([(84, 22), (134, 53), (84, 82), (34, 53)], (38, 42, 50), outline=(86, 96, 122), width=1.6)
        # runes in circle (drawn as iso ellipse)
        glow = (70 + 50 * math.sin(f / n * math.tau), 150 + 60 * math.sin(f / n * math.tau + 1), 255)
        cx, cy = 84, 53
        p.d.ellipse([(cx - 34) * p.ss, (cy - 18) * p.ss, (cx + 34) * p.ss, (cy + 18) * p.ss], outline=c255(glow), width=p.ss * 3)
        p.d.ellipse([(cx - 22) * p.ss, (cy - 11) * p.ss, (cx + 22) * p.ss, (cy + 11) * p.ss], outline=c255(shade(glow, 0.7)), width=p.ss * 2)
        rng = random.Random(300)
        for k in range(8):
            a = k / 8 * math.tau + f * 0.12
            x = cx + math.cos(a) * 27; y = cy + math.sin(a) * 14
            p.line([(x - 3, y + 3), (x, y - 4), (x + 3, y + 2)], glow, 2)
        # center sigil
        p.poly([(cx, cy - 12), (cx + 9, cy), (cx, cy + 12), (cx - 9, cy)], None, outline=c255(glow), width=1.6)
        p.line([(cx - 10, cy), (cx + 10, cy)], glow, 1.5)
        frames.append(finish_prop(p, outline=None))
    strip = Image.new("RGBA", (w * n, h), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        strip.alpha_composite(im, (i * w, 0))
    return strip

def portal_frames(w=104, h=150, n=6, colors=((60, 120, 240), (160, 210, 255)), stone=True, arch="town"):
    frames = []
    for f in range(n):
        rng = random.Random(400 + f)
        p = mk(w, h)
        cx = w / 2; cy = h / 2 + 6
        c1, c2 = colors
        # outer glow
        for k in range(5):
            r = 46 - k * 7
            col = mix(c1, (6, 10, 26), 0.35 + k * 0.12)
            p.ellipse(cx, cy, r * 0.72, r * 0.92, col + (110 + k * 20,))
        # swirl
        for k in range(26):
            a = k * 0.9 + f * 0.55
            t = k / 26
            rx = 28 * (1 - t * 0.85) + rng.uniform(-2, 2)
            ry = 40 * (1 - t * 0.85) + rng.uniform(-2, 2)
            x = cx + math.cos(a) * rx * 0.72; y = cy + math.sin(a) * ry
            p.ellipse(x, y, 2.6 + (1 - t) * 4, 2.6 + (1 - t) * 4, mix(c2, c1, t), )
        p.ellipse(cx, cy, 7, 11, (235, 244, 255))
        if stone:
            # arch stones
            out = (12, 10, 10)
            for k in range(9):
                a = math.pi + k * math.pi / 8
                x = cx + math.cos(a) * 38; y = cy + math.sin(a) * 62
                p.ellipse(x, y, 9, 7, (88, 86, 92), outline=out, width=1.6)
            for sx in (cx - 38, cx + 38):
                p.ellipse(sx, cy + 42, 10, 20, (74, 72, 78), outline=out, width=1.6)
        frames.append(finish_prop(p, outline=None))
    strip = Image.new("RGBA", (w * n, h), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        strip.alpha_composite(im, (i * w, 0))
    return strip

def shrine_frames(w=80, h=110, n=6, colors=(120, 180, 255)):
    frames = []
    for f in range(n):
        p = mk(w, h)
        out = (12, 10, 10)
        p.poly([(18, h - 4), (26, 70), (54, 70), (62, h - 4)], (74, 72, 78), outline=out, width=2)
        p.poly([(26, 70), (32, 56), (48, 56), (54, 70)], (94, 92, 100), outline=out, width=1.6)
        p.poly([(16, 62), (40, 48), (64, 62), (40, 74)], (110, 106, 112), outline=out, width=2)
        pulse = 0.7 + 0.3 * math.sin(f / n * math.tau)
        c = tuple(int(min(255, q * pulse + 40 * pulse)) for q in colors)
        p.ellipse(40, 42, 14 * pulse + 6, 14 * pulse + 6, c + (110,))
        p.ellipse(40, 42, 8, 9, c, outline=(20, 26, 40), width=1.5)
        p.ellipse(37, 39, 3, 3, (240, 248, 255))
        # carved symbols
        for k in range(3):
            p.line([(32 + k * 8, 78), (32 + k * 8, 92)], (40, 40, 46), 1.8)
        frames.append(finish_prop(p, outline=None))
    strip = Image.new("RGBA", (w * n, h), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        strip.alpha_composite(im, (i * w, 0))
    return strip

def cave_entrance(w=190, h=150):
    p = mk(w, h)
    out = (10, 8, 8)
    # rocky mound
    pts = [(8, h - 4), (20, 90), (48, 44), (86, 20), (126, 30), (160, 66), (182, h - 4)]
    p.poly(pts, (58, 52, 44), outline=out, width=2.4)
    p.poly([(20, 90), (48, 44), (86, 20), (96, 60), (70, 100), (30, h - 6)], (88, 78, 64))
    p.poly([(126, 30), (160, 66), (182, h - 4), (120, h - 4), (130, 70)], (40, 36, 32))
    for _ in range(10):
        x = R.uniform(40, 150); y = R.uniform(40, h - 40)
        p.line([(x, y), (x + R.uniform(-14, 14), y + R.uniform(-8, 8))], (30, 26, 22), 1.6)
    # dark opening (arch)
    p.poly([(62, h - 4), (66, 84), (82, 56), (104, 54), (122, 74), (128, h - 4)], (8, 7, 8), outline=(30, 24, 20), width=2)
    p.poly([(74, h - 4), (78, 92), (96, 74), (112, 90), (116, h - 4)], (22, 18, 20))
    # drip glow
    p.line([(82, 114), (110, 114)], (100, 40, 30), 2)
    return finish_prop(p)

def stairs_down(w=140, h=100, up=False):
    p = mk(w, h)
    out = (10, 8, 8)
    # iso hole with steps
    p.poly([(70, 6), (134, 46), (70, 88), (6, 46)], (64, 62, 70), outline=out, width=2.4)
    p.poly([(70, 16), (120, 46), (70, 76), (20, 46)], (8, 8, 10), outline=(24, 22, 26), width=2)
    for k in range(5):
        y = 62 - k * 8
        wd = 26 - k * 4
        col = (96 - k * 10, 94 - k * 10, 102 - k * 10)
        p.poly([(70 - wd, y), (70, y + wd * 0.5), (70 + wd, y), (70, y - wd * 0.5)], col, outline=(20, 18, 22), width=1.2)
    # side walls hints
    p.poly([(6, 46), (20, 46), (70, 76), (70, 88)], (44, 42, 50), outline=out, width=1.4)
    p.poly([(134, 46), (120, 46), (70, 76), (70, 88)], (30, 28, 34), outline=out, width=1.4)
    return finish_prop(p)

def pillar(w=52, h=140, broken=False):
    p = mk(w, h)
    out = (10, 8, 8)
    stone = (110, 106, 112); hi = (160, 156, 160); dark = (62, 58, 66)
    top = 26 if not broken else 74
    p.ellipse(26, h - 8, 22, 8, stone, outline=out, width=1.8)
    p.ellipse(26, h - 14, 16, 6, dark)
    p.poly([(14, h - 16), (16, top), (36, top), (38, h - 16)], stone, outline=out, width=2)
    p.poly([(16, h - 18), (17, top + 4), (23, top + 4), (22, h - 18)], hi)
    for k in range(5):
        y = top + 12 + k * 18
        p.line([(15, y), (37, y)], dark, 1.4)
    if broken:
        p.poly([(16, top), (22, top - 10), (28, top + 2), (34, top - 6), (36, top + 2), (36, top), (14, top + 2)], stone, outline=out, width=1.6)
    else:
        p.poly([(8, top + 8), (16, top - 2), (36, top - 2), (44, top + 8)], hi, outline=out, width=2)
        p.poly([(10, top - 2), (16, top - 8), (36, top - 8), (42, top - 2)], stone, outline=out, width=1.6)
    return finish_prop(p)

def tombstone(w=52, h=70, seed=40, pal=0):
    rng = random.Random(seed)
    p = mk(w, h)
    out = (10, 8, 8)
    cols = [((76, 76, 84), (120, 120, 130), (54, 54, 62)), ((86, 78, 66), (134, 122, 102), (58, 52, 44)),
            ((70, 82, 76), (110, 126, 116), (48, 58, 54))]
    base, hi, dark = cols[pal % 3]
    lean = rng.uniform(-5, 5)
    pts = [(8 + lean, h - 4), (10 + lean, 26), (26 + lean, 8), (42 + lean, 26), (44 + lean, h - 4)]
    p.poly(pts, base, outline=out, width=2)
    p.poly([(12 + lean, h - 8), (13 + lean, 28), (26 + lean, 13), (27 + lean, h - 8)], hi)
    p.poly([(20 + lean, h - 4), (22 + lean, 44), (30 + lean, 44), (32 + lean, h - 4)], dark)
    for k in range(3):
        p.line([(18 + lean, 30 + k * 7), (34 + lean, 30 + k * 7)], dark, 1.6)
    p.line([(26 + lean, 20), (26 + lean, 38)], dark, 2)
    p.line([(20 + lean, 25), (32 + lean, 25)], dark, 2)
    return finish_prop(p)

def sarcophagus(w=120, h=86):
    p = mk(w, h)
    out = (10, 8, 8)
    stone = (96, 90, 88); hi = (138, 130, 122); dark = (54, 48, 50); gold = (176, 140, 70)
    p.poly([(10, 54), (70, 24), (112, 46), (52, 76)], stone, outline=out, width=2)  # top
    p.poly([(10, 54), (52, 76), (52, h - 4), (10, h - 26)], dark, outline=out, width=2)
    p.poly([(52, 76), (112, 46), (112, h - 24), (52, h - 4)], shade(dark, 0.8), outline=out, width=2)
    p.poly([(18, 52), (70, 28), (104, 46), (52, 70)], (72, 68, 72), outline=out, width=1.4)
    # effigy
    p.ellipse(60, 48, 7, 5, hi, outline=out, width=1.2)
    p.poly([(40, 54), (52, 46), (68, 46), (80, 54), (68, 62), (52, 62)], (130, 122, 116), outline=out, width=1.2)
    p.line([(52, 62), (68, 62)], gold, 2)
    p.line([(54, 50), (66, 50)], gold, 1.6)
    return finish_prop(p)

def web(w=64, h=64):
    p = mk(w, h, ss=2)
    for k in range(5):
        a = k * math.pi / 10 + 0.1
        p.line([(4, 4), (4 + math.cos(a) * 52, 4 + math.sin(a) * 52)], (210, 214, 218, 130), 1.0)
    for r in (14, 28, 42):
        p.d.arc([4 * p.ss, 4 * p.ss, (4 + r * 2) * p.ss, (4 + r * 2) * p.ss], 8, 80, fill=c255((200, 206, 212)), width=p.ss)
    return p.finish()

def rubble(w=76, h=44, seed=41):
    rng = random.Random(seed)
    p = mk(w, h)
    for _ in range(9):
        x = rng.uniform(10, w - 10); y = rng.uniform(h * 0.45, h - 6)
        r = rng.uniform(4, 9)
        c = (rng.randint(60, 100), rng.randint(60, 96), rng.randint(64, 100))
        p.poly([(x - r, y + r * 0.3), (x - r * 0.5, y - r * 0.5), (x + r * 0.4, y - r * 0.4), (x + r, y + r * 0.4)], c, outline=(14, 12, 12), width=1.2)
    return finish_prop(p)

def banner(w=44, h=110):
    p = mk(w, h)
    out = (10, 8, 8)
    p.line([(10, 6), (10, h - 2)], (72, 54, 36), 4)
    p.line([(9, 8), (9, h - 4)], (120, 92, 58), 1.2)
    p.poly([(12, 10), (38, 14), (34, 62), (24, 54), (14, 66)], (92, 28, 28), outline=out, width=1.6)
    p.line([(24, 20), (24, 50)], (196, 168, 90), 2)
    p.line([(17, 28), (31, 28)], (196, 168, 90), 1.6)
    p.ellipse(24, 8, 3, 3, (190, 160, 80), outline=out, width=1.2)
    return finish_prop(p)

def well(w=110, h=110):
    p = mk(w, h)
    out = (10, 8, 8)
    p.ellipse(55, 84, 42, 18, (88, 86, 92), outline=out, width=2.4)
    p.ellipse(55, 74, 42, 18, (64, 62, 70), outline=out, width=2)
    p.ellipse(55, 70, 30, 12, (14, 20, 26), outline=out, width=1.6)
    p.ellipse(55, 72, 30, 11, (18, 34, 46))
    # posts & roof
    p.line([(20, 72), (20, 22)], (74, 54, 34), 4)
    p.line([(90, 72), (90, 22)], (74, 54, 34), 4)
    p.poly([(8, 26), (55, 6), (102, 26), (55, 34)], (78, 42, 34), outline=out, width=2)
    p.poly([(8, 26), (55, 6), (55, 14), (24, 30)], (112, 62, 48))
    p.line([(55, 16), (55, 42)], (130, 120, 102), 1.6)
    p.ellipse(55, 44, 4, 5, (96, 70, 40), outline=out, width=1.2)
    return finish_prop(p)

def cart(w=110, h=84):
    p = mk(w, h)
    out = (10, 8, 8)
    p.poly([(8, 40), (86, 28), (96, 44), (18, 58)], (96, 68, 38), outline=out, width=2)
    p.poly([(18, 58), (96, 44), (96, 60), (18, 74)], (70, 48, 26), outline=out, width=2)
    p.poly([(8, 40), (18, 58), (18, 74), (8, 56)], (54, 36, 20), outline=out, width=1.6)
    p.line([(92, 42), (w - 4, 52)], (70, 50, 32), 4)
    for wx, wy in ((36, 66), (82, 58)):
        p.ellipse(wx, wy, 15, 15, (80, 58, 36), outline=out, width=2)
        p.ellipse(wx, wy, 9, 9, (30, 24, 18))
        p.ellipse(wx, wy, 3, 3, (120, 96, 62))
    p.ellipse(40, 40, 8, 5, (150, 130, 90), outline=out, width=1.2)
    p.ellipse(60, 36, 7, 5, (120, 96, 60), outline=out, width=1.2)
    return finish_prop(p)

def cairn(w=130, h=110, n=6):
    frames = []
    for f in range(n):
        p = mk(w, h)
        out = (10, 8, 8)
        for i, (dx, dy, rx, ry) in enumerate([(0, 0, 40, 20), (-18, -18, 32, 18), (16, -36, 28, 16), (-4, -54, 22, 14), (2, -70, 16, 11)]):
            p.ellipse(w / 2 + dx, h - 18 + dy, rx, ry, (84 - i * 4, 82 - i * 4, 86 - i * 4), outline=out, width=2)
            p.ellipse(w / 2 + dx - rx * 0.25, h - 22 + dy, rx * 0.5, ry * 0.4, (120, 118, 122))
        pulse = 0.75 + 0.25 * math.sin(f / n * math.tau)
        c = (int(255 * pulse), int(80 * pulse), int(40 * pulse))
        for k in range(5):
            x = w / 2 - 10 + k * 5; y = h - 34 + (k % 2) * 9
            p.line([(x, y), (x, y - 9)], c, 2.2)
            p.line([(x, y - 5), (x + 4, y - 8)], c, 2)
        p.ellipse(w / 2, h - 70, 14 * pulse + 6, 14 * pulse + 6, (255, 90, 40, 70))
        frames.append(finish_prop(p, outline=None))
    strip = Image.new("RGBA", (w * n, h), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        strip.alpha_composite(im, (i * w, 0))
    return strip

def signpost(w=50, h=80):
    p = mk(w, h)
    out = (10, 8, 8)
    p.line([(25, h - 2), (25, 12)], (78, 58, 36), 4)
    p.poly([(6, 22), (44, 16), (46, 36), (8, 42)], (104, 76, 44), outline=out, width=1.6)
    p.line([(14, 28), (38, 24)], (54, 38, 22), 1.6)
    p.line([(14, 34), (32, 31)], (54, 38, 22), 1.6)
    return finish_prop(p)

# ---------------------------------------------------------------------------
def build_props(manifest):
    rng = random.Random(4242)
    atlas = AtlasPacker(max_w=2048, pad=2)
    def add(name, img, frames=1, fps=0):
        atlas.add(name, img, frames, fps)

    # nature
    add("tree_oak1", tree_oak(168, 210, 1, 0)); add("tree_oak2", tree_oak(176, 222, 2, 1))
    add("tree_oak3", tree_oak(160, 198, 3, 2)); add("tree_oak4", tree_oak(170, 214, 4, 3))
    add("tree_pine1", tree_pine(150, 220, 3, False, 0)); add("tree_pine2", tree_pine(142, 204, 4, False, 1)); add("tree_pine3", tree_pine(150, 228, 5, False, 2))
    add("tree_dead1", tree_dead(150, 190, 2)); add("tree_dead2", tree_dead(162, 176, 5))
    add("tree_snowpine1", tree_pine(150, 214, 6, True, 0)); add("tree_snowpine2", tree_pine(140, 200, 7, True, 0))
    add("tree_snowdead", tree_dead(150, 186, 8, True))
    add("tree_palm", tree_palm(150, 190, 4)); add("tree_swamp", tree_swamp(165, 205, 5))
    add("rock1", rock(84, 66, 6, 0)); add("rock2", rock(72, 52, 7, 1)); add("rock3", rock(94, 78, 8, 2)); add("rock4", rock(66, 50, 9, 3))
    add("boulder1", rock(118, 96, 10, 0)); add("boulder2", rock(120, 90, 11, 1)); add("rock_snow", rock(84, 64, 12, 3)); add("rock_ice", rock(80, 62, 13, 2))
    add("stalagmite1", stalagmite(56, 92, 8, 0)); add("stalagmite2", stalagmite(46, 72, 9, 1)); add("stalagmite3", stalagmite(62, 110, 10, 2))
    add("bush1", bush(70, 56, 11, 0)); add("bush2", bush(74, 58, 12, 1)); add("bush3", bush(64, 52, 13, 2)); add("bush4", bush(68, 54, 14, 3))
    add("bush_flower", bush(72, 58, 15, 1, True)); add("bush_flower2", bush(68, 56, 16, 0, True))
    add("tuft1", tuft(28, 24, 13, 0)); add("tuft2", tuft(26, 22, 14, 0)); add("tuft_dry", tuft(28, 24, 15, 1))
    add("mushroom1", mushrooms(40, 36, 14, 0)); add("mushroom2", mushrooms(38, 34, 15, 1)); add("mushroom3", mushrooms(36, 30, 16, 2))
    add("bones1", bones(52, 32, 15, "pile")); add("bones2", bones(48, 34, 16, "ribcage")); add("skull1", bones(34, 34, 17, "skull"))
    # town
    add("crate1", crate(48, 48, 20)); add("crate2", crate(42, 42, 21)); add("barrel1", barrel(36, 54, 22)); add("barrel2", barrel(32, 48, 23))
    add("chest1", chest(64, 56, 22)); add("stash", stash_chest(120, 96))
    add("tent1", tent(220, 160, 30, (150, 136, 108), (112, 40, 32))); add("tent2", tent(224, 162, 31, (120, 40, 40), (190, 160, 86), True)); add("tent3", tent(200, 146, 32, (104, 104, 92), (60, 80, 110)))
    add("wagon1", wagon(190, 130, 31)); add("cart1", cart(110, 84))
    add("campfire", campfire_frames(64, 64, 4), frames=4, fps=8)
    add("torch", torch_frames(32, 92, 4, True), frames=4, fps=8)
    add("walltorch", torch_frames(26, 48, 4, False), frames=4, fps=8)
    add("waypoint", waypoint_frames(168, 110, 6), frames=6, fps=8)
    add("portal_town", portal_frames(104, 150, 6, ((60, 120, 240), (190, 226, 255)), True), frames=6, fps=10)
    add("portal_red", portal_frames(104, 150, 6, ((220, 70, 30), (255, 220, 150)), True), frames=6, fps=10)
    add("portal_purple", portal_frames(104, 150, 6, ((150, 60, 220), (240, 200, 255)), True), frames=6, fps=10)
    add("shrine_blue", shrine_frames(80, 110, 6, (110, 180, 255)), frames=6, fps=8)
    add("shrine_red", shrine_frames(80, 110, 6, (255, 90, 60)), frames=6, fps=8)
    add("shrine_green", shrine_frames(80, 110, 6, (110, 230, 130)), frames=6, fps=8)
    add("shrine_gold", shrine_frames(80, 110, 6, (250, 210, 100)), frames=6, fps=8)
    add("cave_entrance", cave_entrance(190, 150))
    add("stairs_down", stairs_down(140, 100)); add("stairs_up", stairs_down(140, 100, True))
    add("pillar1", pillar(52, 140)); add("pillar2", pillar(52, 140, True))
    add("tombstone1", tombstone(52, 70, 40, 0)); add("tombstone2", tombstone(52, 70, 41, 1)); add("tombstone3", tombstone(52, 70, 42, 2)); add("tombstone4", tombstone(52, 70, 43, 0))
    add("sarcophagus", sarcophagus(120, 86)); add("web", web(64, 64)); add("rubble1", rubble(76, 44, 41)); add("rubble2", rubble(60, 36, 42))
    add("banner", banner(44, 110)); add("well", well(110, 110)); add("signpost", signpost(50, 80))
    add("cairn", cairn(130, 110, 6), frames=6, fps=8)
    atlas_img, regions = atlas.pack()
    save_img(atlas_img, "props.png")
    entries = {}
    for name, reg in regions.items():
        r = dict(reg); r["file"] = "props.png"
        entries[name] = r
    manifest["sprites"] = entries
    save_manifest(manifest)
    print("props atlas", atlas_img.size, len(entries))
    make_preview(atlas_img)

def make_preview(img):
    # crop some regions for a visual check
    w, h = img.size
    scale = min(1.0, 1400 / w)
    prev = Image.new("RGBA", (w, h), (24, 22, 26, 255))
    prev.alpha_composite(img)
    if scale < 1:
        prev = prev.resize((int(w * scale), int(h * scale)), Image.LANCZOS)
    prev.save(os.path.join(ROOT, "shots", "preview_props.png"))

if __name__ == "__main__":
    m = load_manifest()
    build_props(m)
