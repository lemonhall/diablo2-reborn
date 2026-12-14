"""Procedural isometric terrain tiles, terrain transitions and wall blocks."""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from art_common import *

TW, TH = TILE_W, TILE_H

def _finalize_diamond(img):
    arr = np.array(img)
    if arr.shape[2] == 3:
        arr = np.dstack([arr, np.full(arr.shape[:2], 255, dtype=np.uint8)])
    apply_diamond(arr, TW, TH)
    return Image.fromarray(arr, "RGBA")

def _inside(x, y, margin=0.88):
    p = (x - 64) / 64.0; q = (y - 32) / 32.0
    return abs(p) + abs(q) <= margin

def _overlay(img, fn):
    ov = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    fn(ImageDraw.Draw(ov))
    img.alpha_composite(ov)
    return img

def _color_field(rng, lo, mid, hi, oct=4, bx=6, by=3):
    n = fbm(TW, TH, rng, oct, bx, by)
    n = np.clip((n - 0.25) / 0.5, 0, 1)[..., None]
    lo = np.array(lo, dtype=np.float32); mid = np.array(mid, dtype=np.float32); hi = np.array(hi, dtype=np.float32)
    a = lo + (mid - lo) * np.clip(n * 2, 0, 1)
    b = mid + (hi - mid) * np.clip(n * 2 - 1, 0, 1)
    return a + (b - a) * 0.5

