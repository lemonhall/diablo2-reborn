# -*- coding: utf-8 -*-
"""Procedural ground decal textures (RGBA, transparent background)."""
import os, math, random
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "gen3d", "tex")
os.makedirs(OUT, exist_ok=True)


def save(img, name):
    img.save(os.path.join(OUT, name))


def cracks(seed, name, S=256):
    rng = random.Random(seed)
    img = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    W = S * 2

    def branch(x, y, ang, ln, width, depth):
        pts = [(x, y)]
        steps = max(3, int(ln / 14))
        for i in range(steps):
            ang += rng.uniform(-0.35, 0.35)
            x += math.cos(ang) * ln / steps
            y += math.sin(ang) * ln / steps
            pts.append((x, y))
            if depth < 3 and rng.random() < 0.22:
                branch(x, y, ang + rng.choice((-1, 1)) * rng.uniform(0.5, 1.0), ln * 0.45, max(1, width - 1), depth + 1)
        a = rng.randint(120, 190)
        dr.line(pts, fill=(22, 17, 13, a), width=width, joint="curve")
        if depth == 0 and width > 2:
            dr.line([(px + 2, py + 2) for px, py in pts], fill=(70, 58, 45, 70), width=1, joint="curve")

    for _ in range(5):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.05, 0.32) * W
        x = W * 0.5 + math.cos(a) * r
        y = W * 0.5 + math.sin(a) * r
        branch(x, y, rng.uniform(0, math.tau), W * rng.uniform(0.22, 0.42), rng.randint(3, 5), 0)
    img = img.resize((S, S), Image.LANCZOS)
    # soft darker halo
    blur = img.filter(ImageFilter.GaussianBlur(4))
    out = Image.alpha_composite(blur, img)
    save(out, name)


def blood(seed, name, S=256):
    rng = random.Random(seed)
    img = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    W = S * 2
    cx = cy = W * 0.5
    for _ in range(9):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0, 0.16) * W
        r = rng.uniform(0.05, 0.14) * W
        x = cx + math.cos(a) * d
        y = cy + math.sin(a) * d
        col = (rng.randint(60, 96), rng.randint(8, 18), rng.randint(8, 16), rng.randint(120, 190))
        dr.ellipse([x - r, y - r * 0.85, x + r, y + r * 0.85], fill=col)
    for _ in range(46):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.18, 0.46) * W
        r = rng.uniform(2, 8) * 2
        x = cx + math.cos(a) * d
        y = cy + math.sin(a) * d
        dr.ellipse([x - r, y - r, x + r, y + r], fill=(70, 10, 10, rng.randint(90, 160)))
    img = img.filter(ImageFilter.GaussianBlur(1.2)).resize((S, S), Image.LANCZOS)
    save(img, name)


def footprints(seed, name, S=256):
    rng = random.Random(seed)
    img = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    W = S * 2
    # walk diagonally across the tile with alternating left/right prints
    n = 7
    for i in range(n):
        t = (i + 0.5) / n
        x = W * (0.16 + 0.68 * t)
        y = W * (0.82 - 0.66 * t) + (18 if i % 2 == 0 else -18)
        ang = math.radians(-52)
        px, py = x, y
        # boot = sole ellipse + heel ellipse rotated via a temp layer is overkill: draw axis-aligned soft blobs
        a = rng.randint(70, 120)
        col = (58, 46, 34, a)
        dr.ellipse([px - 17, py - 34, px + 17, py + 20], fill=col)
        dr.ellipse([px - 14, py + 12, px + 14, py + 38], fill=(58, 46, 34, a + 15))
    img = img.filter(ImageFilter.GaussianBlur(2.2)).resize((S, S), Image.LANCZOS)
    save(img, name)


def leaves(seed, name, S=256):
    rng = random.Random(seed)
    img = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    W = S * 2
    cols = [(60, 82, 38), (96, 100, 42), (128, 92, 34), (110, 70, 30), (78, 96, 46), (146, 112, 44)]
    for _ in range(46):
        a = rng.uniform(0, math.tau)
        d = abs(rng.gauss(0, 0.38)) * W * 0.5
        x = W * 0.5 + math.cos(a) * d
        y = W * 0.5 + math.sin(a) * d * 0.9
        if x < 20 or y < 20 or x > W - 20 or y > W - 20:
            continue
        ln = rng.uniform(12, 26) * 2
        wd = ln * rng.uniform(0.32, 0.45)
        ang = rng.uniform(0, math.tau)
        c = rng.choice(cols)
        c = tuple(min(255, int(v * rng.uniform(0.85, 1.12))) for v in c)
        pts = []
        for i in range(7):
            tt = i / 6.0
            w = math.sin(tt * math.pi) * wd
            pts.append((x + math.cos(ang) * ln * tt - math.sin(ang) * w, y + math.sin(ang) * ln * tt + math.cos(ang) * w))
        for i in range(6, -1, -1):
            tt = i / 6.0
            w = math.sin(tt * math.pi) * wd
            pts.append((x + math.cos(ang) * ln * tt + math.sin(ang) * w, y + math.sin(ang) * ln * tt - math.cos(ang) * w))
        dr.polygon(pts, fill=c + (225,))
    img = img.resize((S, S), Image.LANCZOS)
    save(img, name)


def scorch(seed, name, S=256):
    rng = random.Random(seed)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    W = S
    cx = cy = W * 0.5
    for r in range(58, 6, -3):
        a = int(150 * (1 - r / 58.0) ** 1.4)
        jitter = rng.randint(-3, 3)
        dr.ellipse([cx - r - jitter, cy - r * 0.9, cx + r + jitter, cy + r * 0.9], fill=(16, 11, 9, a))
    for _ in range(26):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.05, 0.42) * W
        rr = rng.uniform(1.5, 5)
        x = cx + math.cos(a) * d
        y = cy + math.sin(a) * d
        dr.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(22, 15, 12, rng.randint(70, 140)))
    img = img.filter(ImageFilter.GaussianBlur(2.5))
    d2 = ImageDraw.Draw(img)
    for _ in range(14):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.1, 0.36) * W
        x = cx + math.cos(a) * d
        y = cy + math.sin(a) * d
        rr = rng.uniform(1.5, 3.2)
        d2.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(220, 90, 25, 170))
    save(img, name)


def moss(seed, name, S=256):
    rng = random.Random(seed)
    img = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    W = S * 2
    cols = [(52, 72, 38), (66, 88, 46), (80, 102, 54), (44, 62, 36)]
    for _ in range(90):
        a = rng.uniform(0, math.tau)
        d = abs(rng.gauss(0, 0.34)) * W * 0.5
        x = W * 0.5 + math.cos(a) * d
        y = W * 0.5 + math.sin(a) * d * 0.85
        r = rng.uniform(10, 34)
        c = rng.choice(cols)
        dr.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=tuple(c) + (rng.randint(50, 110),))
    img = img.filter(ImageFilter.GaussianBlur(3)).resize((S, S), Image.LANCZOS)
    save(img, name)


def main():
    cracks(801, "decal_crack.png")
    blood(802, "decal_blood.png")
    footprints(803, "decal_footprints.png")
    leaves(804, "decal_leaves.png")
    scorch(805, "decal_scorch.png")
    moss(806, "decal_moss.png")
    print("decals done")


if __name__ == "__main__":
    main()
