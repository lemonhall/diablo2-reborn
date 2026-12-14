# -*- coding: utf-8 -*-
"""Extra procedural foliage cards (dense leaf clumps, pine boughs, palm fronds, hanging moss)
for the upgraded tree models. Everything is synthesized from code; no external assets."""
import os, math, random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "gen3d", "tex")
os.makedirs(OUT, exist_ok=True)


def leaf_poly(cx, cy, ln, wd, ang):
    pts = []
    for i in range(9):
        t = i / 8.0
        w = math.sin(t * math.pi) ** 0.72 * wd
        pts.append((cx + math.cos(ang) * ln * t - math.sin(ang) * w,
                    cy + math.sin(ang) * ln * t + math.cos(ang) * w))
    for i in range(8, -1, -1):
        t = i / 8.0
        w = math.sin(t * math.pi) ** 0.72 * wd
        pts.append((cx + math.cos(ang) * ln * t + math.sin(ang) * w,
                    cy + math.sin(ang) * ln * t - math.cos(ang) * w))
    return pts


def leaf_clump(seed, palette, name, S=256, SS=3, count=360, core=True):
    rng = random.Random(seed)
    W = S * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    cx = cy = W * 0.5
    R = W * 0.40
    if core:
        dc = palette[0]
        dk = (int(dc[0] * 0.5), int(dc[1] * 0.5), int(dc[2] * 0.55))
        for _ in range(30):
            a = rng.uniform(0, math.tau)
            d = rng.uniform(0, 0.62) * R
            r = rng.uniform(0.2, 0.34) * R
            x = cx + math.cos(a) * d
            y = cy + math.sin(a) * d * 0.92
            dr.ellipse([x - r, y - r, x + r, y + r], fill=dk + (255,))
    for _ in range(count):
        a = rng.uniform(0, math.tau)
        d = (rng.random() ** 0.62) * R * 1.2
        x = cx + math.cos(a) * d
        y = cy + math.sin(a) * d * 0.92
        rim = d / (R * 1.2)
        ln = rng.uniform(0.036, 0.064) * W * (1.0 - 0.32 * rim)
        wd = ln * rng.uniform(0.34, 0.46)
        ang = rng.uniform(0, math.tau)
        lit = (0.5 - 0.5 * math.cos(a - 2.4)) * 0.42 + (0.55 - y / W) * 0.35 + rng.uniform(-0.26, 0.26)
        if lit > 0.54:
            c = palette[2]
        elif lit > 0.24:
            c = palette[1]
        else:
            c = palette[0]
        sh = rng.uniform(0.86, 1.12)
        c = tuple(min(255, int(v * sh)) for v in c)
        hi = tuple(min(255, int(v * 1.18 + 8)) for v in c)
        dr.polygon(leaf_poly(x, y, ln, wd, ang), fill=c + (255,))
        dr.line([(x, y), (x + math.cos(ang) * ln, y + math.sin(ang) * ln)], fill=hi + (190,), width=max(1, SS // 2))
    for _ in range(5):
        a = rng.uniform(0, math.tau)
        dr.line([(cx, cy), (cx + math.cos(a) * R * 0.9, cy + math.sin(a) * R * 0.9)], fill=(46, 34, 22, 190), width=max(1, SS))
    img.resize((S, S), Image.LANCZOS).save(os.path.join(OUT, name))


def pine_bough(seed, name, snow=False, S=256, SS=3):
    rng = random.Random(seed)
    W = S * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    # stem curve (base at bottom center, tip near top)
    stem = []
    for i in range(14):
        t = i / 13.0
        stem.append((W * 0.5 + math.sin(t * 2.2 + 0.5) * W * 0.018, W * (0.97 - 0.86 * t)))
    # dark inner mass so the bough reads dense from a distance
    for i in range(len(stem) - 1):
        t = i / float(len(stem) - 1)
        wdt = int(W * (0.14 * (1.0 - 0.72 * t)) + 4)
        dr.line([stem[i], stem[i + 1]], fill=(20, 36, 28, 255), width=wdt)

    def stem_at(t):
        y = W * (0.97 - 0.86 * t)
        x = W * 0.5 + math.sin(t * 2.2 + 0.5) * W * 0.018
        return x, y

    greens = [(30, 60, 44), (42, 78, 54), (58, 98, 64), (24, 48, 36)]
    n_side = 13
    for k in range(n_side):
        t = (k + 0.5) / float(n_side + 1)
        x0, y0 = stem_at(t)
        ln = W * (0.40 * (1.0 - 0.70 * t) + 0.045) * rng.uniform(0.86, 1.1)
        for side in (-1, 1):
            if t > 0.65 and rng.random() < 0.15:
                continue
            theta = math.radians(36 + 26 * t) + rng.uniform(-0.12, 0.12)
            dx = side * math.cos(theta)
            dy = -math.sin(theta)
            x1 = x0 + dx * ln
            y1 = y0 + dy * ln
            dr.line([(x0, y0), (x1, y1)], fill=(44, 34, 24, 255), width=max(2, int(W * 0.010)))
            # dense needles along the branchlet
            n_need = 26
            for j in range(n_need):
                tj = (j + 0.6) / n_need
                px = x0 + (x1 - x0) * tj
                py = y0 + (y1 - y0) * tj
                for s2 in (-1, 1):
                    a3 = math.atan2(dy, dx) + s2 * (0.95 + rng.uniform(-0.1, 0.1))
                    l3 = rng.uniform(0.024, 0.042) * W * (1.0 - 0.35 * tj)
                    c = rng.choice(greens)
                    c = tuple(min(255, int(v * rng.uniform(0.88, 1.14))) for v in c)
                    dr.line([(px, py), (px + math.cos(a3) * l3, py + math.sin(a3) * l3)], fill=c + (255,), width=max(1, int(SS * 0.8)))
            if snow:
                # snow lying on the upper side of the branchlet
                for j in range(9):
                    tj = rng.uniform(0.15, 0.95)
                    px = x0 + (x1 - x0) * tj
                    py = y0 + (y1 - y0) * tj
                    rr = rng.uniform(0.008, 0.016) * W
                    dr.ellipse([px - rr - 1, py - rr * 2.0 - 2, px + rr + 1, py + rr * 0.6 - 2], fill=(222, 232, 244, 235))
    # needles near the tip
    for j in range(30):
        t = rng.uniform(0.72, 1.0)
        x0, y0 = stem_at(t)
        for s2 in (-1, 1):
            a3 = -math.pi / 2 + s2 * rng.uniform(0.2, 0.75)
            l3 = rng.uniform(0.03, 0.055) * W
            c = rng.choice([(36, 70, 50), (48, 86, 58), (60, 100, 66)])
            dr.line([(x0, y0), (x0 + math.cos(a3) * l3, y0 + math.sin(a3) * l3)], fill=c + (255,), width=SS)
    # stem on top
    dr.line(stem, fill=(62, 46, 32, 255), width=max(2, int(W * 0.016)), joint="curve")
    if snow:
        for j in range(10):
            t = rng.uniform(0.0, 0.9)
            x0, y0 = stem_at(t)
            rr = rng.uniform(0.014, 0.028) * W
            dr.ellipse([x0 - rr, y0 - rr * 2.2, x0 + rr, y0 + rr * 0.5], fill=(230, 238, 248, 235))
    img.resize((S, S), Image.LANCZOS).save(os.path.join(OUT, name))


def palm_frond(seed, name, dry=False, W=128, H=256, SS=3):
    rng = random.Random(seed)
    w = W * SS
    h = H * SS
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)

    def spine(t):
        x = w * 0.5 + math.sin(t * 2.6) * w * 0.10
        y = h * (0.98 - 0.93 * t)
        return x, y

    if dry:
        cols = [(96, 76, 40), (124, 98, 52), (146, 118, 64)]
        stem_c = (84, 64, 36)
    else:
        cols = [(34, 66, 30), (54, 92, 40), (88, 116, 50)]
        stem_c = (70, 86, 40)
    n_leaf = 26
    # dark underlay along the rachis
    for i in range(20):
        t0 = i / 20.0
        t1 = (i + 1) / 20.0
        x0, y0 = spine(t0)
        x1, y1 = spine(t1)
        dr.line([(x0, y0), (x1, y1)], fill=tuple(int(v * 0.55) for v in cols[0]) + (255,), width=int(w * (0.16 * (1.0 - 0.5 * t0)) + 3))
    for k in range(n_leaf):
        t = (k + 0.5) / n_leaf
        x0, y0 = spine(t)
        ln = w * (0.46 * (1.0 - 0.62 * t) + 0.06) * rng.uniform(0.9, 1.08)
        for side in (-1, 1):
            a = math.radians(90 - 34 - 22 * t) + rng.uniform(-0.08, 0.08)
            dx = side * math.cos(a)
            dy = -math.sin(a)
            # leaflets as thin tapered leaves
            ang = math.atan2(dy, dx)
            c = rng.choice(cols)
            c = tuple(min(255, int(v * rng.uniform(0.9, 1.1))) for v in c)
            dr.polygon(leaf_poly(x0, y0, ln, ln * 0.14, ang), fill=c + (255,))
            dr.line([(x0, y0), (x0 + dx * ln, y0 + dy * ln)], fill=c + (200,), width=max(1, SS // 2))
    # rachis on top
    pts = [spine(i / 16.0) for i in range(17)]
    dr.line(pts, fill=stem_c + (255,), width=max(2, int(w * 0.033)), joint="curve")
    img.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, name))


def moss_card(seed, name, W=128, H=256, SS=3):
    rng = random.Random(5031)
    w = W * SS
    h = H * SS
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    cols = [(48, 68, 42), (64, 86, 50), (84, 106, 60), (40, 58, 38)]
    for k in range(46):
        x0 = w * rng.uniform(0.08, 0.92)
        ln = h * rng.uniform(0.35, 0.95)
        bend = rng.uniform(-0.18, 0.18) * w
        c = rng.choice(cols)
        pts = []
        for i in range(9):
            t = i / 8.0
            pts.append((x0 + bend * t * t + math.sin(t * 5.0 + k) * w * 0.02, t * ln))
        dr.line(pts, fill=c + (240,), width=max(1, int(SS * rng.uniform(1.0, 2.4))), joint="curve")
        for j in range(4):
            t = rng.uniform(0.15, 0.9)
            px = x0 + bend * t * t
            py = t * ln
            for s in (-1, 1):
                l2 = w * rng.uniform(0.02, 0.05)
                dr.line([(px, py), (px + s * l2, py + l2 * 0.8)], fill=c + (220,), width=max(1, SS // 2))
    img.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, name))


def bark_textures(seed=700, S=512):
    # vertical-furrowed bark: elongated streaks, deep cracks, subtle moss specks
    import numpy as np
    rng = np.random.default_rng(seed)
    # streak noise: generate coarse columns then stretch along y
    base = rng.random((S, S)).astype(np.float32)
    # blur vertically (wrap) via repeated box blur on y axis
    k = 41
    acc = np.zeros_like(base)
    for i in range(k):
        acc += np.roll(base, i - k // 2, axis=0)
    base = acc / k
    # second octave finer
    fine = rng.random((S, S)).astype(np.float32)
    k2 = 9
    acc2 = np.zeros_like(fine)
    for i in range(k2):
        acc2 += np.roll(fine, i - k2 // 2, axis=0)
    fine = acc2 / k2
    h = base * 0.72 + fine * 0.28
    h = (h - h.min()) / (h.max() - h.min())
    # furrow ridging: emphasize deep vertical grooves
    h = np.power(h, 1.35)
    # horizontal cracks every so often
    for _ in range(14):
        yy = int(rng.integers(0, S)); x0 = int(rng.integers(0, S)); ln = int(rng.integers(30, 120))
        xs = (np.arange(ln) + x0) % S
        ys = (yy + (np.sin(np.arange(ln) * 0.15) * 3).astype(int)) % S
        h[ys, xs] *= 0.55
    h = (h - h.min()) / (h.max() - h.min())
    # colorize: dark crack -> mid brown -> lighter ridge
    dark = np.array([26, 18, 13], dtype=np.float32)
    mid = np.array([78, 58, 40], dtype=np.float32)
    lite = np.array([128, 100, 72], dtype=np.float32)
    rgb = np.zeros((S, S, 3), dtype=np.float32)
    t = h[..., None]
    lo = t < 0.5
    rgb = np.where(lo, dark + (mid - dark) * (t / 0.5), mid + (lite - mid) * ((t - 0.5) / 0.5))
    rgb *= (0.92 + 0.16 * rng.random((S, S, 1)).astype(np.float32))
    # slight green moss specks in the cracks
    moss_mask = (rng.random((S, S)) < 0.035) & (h < 0.42)
    rgb[moss_mask] = rgb[moss_mask] * 0.6 + np.array([54, 74, 38], dtype=np.float32) * 0.4
    rgb = np.clip(rgb, 0, 255).astype(np.uint8)
    Image.fromarray(rgb, "RGB").save(os.path.join(OUT, "bark_albedo.png"))
    # normal map from height (wrap)
    gx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 3.2
    gy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 3.2
    nx, ny, nz = -gx, -gy, np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nrm = np.stack([(nx / ln) * 0.5 + 0.5, (ny / ln) * 0.5 + 0.5, (nz / ln) * 0.5 + 0.5], axis=-1)
    Image.fromarray(np.clip(nrm * 255, 0, 255).astype(np.uint8), "RGB").save(os.path.join(OUT, "bark_normal.png"))
    # emit map (unused but keep dark)
    emit = np.zeros((S, S, 3), dtype=np.uint8)
    Image.fromarray(emit, "RGB").save(os.path.join(OUT, "bark_emit.png"))


def main():
    leaf_clump(601, [(34, 56, 26), (58, 86, 38), (104, 126, 58)], "card_leaves.png")
    leaf_clump(602, [(30, 50, 28), (52, 78, 40), (94, 114, 56)], "card_leaves_dark.png")
    leaf_clump(603, [(76, 52, 22), (124, 86, 30), (176, 128, 48)], "card_leaves_gold.png")
    pine_bough(611, "card_pine_bough.png", snow=False)
    pine_bough(612, "card_pine_bough_snow.png", snow=True)
    palm_frond(621, "card_palm_frond.png", dry=False)
    palm_frond(622, "card_palm_frond_dry.png", dry=True)
    moss_card(631, "card_moss.png")
    bark_textures()
    print("cards2 done")


if __name__ == "__main__":
    main()