# ----------------------------------------------------------------------------
# individual terrain painters
# ----------------------------------------------------------------------------
def t_grass(rng, v):
    col = _color_field(rng, (42, 52, 26), (64, 76, 34), (96, 106, 50))
    col *= (0.82 + 0.36 * fbm(TW, TH, rng, 2, 3, 2))[..., None]
    col *= (0.92 + 0.16 * fbm(TW, TH, rng, 2, 20, 10))[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(120):
            x = rng.integers(6, 122); y = rng.integers(8, 58)
            if not _inside(x, y, 0.86): continue
            ln = rng.integers(3, 7)
            if rng.random() < 0.55:
                c = (rng.integers(78, 112), rng.integers(94, 124), rng.integers(44, 62))
            else:
                c = (rng.integers(28, 40), rng.integers(38, 50), rng.integers(18, 26))
            dr.line([(x, y), (x + rng.integers(-2, 3), y - ln)], fill=c + (int(rng.integers(110, 190)),), width=1)
        if v in (2, 4, 5):
            for _ in range(int(rng.integers(2, 6))):
                x = int(rng.integers(22, 106)); y = int(rng.integers(16, 50))
                if not _inside(x, y, 0.78): continue
                c = random.Random(v * 17 + x).choice([(232, 226, 200), (216, 192, 96), (143, 154, 216), (196, 106, 106)])
                dr.point([(x, y), (x + 1, y), (x, y + 1)], fill=c + (230,))
        if v == 3:
            for _ in range(3):
                x = int(rng.integers(30, 98)); y = int(rng.integers(20, 46))
                dr.ellipse([x, y, x + rng.integers(4, 9), y + rng.integers(2, 4)], fill=(62, 48, 32, 150))
    return _finalize_diamond(_overlay(img, d))

def t_dirt(rng, v):
    col = _color_field(rng, (46, 34, 24), (74, 56, 38), (104, 82, 56))
    col *= (0.86 + 0.28 * fbm(TW, TH, rng, 2, 4, 2))[..., None]
    col *= (0.93 + 0.14 * fbm(TW, TH, rng, 2, 24, 12))[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(int(rng.integers(30, 55))):
            x = rng.integers(8, 120); y = rng.integers(8, 56)
            if not _inside(x, y, 0.86): continue
            s = rng.integers(1, 3)
            c = (rng.integers(90, 130), rng.integers(80, 112), rng.integers(62, 86)) if rng.random() < 0.5 else (rng.integers(26, 40), rng.integers(20, 30), rng.integers(14, 22))
            dr.ellipse([x, y, x + s + 1, y + s], fill=c + (200,))
            dr.point([(x, y + s + 1), (x + 1, y + s + 1)], fill=(20, 14, 10, 150))
        # cart ruts
        for k in range(2):
            pts = []
            for i in range(0, 129, 8):
                q = (i - 64) / 64.0
                yy = 32 + (18 if v % 2 else -14) + k * 6 + math.sin(i * 0.09 + k * 2 + v) * 3
                pts.append((i, yy))
            dr.line(pts, fill=(28, 21, 15, 120), width=2)
            dr.line([(x, y + 2) for x, y in pts], fill=(112, 92, 66, 60), width=1)
    return _finalize_diamond(_overlay(img, d))

def _cobble(rng, base, mortar, moss=False, tile_size=26, snow=False, cracks_glow=None, dust=None):
    S = 2
    W, H = TW * S, TH * S
    img = Image.new("RGBA", (W, H), c255(mortar))
    dr = ImageDraw.Draw(img)
    # jittered grid of stones
    stones = []
    step = tile_size
    for gy in range(-1, H // (step // 2) + 2):
        for gx in range(-1, W // step + 2):
            cx = gx * step + (step / 2 if gy % 2 else 0) + rng.integers(-step // 5, step // 5)
            cy = gy * (step // 2) + rng.integers(-3, 4)
            stones.append((cx, cy))
    for (cx, cy) in stones:
        rx = step * (0.40 + rng.random() * 0.10)
        ry = step * (0.21 + rng.random() * 0.07)
        k = 0.78 + rng.random() * 0.42
        c = tuple(int(max(0, min(255, base[i] * k))) for i in range(3))
        hi = shade(c, 1.20); lo = shade(c, 0.68)
        dr.ellipse([cx - rx, cy - ry + 3, cx + rx, cy + ry + 3], fill=c255(lo))
        dr.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=c255(c))
        dr.arc([cx - rx + 3, cy - ry + 2, cx + rx - 3, cy + ry - 2], 190, 330, fill=c255(hi), width=max(1, S))
        if rng.random() < 0.25:
            dr.line([(cx - rx * 0.4, cy - 1), (cx + rx * 0.2, cy + 2), (cx + rx * 0.5, cy)], fill=c255(lo), width=1)
    if moss:
        ov = Image.new("RGBA", (W, H), (0, 0, 0, 0)); od = ImageDraw.Draw(ov)
        for _ in range(26):
            x = rng.integers(0, W); y = rng.integers(0, H)
            r = rng.integers(6, 18)
            od.ellipse([x - r, y - r // 2, x + r, y + r // 2], fill=(rng.integers(38, 70), rng.integers(66, 96), rng.integers(28, 44), 120))
        img.alpha_composite(ov)
    if dust:
        arr = np.array(img).astype(np.float32)
        n = fbm(W, H, rng, 3, 6, 3)[..., None]
        arr[:, :, :3] = arr[:, :, :3] * (1 - 0.35 * n) + np.array(dust, dtype=np.float32) * (0.35 * n)
        img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    img = img.resize((TW, TH), Image.LANCZOS)
    if cracks_glow:
        def d(dr):
            for _ in range(int(rng.integers(2, 5))):
                x = int(rng.integers(20, 108)); y = int(rng.integers(14, 50))
                pts = [(x, y)]
                for _i in range(int(rng.integers(2, 5))):
                    x += int(rng.integers(-12, 13)); y += int(rng.integers(-5, 6))
                    pts.append((x, y))
                dr.line(pts, fill=(30, 8, 4, 220), width=3)
                dr.line(pts, fill=cracks_glow + (235,), width=1)
        _overlay(img, d)
    if snow:
        ov = Image.new("RGBA", (TW, TH), (0, 0, 0, 0)); od = ImageDraw.Draw(ov)
        for _ in range(30):
            x = rng.integers(8, 120); y = rng.integers(8, 56)
            if not _inside(x, y, 0.9): continue
            r = rng.integers(4, 14)
            od.ellipse([x - r, y - r // 3, x + r, y + r // 3], fill=(220, 230, 240, rng.integers(70, 150)))
        img.alpha_composite(ov)
    return _finalize_diamond(img)

def t_cobble(rng, v):
    return _cobble(rng, (104, 96, 82), (34, 29, 24), moss=(v in (1, 4, 5)), tile_size=26)

def t_stone(rng, v):
    # large blue-grey flagstones
    img = _cobble(rng, (82, 86, 96), (24, 24, 30), moss=(v in (2, 5)), tile_size=44)
    def d(dr):
        for _ in range(int(rng.integers(1, 4))):
            x = int(rng.integers(24, 100)); y = int(rng.integers(16, 48))
            pts = [(x, y)]
            for _i in range(int(rng.integers(2, 5))):
                x += int(rng.integers(-14, 15)); y += int(rng.integers(-6, 7))
                pts.append((x, y))
            dr.line(pts, fill=(18, 18, 24, 200), width=1)
        if v == 3:
            dr.ellipse([54, 28, 70, 36], fill=(40, 38, 36, 170))
            dr.line([(58, 31), (66, 31)], fill=(160, 156, 148, 200), width=1)
    return _finalize_diamond(_overlay(img, d))

def t_cave(rng, v):
    col = _color_field(rng, (34, 28, 22), (62, 52, 40), (92, 78, 60))
    col *= (0.82 + 0.36 * fbm(TW, TH, rng, 3, 5, 3))[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(int(rng.integers(26, 40))):
            x = rng.integers(8, 118); y = rng.integers(8, 56)
            if not _inside(x, y, 0.86): continue
            r = rng.integers(2, 6)
            c = (rng.integers(60, 104), rng.integers(52, 86), rng.integers(40, 64)) if rng.random() < 0.55 else (rng.integers(24, 38), rng.integers(20, 30), rng.integers(16, 24))
            dr.polygon([(x - r, y + 1), (x - r // 2, y - r // 2), (x + r, y - 1), (x + r // 2, y + r // 2)], fill=c + (210,))
            dr.line([(x - r + 1, y), (x - r // 2, y - r // 2 + 1)], fill=shade(c, 1.25) + (180,), width=1)
        if v in (1, 4):
            for _ in range(3):
                x = rng.integers(30, 98); y = rng.integers(28, 44)
                dr.ellipse([x, y, x + rng.integers(8, 18), y + 3], fill=(18, 26, 26, 140))
    return _finalize_diamond(_overlay(img, d))

def t_sand(rng, v):
    ys, xs = np.mgrid[0:TH, 0:TW]
    rip = np.sin((xs * 0.16 + ys * 0.55) + fbm(TW, TH, rng, 2, 4, 2) * 6.0) * 0.5 + 0.5
    col = _color_field(rng, (112, 92, 58), (158, 132, 84), (200, 172, 112))
    col *= (0.86 + 0.2 * rip)[..., None]
    col *= (0.92 + 0.14 * fbm(TW, TH, rng, 2, 18, 9))[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(18):
            x = rng.integers(10, 116); y = rng.integers(10, 54)
            if not _inside(x, y, 0.85): continue
            c = (rng.integers(80, 120), rng.integers(66, 96), rng.integers(44, 64))
            dr.ellipse([x, y, x + 2, y + 1], fill=c + (200,))
    return _finalize_diamond(_overlay(img, d))

def t_sand_cobble(rng, v):
    return _cobble(rng, (166, 136, 92), (86, 66, 42), tile_size=36, dust=(186, 156, 108))

def t_jungle(rng, v):
    col = _color_field(rng, (24, 38, 22), (44, 66, 32), (78, 96, 46))
    col *= (0.8 + 0.4 * fbm(TW, TH, rng, 3, 4, 2))[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(70):
            x = rng.integers(8, 118); y = rng.integers(8, 56)
            if not _inside(x, y, 0.85): continue
            if rng.random() < 0.5:
                dr.line([(x, y), (x + rng.integers(4, 10), y - rng.integers(1, 4))], fill=(rng.integers(56, 92), rng.integers(86, 118), rng.integers(38, 56), 190), width=2)
            else:
                dr.line([(x, y), (x + rng.integers(-3, 4), y - rng.integers(3, 7))], fill=(rng.integers(20, 34), rng.integers(40, 58), rng.integers(20, 30), 190), width=1)
        if v in (2, 4):
            for _ in range(4):
                x = rng.integers(24, 104); y = rng.integers(24, 42)
                dr.ellipse([x, y, x + 10, y + 5], fill=(16, 30, 34, 130))
    return _finalize_diamond(_overlay(img, d))

def t_jungle_cobble(rng, v):
    return _cobble(rng, (78, 88, 66), (20, 30, 18), moss=True, tile_size=30)

def t_hell(rng, v):
    col = _color_field(rng, (24, 16, 15), (48, 30, 26), (78, 48, 36))
    col *= (0.8 + 0.4 * fbm(TW, TH, rng, 3, 5, 3))[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(int(rng.integers(2, 5))):
            x = int(rng.integers(16, 112)); y = int(rng.integers(14, 50))
            pts = [(x, y)]
            for _i in range(int(rng.integers(2, 5))):
                x = max(8, min(120, x + int(rng.integers(-16, 17)))); y = max(8, min(56, y + int(rng.integers(-7, 8))))
                pts.append((x, y))
            dr.line(pts, fill=(16, 6, 4, 230), width=4)
            dr.line(pts, fill=(150, 40, 10, 220), width=2)
            dr.line(pts, fill=(255, 130, 40, 230), width=1)
        for _ in range(10):
            x = rng.integers(14, 112); y = rng.integers(12, 52)
            dr.point((x, y), fill=(120, 110, 100, 120))
    return _finalize_diamond(_overlay(img, d))

def t_hell_stone(rng, v):
    return _cobble(rng, (70, 52, 50), (16, 10, 12), tile_size=38, cracks_glow=(240, 90, 28))

def t_snow(rng, v):
    col = _color_field(rng, (150, 166, 190), (196, 210, 228), (236, 242, 250))
    col *= (0.9 + 0.2 * fbm(TW, TH, rng, 3, 5, 3))[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(14):
            x = rng.integers(12, 112); y = rng.integers(10, 52)
            r = rng.integers(4, 12)
            dr.ellipse([x, y, x + r, y + r // 3], fill=(120, 140, 172, 90))
        for _ in range(16):
            x = rng.integers(12, 116); y = rng.integers(10, 54)
            dr.point((x, y), fill=(255, 255, 255, 230))
    return _finalize_diamond(_overlay(img, d))

def t_snow_stone(rng, v):
    return _cobble(rng, (120, 120, 130), (60, 62, 74), tile_size=36, snow=True)

def t_ice(rng, v):
    col = _color_field(rng, (96, 150, 180), (150, 202, 226), (214, 240, 250))
    col *= (0.86 + 0.28 * fbm(TW, TH, rng, 3, 5, 3))[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(int(rng.integers(2, 5))):
            x = int(rng.integers(20, 104)); y = int(rng.integers(14, 50))
            pts = [(x, y)]
            for _i in range(int(rng.integers(2, 5))):
                x = max(8, min(120, x + int(rng.integers(-18, 19)))); y = max(8, min(56, y + int(rng.integers(-8, 9))))
                pts.append((x, y))
            dr.line(pts, fill=(60, 110, 150, 170), width=1)
            dr.line([(px + 1, py + 1) for px, py in pts], fill=(240, 250, 255, 150), width=1)
    return _finalize_diamond(_overlay(img, d))

def t_wood(rng, v):
    col = _color_field(rng, (44, 30, 20), (74, 52, 34), (108, 78, 50))
    ys = np.arange(TH)[:, None]
    grain = 0.5 + 0.5 * np.sin(ys * 0.9 + fbm(TW, TH, rng, 2, 8, 2) * 8)
    col *= (0.82 + 0.26 * grain)[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for k in range(-2, 6):
            x = k * 28 + 10
            dr.line([(x, 0), (x + 64, 64)], fill=(20, 12, 8, 190), width=2)
        for _ in range(10):
            x = rng.integers(20, 108); y = rng.integers(16, 48)
            if _inside(x, y, 0.8): dr.ellipse([x, y, x + 2, y + 1], fill=(20, 16, 12, 220))
    return _finalize_diamond(_overlay(img, d))

def t_water(rng, v, frame):
    xs, ys = np.mgrid[0:TH, 0:TW].astype(np.float32)
    ph = frame * 1.6
    n = fbm(TW, TH, rng, 3, 5, 3)
    wav = np.sin(xs * 0.11 + ys * 0.28 + ph + n * 5) * 0.5 + 0.5
    wav2 = np.sin(xs * 0.07 - ys * 0.33 + ph * 1.3 + n * 7) * 0.5 + 0.5
    col = _color_field(rng, (8, 30, 48), (18, 62, 84), (40, 100, 122))
    col *= (0.82 + 0.30 * wav)[..., None]
    hi = np.clip(wav2 - 0.78, 0, 1) * 3.0
    col += np.array([60, 110, 120], dtype=np.float32) * hi[..., None]
    return noise_tile_image(col)

def t_lava(rng, v, frame):
    xs, ys = np.mgrid[0:TH, 0:TW].astype(np.float32)
    ph = frame * 0.8
    n = fbm(TW, TH, rng, 3, 5, 3)
    n2 = fbm(TW, TH, rng, 3, 7, 4)
    flow = np.sin((xs * 0.06 + ys * 0.16 + n * 6 + ph)) * 0.5 + 0.5
    heat = np.clip(flow * 0.6 + n2 * 0.75 - 0.42, 0, 1)
    crust = _color_field(rng, (22, 12, 10), (46, 22, 14), (70, 34, 20))
    hot = np.zeros((TH, TW, 3), dtype=np.float32)
    hot[..., 0] = 255; hot[..., 1] = 80 + 150 * heat; hot[..., 2] = 20 + 90 * np.clip(heat * heat * 2 - 0.3, 0, 1)
    t = np.clip((heat - 0.25) * 2.2, 0, 1)[..., None]
    col = crust * (1 - t) + hot * t
    return noise_tile_image(col)

def t_swamp(rng, v, frame):
    xs, ys = np.mgrid[0:TH, 0:TW].astype(np.float32)
    ph = frame * 1.2
    n = fbm(TW, TH, rng, 3, 5, 3)
    col = _color_field(rng, (16, 26, 18), (34, 48, 30), (58, 66, 40))
    wav = np.sin(xs * 0.08 + ys * 0.2 + ph + n * 6) * 0.5 + 0.5
    col *= (0.85 + 0.22 * wav)[..., None]
    img = noise_tile_image(col)
    def d(dr):
        for _ in range(8):
            x = rng.integers(14, 110); y = rng.integers(14, 50)
            dr.arc([x, y, x + 10, y + 5], 200, 340, fill=(90, 104, 70, 160), width=1)
        for _ in range(6):
            x = rng.integers(14, 110); y = rng.integers(14, 50)
            dr.ellipse([x, y, x + 6, y + 3], fill=(80, 100, 50, 120))
    return _finalize_diamond(_overlay(img, d))

# terrain name -> (variants, frames, painter)
TERRAINS = {
    "grass":   (6, 1, t_grass),
    "dirt":    (4, 1, t_dirt),
    "cobble":  (6, 1, t_cobble),
    "stone":   (6, 1, t_stone),
    "cave":    (5, 1, t_cave),
    "sand":    (5, 1, t_sand),
    "sand_cobble": (5, 1, t_sand_cobble),
    "jungle":  (5, 1, t_jungle),
    "jungle_cobble": (5, 1, t_jungle_cobble),
    "hell":    (5, 1, t_hell),
    "hell_stone": (5, 1, t_hell_stone),
    "snow":    (5, 1, t_snow),
    "snow_stone": (5, 1, t_snow_stone),
    "ice":     (4, 1, t_ice),
    "wood":    (4, 1, t_wood),
    "water":   (2, 4, t_water),
    "lava":    (2, 4, t_lava),
    "swamp":   (2, 4, t_swamp),
}

# transition pairs: (on_terrain, overlay_terrain)
TRANS_PAIRS = [
    ("grass", "dirt"), ("grass", "cobble"), ("grass", "water"), ("dirt", "water"),
    ("dirt", "cobble"), ("dirt", "stone"), ("sand", "sand_cobble"), ("sand", "water"),
    ("jungle", "jungle_cobble"), ("jungle", "water"), ("jungle", "swamp"), ("snow", "snow_stone"),
    ("snow", "ice"), ("snow_stone", "ice"), ("hell", "hell_stone"), ("hell", "lava"),
    ("cave", "dirt"), ("stone", "water"), ("grass", "stone"),
]

def _tile_arrays_for_trans(base_variants, overlay_variants):
    """Return clean RGB arrays of the first frame for each variant."""
    pass

def build_terrains(manifest):
    rng = np.random.default_rng(20261214)
    entries = {}
    arr_cache = {}
    for name, (nv, nf, painter) in TERRAINS.items():
        tiles = []
        for f in range(nf):
            for v in range(nv):
                if nf == 1:
                    im = painter(rng, v)
                else:
                    im = painter(rng, v, f)
                tiles.append(im)
        cols = nv
        rows = nf
        atlas = Image.new("RGBA", (TW * cols, TH * rows), (0, 0, 0, 0))
        for f in range(nf):
            for v in range(nv):
                atlas.alpha_composite(tiles[f * nv + v], (v * TW, f * TH))
        fname = f"terrain_{name}.png"
        save_img(atlas, fname)
        entries[name] = {"file": fname, "variants": nv, "frames": nf, "trans": {}}
        arr_cache[name] = tiles[0]  # first variant, first frame as representative for transitions
        print("terrain", name, atlas.size)
    # transitions
    for a, b in TRANS_PAIRS:
        for (on, ov) in ((a, b), (b, a)):
            av = entries[on]["variants"]; bv = entries[ov]["variants"]
            tiles = []
            for mask in range(16):
                for k in range(3):
                    A = np.array(arr_cache[on].convert("RGBA")).astype(np.float32)
                    B = np.array(arr_cache[ov].convert("RGBA")).astype(np.float32)
                    W, H = TW, TH
                    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
                    p = (xs + 0.5 - W / 2) / (W / 2)
                    q = (ys + 0.5 - H / 2) / (H / 2)
                    infl = {
                        1: p - q,       # NE
                        2: p + q,       # SE
                        4: q - p,       # SW
                        8: -(p + q),    # NW
                    }
                    if mask == 0:
                        out = A.copy()
                    elif mask == 15:
                        out = B.copy()
                    else:
                        sides = [s for s in (1, 2, 4, 8) if mask & s]
                        score = np.zeros((H, W), dtype=np.float32)
                        for s in sides:
                            score += np.clip(infl[s], 0, 1)
                        noise = fbm(W, H, rng, 3, 8, 4) - 0.5
                        thr = 0.52 * (1 + 0.12 * (len(sides) - 1)) + noise * 0.5
                        w = np.clip((score - thr) / 0.10 + 0.5, 0, 1)[..., None]
                        out = A * (1 - w) + B * w
                    out_img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")
                    tiles.append(_finalize_diamond(out_img))
            atlas = Image.new("RGBA", (TW * 16 * 3, TH), (0, 0, 0, 0))
            for i, im in enumerate(tiles):
                atlas.alpha_composite(im, ((i // 3) * TW, 0))  # variant k stacked? need distinct
            # layout: columns = 16 masks * 3 variants -> width 48 tiles; put tile (mask*3+k) at col mask*3+k
            atlas = Image.new("RGBA", (TW * 48, TH), (0, 0, 0, 0))
            for mask in range(16):
                for k in range(3):
                    atlas.alpha_composite(tiles[mask * 3 + k], ((mask * 3 + k) * TW, 0))
            fname = f"trans_{on}__{ov}.png"
            save_img(atlas, fname)
            entries[on]["trans"][ov] = {"file": fname, "variants": 3, "frames": 1}
        print("trans", a, b)
    manifest["terrains"] = entries
    return entries

# ----------------------------------------------------------------------------
# walls: isometric block sprites (width 128, height 64 + H)
# ----------------------------------------------------------------------------
WALL_H = 88

def _wall_tex(style, w, h, rng):
    """A face texture for wall side; returns numpy float RGB (h x w x 3)."""
    if style == "cave":
        n = fbm(w, h, rng, 4, 5, 4)
        low = np.array((34, 28, 24), np.float32); high = np.array((98, 82, 62), np.float32)
        col = low + (high - low) * n[..., None]
        return col
    palettes = {
        "crypt":   ((52, 54, 64), (98, 102, 116), (24, 24, 30)),
        "catacomb": ((54, 44, 34), (100, 82, 60), (24, 18, 12)),
        "tower":   ((44, 44, 42), (86, 84, 76), (18, 18, 16)),
        "desert":  ((112, 88, 58), (176, 144, 96), (60, 44, 26)),
        "hell":    ((36, 20, 18), (82, 44, 34), (12, 6, 6)),
        "ice":     ((86, 130, 164), (176, 216, 236), (40, 70, 100)),
        "moss":    ((42, 54, 36), (86, 100, 66), (18, 26, 14)),
        "town":    ((72, 70, 64), (124, 120, 108), (32, 30, 26)),
        "plaster": ((110, 100, 84), (160, 148, 126), (50, 42, 32)),
    }
    base, hi, mortar = palettes.get(style, palettes["crypt"])
    col = np.zeros((h, w, 3), np.float32)
    col[:] = mortar
    brick_h = 14 if style not in ("ice",) else 22
    brick_w = 28
    for row in range(-1, h // brick_h + 2):
        y0 = row * brick_h
        off = (row % 2) * (brick_w // 2)
        for cx in range(-brick_w, w + brick_w, brick_w):
            x0 = cx + off + rng.integers(-1, 2)
            k = 0.8 + rng.random() * 0.4
            c = tuple(int(max(0, min(255, base[i] * k + (hi[i] - base[i]) * rng.random() * 0.4))) for i in range(3))
            yy0 = max(0, y0 + 1); yy1 = min(h, y0 + brick_h - 1)
            xx0 = max(0, x0 + 1); xx1 = min(w, x0 + brick_w - 1)
            if yy0 < yy1 and xx0 < xx1:
                col[yy0:yy1, xx0:xx1] = c
                col[yy0:min(yy0 + 2, yy1), xx0:xx1] = shade(c, 1.2)
                col[max(yy1 - 2, yy0):yy1, xx0:xx1] = shade(c, 0.72)
    # noise & moss
    n = fbm(w, h, rng, 3, 8, 5)
    col *= (0.85 + 0.3 * n)[..., None]
    if style in ("moss", "crypt", "tower", "catacomb") and rng.random() < 0.6:
        m = fbm(w, h, rng, 2, 4, 3)
        mm = np.clip(m - 0.55, 0, 1) * 2.5
        col = col * (1 - mm[..., None] * 0.8) + np.array((50, 76, 36), np.float32) * (mm[..., None] * 0.8)
    return col

def build_walls(manifest):
    styles = {"cave": "cave", "crypt": "crypt", "catacomb": "catacomb", "tower": "tower", "desert": "desert",
              "hell": "hell", "ice": "ice", "moss": "moss", "town": "town", "plaster": "plaster"}
    rng = np.random.default_rng(777)
    entries = {}
    W = TW; H = WALL_H; IH = TH + H
    for style, top_terrain in styles.items():
        variants = 4
        sheet = Image.new("RGBA", (W * variants, IH), (0, 0, 0, 0))
        for v in range(variants):
            S = 2
            img = Image.new("RGBA", (W * S, IH * S), (0, 0, 0, 0))
            dr = ImageDraw.Draw(img)
            # face images
            face_l = _wall_tex(style, W, H, rng)
            face_r = _wall_tex(style, W, H, rng)
            # we draw faces in pixel space at S resolution: sample each pixel along parallelogram
            arr = np.zeros((IH, W, 4), dtype=np.float32)
            ys, xs = np.mgrid[0:IH, 0:W].astype(np.float32)
            # left face: quad (0,32)-(64,64)-(64,64+H)-(0,32+H)  (top edge slopes down-right)
            # right face: quad (64,64)-(128,32)-(128,32+H)-(64,64+H) (top edge slopes up-right)
            # For pixel (x,y): left face if x < 64 and y between (32 + x/2) and (32 + x/2 + H)
            yl_top = 32 + xs / 2.0
            yr_top = 64 - (xs - 64) * 0.5
            top_y = np.where(xs < 64, yl_top, yr_top)
            side = (ys >= top_y) & (ys < top_y + H) & (np.abs(xs - 64) <= 64)
            # sample face texture: u along horizontal (for left face x*? ), v = vertical depth
            u_l = xs / 64.0
            v_l = (ys - yl_top)
            u_r = (xs - 64) / 64.0
            v_r = (ys - yr_top)
            ui = np.clip((np.where(xs < 64, u_l, u_r) * (W - 1)).astype(int), 0, W - 1)
            vi = np.clip((np.where(xs < 64, v_l, v_r)).astype(int), 0, H - 1)
            fl = face_l[vi, ui]; fr = face_r[vi, ui]
            # lighting: left face brighter
            fl = fl * 0.95; fr = fr * 0.62
            face = np.where((xs < 64)[..., None], fl, fr)
            # darken at bottom and top edge highlight
            depth = np.where(xs < 64, v_l, v_r) / H
            face *= (1.0 - 0.25 * depth)[..., None]
            mask = side
            arr[mask, :3] = face[mask]
            arr[mask, 3] = 255
            # top face: diamond shifted up by H: center (64, 32), so top at y=0; rows 0..64
            top = arr[:TH + 1, :, :].copy()
            top_tex = np.array(arr_cache_top(top_terrain, rng).convert("RGBA")).astype(np.float32)[:, :, :3]
            m = diamond_mask(W, TH)
            arr[:TH, :, :3] = np.where(m[..., None], top_tex, arr[:TH, :, :3])
            arr[:TH, :, 3] = np.where(m, 255, arr[:TH, :, 3])
            # edge line along top face lower edges
            # line from (0,32) to (64,64) to (128,32)
            for t_ in np.linspace(0, 1, 200):
                x = int(64 * t_); y = int(32 + 32 * t_)
                if 0 <= y < IH: arr[y, x, :3] = np.clip(arr[y, x, :3] * 1.45 + 12, 0, 255); arr[y, x, 3] = 255
                x2 = 128 - x
                if 0 <= y < IH: arr[y, min(W - 1, x2), :3] = np.clip(arr[y, min(W - 1, x2), :3] * 1.25 + 8, 0, 255); arr[y, min(W - 1, x2), 3] = 255
            # top outer outline (top edges)
            for t_ in np.linspace(0, 1, 200):
                x1 = int(64 * t_); y1 = int(32 * t_)
                arr[max(0, y1 - 1), x1, :3] = np.clip(arr[max(0, y1 - 1), x1, :3] * 0.6, 0, 255); arr[max(0, y1 - 1), x1, 3] = 255
                x2 = 128 - x1
                arr[max(0, y1 - 1), min(W - 1, x2), :3] = np.clip(arr[max(0, y1 - 1), min(W - 1, x2), :3] * 0.6, 0, 255); arr[max(0, y1 - 1), min(W - 1, x2), 3] = 255
            # vertical corner edge
            arr[32:32 + H, 64, :3] *= 0.6
            # random cracks / highlights in faces
            if style == "hell":
                for _ in range(2):
                    x = int(rng.integers(10, 118)); y = int(rng.integers(70, IH - 20))
                    pts = [(x, y)]
                    for _i in range(3):
                        x = max(2, min(125, x + int(rng.integers(-14, 15)))); y = max(66, min(IH - 2, y + int(rng.integers(-10, 11))))
                        pts.append((x, y))
                    for i in range(len(pts) - 1):
                        for tt in np.linspace(0, 1, 12):
                            px = int(pts[i][0] + (pts[i + 1][0] - pts[i][0]) * tt); py = int(pts[i][1] + (pts[i + 1][1] - pts[i][1]) * tt)
                            if arr[py, px, 3] > 0:
                                arr[py, px, :3] = (255, int(rng.integers(80, 160)), 30)
            out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
            sheet.alpha_composite(out, (v * W, 0))
        fname = f"wall_{style}.png"
        save_img(sheet, fname)
        entries[style] = {"file": fname, "variants": variants, "h": WALL_H, "w": TW, "frame_h": IH}
        print("wall", style, sheet.size)
    manifest["walls"] = entries
    return entries

_TOP_CACHE = {}
def arr_cache_top(terrain, rng):
    # generate a quick top texture using the terrain painter (one variant)
    if terrain in _TOP_CACHE:
        return _TOP_CACHE[terrain]
    if terrain in TERRAINS:
        nv, nf, painter = TERRAINS[terrain]
        im = painter(rng, 0)
    else:
        im = t_stone(rng, 0)
    _TOP_CACHE[terrain] = im
    return im

def main():
    m = load_manifest()
    build_terrains(m)
    build_walls(m)
    save_manifest(m)
    # preview composite
    make_preview(m)

def make_preview(m):
    # composite a 4x4 grid of each terrain for visual review
    names = list(TERRAINS.keys())
    cols = 6; rows = (len(names) + cols - 1) // cols
    W, H = 200 * cols, 130 * rows
    canvas = Image.new("RGBA", (W, H), (18, 18, 22, 255))
    for i, name in enumerate(names):
        tex = Image.open(os.path.join(GEN, m["terrains"][name]["file"]))
        for k in range(3):
            tx = (i % cols) * 200 + 20 + k * 42; ty = (i // cols) * 130 + 12 + k * 22
            tile = tex.crop((0, 0, TW, TH))
            canvas.alpha_composite(tile, (tx, ty))
    canvas.save(os.path.join(ROOT, "shots", "preview_terrain.png"))

if __name__ == "__main__":
    main()
