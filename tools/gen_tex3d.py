"""Procedural seamless PBR textures (albedo/normal/emission) + foliage cards +
particle sprites for the 3D renderer. Everything is synthesized from code."""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from art_common import ROOT, GEN

OUT = os.path.join(ROOT, "assets", "gen3d", "tex")
os.makedirs(OUT, exist_ok=True)
N = 512

# ----------------------------------------------------------------------------
def pn(seed, beta=2.2, band=None, ax=1.0, ay=1.0):
    """Periodic 1/f noise (zero mean, unit std), optionally anisotropic."""
    rng = np.random.default_rng(seed)
    white = rng.standard_normal((N, N))
    F = np.fft.fft2(white)
    fy = np.fft.fftfreq(N)[:, None] * N * ay
    fx = np.fft.fftfreq(N)[None, :] * N * ax
    f = np.sqrt(fx * fx + fy * fy)
    filt = np.zeros_like(f)
    m = f > 0
    filt[m] = 1.0 / (f[m] ** beta)
    if band is not None:
        filt[(f < band[0]) | (f > band[1])] = 0
    out = np.fft.ifft2(F * filt).real
    out = (out - out.mean()) / (out.std() + 1e-9)
    return out.astype(np.float32)

def n01(a):
    return (a - a.min()) / (a.max() - a.min() + 1e-9)

def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0 + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)

def normal_map(h, strength=3.0):
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5
    k = strength * N / 64.0
    nx = -dx * k
    ny = dy * k
    nz = np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / l, ny / l, nz / l], -1)
    return np.clip((n * 0.5 + 0.5) * 255, 0, 255).astype(np.uint8)

def save_png(arr, name):
    if arr.dtype != np.uint8:
        arr = np.clip(arr, 0, 255).astype(np.uint8)
    Image.fromarray(arr, "RGB" if arr.shape[2] == 3 else "RGBA").save(os.path.join(OUT, name), optimize=True)

def save_tex(name, rgb, height, normal_strength=3.0, emit=None):
    save_png(np.clip(rgb, 0, 255).astype(np.uint8), name + "_albedo.png")
    save_png(normal_map(n01(height), normal_strength), name + "_normal.png")
    if emit is not None:
        save_png(np.clip(emit, 0, 255).astype(np.uint8), name + "_emit.png")
    print("tex", name)

def col(c):
    return np.array(c, np.float32)[None, None, :]

def voronoi(count, seed, jitter=0.85):
    rng = np.random.default_rng(seed)
    g = int(math.ceil(math.sqrt(count)))
    pts = []
    for gy in range(g):
        for gx in range(g):
            pts.append(((gx + 0.5 + (rng.random() - 0.5) * jitter) / g, (gy + 0.5 + (rng.random() - 0.5) * jitter) / g))
    ys, xs = np.mgrid[0:N, 0:N]
    u = (xs + 0.5) / N; v = (ys + 0.5) / N
    best = np.full((N, N), 9.0, np.float32); second = np.full((N, N), 9.0, np.float32)
    cell = np.zeros((N, N), np.int32)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(u - px); dx = np.minimum(dx, 1 - dx)
        dy = np.abs(v - py); dy = np.minimum(dy, 1 - dy)
        d = np.sqrt(dx * dx + dy * dy)
        closer = d < best
        second = np.where(closer, best, np.minimum(second, d))
        best = np.where(closer, d, best)
        cell = np.where(closer, i, cell)
    return best, second, second - best, cell, len(pts), rng

def stone_field(seed, count, base_c, mortar_c, vary=0.28, gap=0.028, moss=0.0, moss_c=(52, 74, 36),
                crack=0.35, jitter=0.85, tint2=None, gap_px=None):
    best, second, edge, cell, ncell, rng = voronoi(count, seed, jitter)
    hp = rng.random(ncell).astype(np.float32)
    hp2 = rng.random(ncell).astype(np.float32)
    ch = hp[cell]; ch2 = hp2[cell]
    g = gap if gap_px is None else gap_px / N
    mask = smoothstep(0, g, edge)                     # 0 mortar .. 1 stone
    bevel = np.clip(edge / (g * 2.4), 0, 1) ** 0.6
    fine = pn(seed + 1, 1.2); med = pn(seed + 2, 1.9); big = pn(seed + 3, 2.6)
    h = bevel * (0.85 + 0.06 * med) + fine * 0.05 + med * 0.05
    # cracks inside stones
    cr = np.clip(pn(seed + 4, 1.3, band=(10, 40)) - 1.35, 0, 1) * 2.2 * (0.4 + 0.6 * ch2)
    cr = smoothstep(0.0, 0.5, cr) * smoothstep(0.02, 0.08, edge)
    h -= cr * 0.18 * crack
    base = col(base_c)
    if tint2 is not None:
        t2 = col(tint2)
        cc = base * (1 - ch2[..., None]) + t2 * ch2[..., None]
    else:
        cc = base
    cc = cc * (0.72 + 0.56 * ch[..., None]) + col((255, 255, 255)) * 0.0
    cc = cc + med[..., None] * (vary * 26.0) + fine[..., None] * 7.0 + big[..., None] * 8.0
    cc = cc * (1 - cr[..., None] * 0.55 * crack)
    # moss in joints / patches
    if moss > 0:
        mm = (1 - smoothstep(0.0, g * 2.2, edge)) * np.clip(pn(seed + 5, 2.0) * 0.9 + 0.6, 0, 1)
        mm = np.clip(mm * moss * 2.2, 0, 1)
        cc = cc * (1 - mm[..., None]) + col(moss_c) * (0.85 + 0.3 * n01(fine)[..., None]) * mm[..., None]
    mc = col(mortar_c) * (0.85 + 0.3 * n01(med)[..., None]) * np.ones_like(cc)
    out = cc * mask[..., None] + mc * (1 - mask[..., None])
    h = h * mask + (1 - mask) * 0.0
    return out, h, mask, edge, fine, med

def brick_field(seed, base_c, mortar_c, bw=128, bh=32, vary=0.22, moss=0.0, glow_cracks=0.0, chips=1.0, ice=0.0):
    ys, xs = np.mgrid[0:N, 0:N].astype(np.float32)
    rows = N // bh; cols = N // bw
    row = (ys // bh).astype(np.int32)
    xoff = ((row % 2) * (bw / 2)).astype(np.float32)
    bx = (xs + xoff) / bw
    col_i = np.floor(bx).astype(np.int32) % cols
    lx = (bx - np.floor(bx)) * bw
    ly = ys - row * bh
    rng = np.random.default_rng(seed)
    htab = rng.random(rows * cols).astype(np.float32).reshape(rows, cols)
    htab2 = rng.random(rows * cols).astype(np.float32).reshape(rows, cols)
    ch = htab[row % rows, col_i]; ch2 = htab2[row % rows, col_i]
    dx = np.minimum(lx, bw - lx); dy = np.minimum(ly, bh - ly)
    edge = np.minimum(dx, dy).astype(np.float32)
    mask = smoothstep(0.8, 4.5, edge)
    bevel = np.clip(edge / 9.0, 0, 1) ** 0.5
    fine = pn(seed + 1, 1.1); med = pn(seed + 2, 1.9); big = pn(seed + 3, 2.6)
    # chipped edges
    chip = np.clip(pn(seed + 7, 1.4, band=(10, 60)) - 0.6, 0, 1) * (1 - bevel) * 1.4 * chips
    mask = np.clip(mask - chip, 0, 1)
    h = (bevel * (0.86 + 0.08 * ch) + fine * 0.06 + med * 0.08) * mask
    cc = col(base_c) * (0.68 + 0.64 * ch[..., None]) + med[..., None] * (vary * 26.0) + fine[..., None] * 10.0
    cc = cc * (0.9 + 0.2 * big[..., None])
    # vertical water stains
    stain = n01(pn(seed + 8, 1.7, ax=3.0, ay=0.6))[..., None]
    cc = cc * (0.85 + 0.25 * stain)
    if moss > 0:
        mm = np.clip((med * 0.7 + 0.5) * moss * 2.0, 0, 1) * (1 - bevel * 0.55)
        cc = cc * (1 - mm[..., None]) + col((46, 68, 34)) * (0.8 + 0.5 * n01(fine)[..., None]) * mm[..., None]
    mc = col(mortar_c) * (0.7 + 0.5 * n01(fine)[..., None])
    out = cc * mask[..., None] + mc * (1 - mask[..., None])
    emit = None
    if glow_cracks > 0:
        cr = np.clip(pn(seed + 9, 1.3, band=(8, 36)) - 1.25, 0, 1) * 3.0
        cr = smoothstep(0, 0.6, cr) * smoothstep(0.01, 0.12, edge)
        heat = smoothstep(0.0, 0.55, cr)
        out = out * (1 - heat[..., None] * 0.7) + col((60, 16, 8)) * heat[..., None] * 0.7
        emit = np.zeros_like(out)
        emit[..., 0] = heat * 255
        emit[..., 1] = heat * (70 + 90 * (1 - heat))
        emit[..., 2] = heat * 24
        emit = emit * (0.7 + 0.5 * n01(med)[..., None])
    if ice > 0:
        frost = smoothstep(0.5, 0.9, n01(pn(seed + 10, 1.6, ax=1.5, ay=1.0)))
        out = out * (1 - frost[..., None] * ice * 0.5) + col((200, 222, 240)) * frost[..., None] * ice * 0.5
    return out, h, mask

# ----------------------------------------------------------------------------
# ground textures
# ----------------------------------------------------------------------------
def strokes_layer(count, seed, length=(3, 8), angle=None, colors=((40, 60, 30), (90, 110, 55)), width=1, ss=2):
    img = Image.new("RGBA", (N * ss, N * ss), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    rng = random.Random(seed)
    for _ in range(count):
        x = rng.uniform(0, N); y = rng.uniform(0, N)
        ln = rng.uniform(*length)
        ang = rng.uniform(*angle) if angle else rng.uniform(0, math.tau)
        ex = x + math.cos(ang) * ln; ey = y + math.sin(ang) * ln
        c = rng.choice(colors)
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -20 < x + ox < N + 20 and -20 < y + oy < N + 20:
                    dr.line([((x + ox) * ss, (y + oy) * ss), ((ex + ox) * ss, (ey + oy) * ss)], fill=c + (rng.randint(120, 220),), width=max(1, int(width * ss)))
    return img.resize((N, N), Image.LANCZOS)

def blend_layer(rgb, layer, strength=1.0):
    arr = np.array(layer).astype(np.float32)
    a = arr[..., 3:4] / 255.0 * strength
    return rgb * (1 - a) + arr[..., :3] * a

def tex_grass():
    a = pn(1, 2.5); b = pn(2, 1.7); c = pn(3, 1.0)
    t = n01(a * 0.7 + b * 0.4)
    dark = col((32, 46, 24)); mid = col((58, 76, 34)); light = col((96, 108, 52))
    rgb = dark + (mid - dark) * np.clip(t * 2, 0, 1)[..., None]
    rgb = rgb + (light - rgb) * np.clip(t * 2 - 1, 0, 1)[..., None]
    rgb = rgb + (c * 6)[..., None] + (b * 7)[..., None]
    layer = strokes_layer(9000, 11, (4, 10), (-1.75, -1.25), ((72, 94, 42), (102, 116, 58), (34, 48, 26), (120, 130, 70)))
    rgb = blend_layer(rgb, layer, 0.55)
    # tiny flowers
    rng = random.Random(5)
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    dr = ImageDraw.Draw(img)
    for _ in range(40):
        x = rng.uniform(0, N); y = rng.uniform(0, N)
        cc = rng.choice([(226, 220, 190), (206, 184, 96), (140, 150, 210), (190, 110, 110)])
        dr.ellipse([x - 1.5, y - 1.5, x + 1.5, y + 1.5], fill=cc + (220,))
    rgb = np.array(img.convert("RGB")).astype(np.float32)
    h = 0.5 * n01(c) + 0.3 * n01(b) + 0.2 * np.array(layer)[..., 3] / 255.0
    save_tex("grass", rgb, h, 2.0)

def tex_dirt():
    a = pn(21, 2.3); b = pn(22, 1.8); c = pn(23, 1.0, band=(16, 80))
    t = n01(a * 0.8 + b * 0.5)
    rgb = col((48, 36, 26)) + (col((84, 64, 44)) - col((48, 36, 26))) * t[..., None]
    rgb = rgb + col((112, 92, 66)) * np.clip(t * 2 - 1.2, 0, 1)[..., None] * 0.8
    rgb = rgb + (b * 8)[..., None] + (c * 7)[..., None]
    # pebbles
    best, second, edge, cell, nc, rng = voronoi(28, 31)
    peb = np.clip(edge / 0.012, 0, 1) * (rng.random(nc)[cell] > 0.55)
    peb = smoothstep(0, 0.6, peb)
    pcol = col((126, 112, 92)) * (0.7 + 0.6 * rng.random(nc)[cell][..., None])
    rgb = rgb * (1 - peb[..., None] * 0.8) + pcol * peb[..., None] * 0.8
    # dark cracks
    cr = smoothstep(0.5, 1.2, pn(24, 1.4, band=(6, 30)))
    rgb = rgb * (1 - cr[..., None] * 0.45)
    h = n01(a) * 0.4 + n01(b) * 0.3 + n01(c) * 0.3 + peb * 0.4 - cr * 0.2
    save_tex("dirt", rgb, h, 2.4)

def tex_path():
    a = pn(41, 2.2); b = pn(42, 1.7); c = pn(43, 0.9, band=(20, 90))
    t = n01(a * 0.7 + b * 0.5)
    rgb = col((72, 58, 42)) + (col((112, 92, 68)) - col((72, 58, 42))) * t[..., None]
    rgb = rgb + (b * 7)[..., None] + (c * 9)[..., None]
    # gravel
    rng = np.random.default_rng(44)
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    dr = ImageDraw.Draw(img)
    rr = random.Random(45)
    for _ in range(900):
        x = rr.uniform(0, N); y = rr.uniform(0, N); r = rr.uniform(1.2, 4.2)
        base = rr.randint(80, 150)
        cc = (base, base - 8, base - 20)
        for ox, oy in ((0, 0), (N, 0), (-N, 0), (0, N), (0, -N), (N, N), (-N, -N), (N, -N), (-N, N)):
            if r < x + ox < N - r and r < y + oy < N - r:
                dr.ellipse([x + ox - r, y + oy - r * 0.8, x + ox + r, y + oy + r * 0.8], fill=cc + (210,))
                dr.arc([x + ox - r, y + oy - r * 0.8, x + ox + r, y + oy + r * 0.8], 200, 320, fill=(190, 180, 160, 190), width=1)
    rgb = np.array(img.convert("RGB")).astype(np.float32)
    h = n01(a) * 0.4 + n01(b) * 0.35 + n01(c) * 0.25
    save_tex("path", rgb, h, 2.6)

def tex_cobble():
    rgb, h, mask, edge, fine, med = stone_field(51, 64, (112, 104, 92), (26, 22, 20), vary=0.24, gap=0.055, moss=0.4,
                                               moss_c=(48, 68, 36), crack=0.15, tint2=(92, 88, 82), gap_px=7)
    # stronger dome for cobbles
    h = h + np.clip(edge / 0.12, 0, 1) ** 0.7 * 0.5
    save_tex("cobble", rgb, h, 4.5)

def tex_sand():
    ys, xs = np.mgrid[0:N, 0:N].astype(np.float32)
    warp = pn(61, 2.4) * 5.0
    rip = np.sin((xs / N * 34.0 + warp) * math.tau / 6.0) * 0.5 + 0.5
    a = pn(62, 2.6); b = pn(63, 1.6); c = pn(64, 0.9, band=(60, 200))
    t = n01(a * 0.6 + b * 0.4)
    rgb = col((142, 118, 78)) + (col((190, 160, 108)) - col((142, 118, 78))) * t[..., None]
    rgb = rgb * (0.9 + 0.16 * rip[..., None]) + (c * 8)[..., None] + (b * 6)[..., None]
    h = n01(a) * 0.25 + rip * 0.5 + n01(c) * 0.25
    save_tex("sand", rgb, h, 2.6)

def tex_snow():
    a = pn(71, 2.8); b = pn(72, 2.0); c = pn(73, 1.0, band=(40, 200))
    t = n01(a * 0.6 + b * 0.5)
    rgb = col((168, 184, 204)) + (col((232, 240, 250)) - col((168, 184, 204))) * t[..., None]
    rgb = rgb + (c * 4)[..., None]
    # sparkles
    sp = (np.random.default_rng(74).random((N, N)) > 0.9985).astype(np.float32)
    rgb = rgb + sp[..., None] * 70.0
    h = n01(a) * 0.55 + n01(b) * 0.3 + n01(c) * 0.15 + sp * 0.15
    save_tex("snow", rgb, h, 2.2)

def tex_stone_floor():
    rgb, h, mask, edge, fine, med = stone_field(81, 16, (86, 90, 104), (26, 26, 32), vary=0.22, gap=0.02, moss=0.55,
                                               moss_c=(44, 64, 38), crack=0.55, tint2=(74, 82, 82), gap_px=5)
    # slab cracks
    cr = smoothstep(0.5, 1.3, pn(85, 1.4, band=(6, 26)))
    rgb = rgb * (1 - cr[..., None] * 0.35)
    h = h - cr * 0.12
    save_tex("stone_floor", rgb, h, 4.2)

def tex_cave_floor():
    a = pn(91, 2.3); b = pn(92, 1.5); c = pn(93, 0.95, band=(20, 90))
    t = n01(a * 0.7 + b * 0.5)
    rgb = col((41, 34, 27)) + (col((82, 68, 50)) - col((41, 34, 27))) * t[..., None]
    rgb = rgb + (b * 8)[..., None] + (c * 8)[..., None]
    best, second, edge, cell, nc, rng = voronoi(20, 94)
    hill = np.clip(edge / 0.12, 0, 1) * (rng.random(nc)[cell] > 0.45)
    rgb = rgb * (1 - hill[..., None] * 0.3) + col((98, 84, 64)) * hill[..., None] * 0.3
    h = n01(a) * 0.4 + n01(b) * 0.35 + n01(c) * 0.25 + hill * 0.5
    save_tex("cave_floor", rgb, h, 3.4)

def tex_hell_floor():
    a = pn(101, 2.4); b = pn(102, 1.7); c = pn(103, 1.0, band=(14, 70))
    t = n01(a * 0.6 + b * 0.5)
    rgb = col((24, 18, 17)) + (col((62, 42, 34)) - col((24, 18, 17))) * t[..., None]
    rgb = rgb + (b * 7)[..., None]
    # lava cracks network
    best, second, edge, cell, nc, rng = voronoi(30, 104, 0.9)
    cr = 1 - smoothstep(0.006, 0.02, edge)                  # thin lines
    cr = cr * smoothstep(-0.1, 0.5, pn(105, 2.0))
    glow = cr * (0.6 + 0.4 * n01(pn(106, 1.5)))
    rgb = rgb * (1 - cr[..., None] * 0.6) + col((50, 14, 8)) * cr[..., None] * 0.6
    emit = np.zeros_like(rgb)
    emit[..., 0] = glow * 255; emit[..., 1] = glow * (90 + 80 * n01(pn(107, 1.2))); emit[..., 2] = glow * 30
    h = n01(a) * 0.45 + n01(b) * 0.35 + n01(c) * 0.2 - cr * 0.25
    save_tex("hell_floor", rgb, h, 3.6, emit=emit)

def tex_ice_floor():
    a = pn(111, 2.5); b = pn(112, 1.8); c = pn(113, 1.0, band=(10, 60))
    t = n01(a * 0.7 + b * 0.4)
    rgb = col((60, 96, 128)) + (col((150, 190, 216)) - col((60, 96, 128))) * t[..., None]
    cr = smoothstep(0.55, 1.2, pn(114, 1.3, band=(8, 34)))
    rgb = rgb + cr[..., None] * col((120, 150, 170)) * 0.6
    snow = smoothstep(0.5, 1.1, pn(115, 2.0))
    rgb = rgb * (1 - snow[..., None] * 0.4) + col((220, 232, 242)) * snow[..., None] * 0.4
    h = n01(a) * 0.4 + n01(b) * 0.3 + n01(c) * 0.3 + cr * 0.15
    save_tex("ice_floor", rgb, h, 2.6)

# ----------------------------------------------------------------------------
# walls
# ----------------------------------------------------------------------------
def tex_walls():
    rgb, h, mask = brick_field(201, (80, 84, 98), (22, 22, 28), moss=0.42, vary=0.22)
    save_tex("brick_crypt", rgb, h, 5.0)
    rgb, h, mask = brick_field(202, (74, 62, 48), (20, 15, 11), moss=0.75, vary=0.22, chips=1.4)
    save_tex("brick_moss", rgb, h, 5.0)
    rgb, h, mask = brick_field(203, (58, 56, 52), (14, 14, 14), moss=0.15, vary=0.26, chips=1.2)
    save_tex("brick_tower", rgb, h, 5.2)
    rgb, h, mask = brick_field(204, (62, 34, 28), (12, 8, 8), moss=0.0, vary=0.3, glow_cracks=1.0, chips=1.5)
    save_tex("brick_hell", rgb, h, 5.0, emit=None)
    rgb, h, mask = brick_field(205, (128, 104, 72), (60, 44, 26), moss=0.0, vary=0.24, chips=1.0)
    save_tex("brick_desert", rgb, h, 4.6)
    rgb, h, mask = brick_field(206, (110, 150, 186), (50, 84, 116), moss=0.0, vary=0.3, chips=1.2, ice=0.8)
    save_tex("brick_ice", rgb, h, 5.0)
    # hell emission separately (recompute cracks)
    rgb, h, mask = brick_field(204, (62, 34, 28), (12, 8, 8), moss=0.0, vary=0.3, glow_cracks=1.0, chips=1.5)
    emit = np.zeros_like(rgb)
    cr = np.clip(pn(207, 1.3, band=(8, 36)) - 1.1, 0, 1) * 3.2
    cr = smoothstep(0, 0.6, cr)
    emit[..., 0] = cr * 255; emit[..., 1] = cr * 110; emit[..., 2] = cr * 30
    save_png(np.clip(emit, 0, 255).astype(np.uint8), "brick_hell_emit.png")
    # cave rock wall
    a = pn(211, 2.2, ax=0.6, ay=1.3); b = pn(212, 1.5); c = pn(213, 1.0, band=(10, 60))
    t = n01(a * 0.7 + b * 0.5)
    rgb = col((36, 30, 24)) + (col((92, 78, 60)) - col((36, 30, 24))) * t[..., None]
    rgb = rgb + (b * 9)[..., None] + (c * 6)[..., None]
    ridge = np.clip(1 - np.abs(pn(214, 2.0, ax=0.7, ay=1.4)) * 0.8, 0, 1)
    rgb = rgb * (0.7 + 0.5 * ridge[..., None])
    cr = smoothstep(0.55, 1.2, pn(215, 1.4, band=(8, 30)))
    rgb = rgb * (1 - cr[..., None] * 0.5)
    h = ridge * 0.6 + n01(b) * 0.3 + n01(c) * 0.1 - cr * 0.25
    save_tex("brick_cave", rgb, h, 5.5)

# ----------------------------------------------------------------------------
# misc surface textures
# ----------------------------------------------------------------------------
def tex_misc():
    # wood planks
    ys, xs = np.mgrid[0:N, 0:N].astype(np.float32)
    planks = 6; pw = N / planks
    pi = (xs // pw).astype(np.int32) % planks
    lx = xs - np.floor(xs / pw) * pw
    seam = np.minimum(lx, pw - lx)
    pmask = smoothstep(1.0, 4.0, seam)
    a = pn(301, 2.0, ax=4.0, ay=0.45); b = pn(302, 1.2, ax=3.0, ay=0.3); c = pn(303, 2.2)
    rng = np.random.default_rng(304)
    tab = rng.random(planks)[pi]
    rgb = col((64, 44, 26)) * (0.7 + 0.6 * tab[..., None]) + (a * 12)[..., None] + col((120, 92, 58)) * (b[..., None] * 0.12 + 0.12)
    rgb = rgb * (0.82 + 0.36 * n01(b)[..., None])
    rgb = rgb * pmask[..., None] + col((16, 11, 8)) * (1 - pmask[..., None])
    h = pmask * (0.9 + 0.06 * a) - (1 - pmask) * 0.4 + b * 0.04
    save_tex("wood", rgb, h, 5.0)
    # bark
    a = pn(311, 2.0, ax=3.2, ay=0.35); b = pn(312, 1.4, ax=4.0, ay=0.5); c = pn(313, 2.4)
    ridge = np.clip(1 - np.abs(a) * 0.8, 0, 1)
    ridge = ridge ** 2.2
    rgb = col((34, 26, 20)) + (col((104, 84, 62)) - col((34, 26, 20))) * ridge[..., None]
    rgb = rgb + (b * 7)[..., None] + (c * 8)[..., None]
    h = ridge * 0.8 + n01(b) * 0.2
    save_tex("bark", rgb, h, 5.5)
    # rock
    a = pn(321, 2.3); b = pn(322, 1.5); c = pn(323, 1.0, band=(10, 60))
    rid = np.clip(1 - np.abs(a * 0.7 + b * 0.4) * 0.8, 0, 1)
    t = n01(a * 0.6 + b * 0.5)
    rgb = col((72, 72, 72)) + (col((150, 148, 142)) - col((72, 72, 72))) * (t * 0.7 + rid * 0.3)[..., None]
    rgb = rgb + (b * 10)[..., None] + (c * 6)[..., None]
    cr = smoothstep(0.6, 1.3, pn(324, 1.5, band=(8, 30)))
    rgb = rgb * (1 - cr[..., None] * 0.45)
    h = rid * 0.6 + n01(b) * 0.25 + n01(c) * 0.15 - cr * 0.3
    save_tex("rock", rgb, h, 6.0)
    # sandstone bricks
    rgb, h, mask = brick_field(331, (150, 122, 84), (82, 62, 40), bw=128, bh=48 if False else 64, moss=0.0, vary=0.18, chips=1.3)
    save_tex("brick_sand", rgb, h, 4.6)

def tex_materials_gray():
    def gray_tex(name, lum, height, normal_s=2.0, tint=(1, 1, 1)):
        rgb = np.stack([lum * tint[0], lum * tint[1], lum * tint[2]], -1) * 255
        save_tex(name, rgb, height, normal_s)
    # metal brushed / dents
    a = pn(401, 1.8, ax=0.3, ay=5.0); b = pn(402, 2.0); c = pn(403, 1.3, band=(20, 80))
    lum = 0.62 + 0.10 * n01(b) + 0.08 * a + 0.05 * c
    lum *= 1 - smoothstep(0.7, 1.4, pn(404, 1.5, band=(6, 28))) * 0.35
    gray_tex("mat_metal", n01(lum) * 0.5 + 0.42, n01(a) * 0.3 + n01(b) * 0.7, 1.6)
    # chainmail rings
    ys, xs = np.mgrid[0:N, 0:N].astype(np.float32)
    cell = 16.0
    u = (xs % cell) / cell - 0.5
    v = (ys % cell) / cell - 0.5
    u2 = ((xs + cell * 0.5) % cell) / cell - 0.5
    v2 = ((ys + cell * 0.5) % cell) / cell - 0.5
    d1 = np.sqrt(u * u + v * v); d2 = np.sqrt(u2 * u2 + v2 * v2)
    ring = np.clip(1 - np.abs(d1 - 0.34) / 0.11, 0, 1) + np.clip(1 - np.abs(d2 - 0.34) / 0.11, 0, 1)
    ring = np.clip(ring, 0, 1)
    lum = 0.22 + 0.6 * ring
    gray_tex("mat_chain", lum, ring, 4.0)
    # scale armor
    cols = 10; rows = 10; sw = N / cols; sh = N / rows
    row = (ys // sh).astype(np.int32)
    xo = ((row % 2) * sw * 0.5)
    bx = ((xs + xo) % sw) / sw - 0.5
    by = (ys % sh) / sh
    d = np.sqrt(bx * bx * 2.2 + (by - 0.15) ** 2 * 3.0)
    sc = np.clip(1 - d * 1.5, 0, 1) ** 0.6
    lum = 0.25 + 0.6 * sc
    gray_tex("mat_scale", lum, sc, 4.5)
    # leather
    a = pn(411, 1.9); b = pn(412, 1.1, band=(20, 90)); best, second, edge, cell, nc, rng = voronoi(90, 413, 1.0)
    grain = np.clip(edge / 0.02, 0, 1)
    lum = 0.5 + 0.1 * n01(a) + 0.1 * n01(grain) + 0.04 * b
    lum *= 1 - smoothstep(0.6, 1.3, pn(414, 1.6, band=(5, 24))) * 0.3
    gray_tex("mat_leather", lum, n01(grain) * 0.6 + n01(a) * 0.4, 2.6)
    # cloth weave
    weave = (np.sin(xs / N * math.tau * 32) * 0.5 + 0.5) * (np.sin(ys / N * math.tau * 32) * 0.5 + 0.5)
    a = pn(421, 2.2); b = pn(422, 1.4, band=(20, 80))
    lum = 0.62 + 0.16 * (weave - 0.25) + 0.06 * a + 0.04 * b
    gray_tex("mat_cloth", lum, weave * 0.5 + n01(a) * 0.3 + n01(b) * 0.2, 2.2)
    # skin
    a = pn(431, 2.0); b = pn(432, 1.2, band=(10, 60)); c = pn(433, 2.6)
    lum = 0.72 + 0.07 * a + 0.04 * b + 0.04 * c
    gray_tex("mat_skin", lum, n01(a) * 0.5 + n01(b) * 0.3 + n01(c) * 0.2, 1.2)
    # bone
    a = pn(441, 2.2); b = pn(442, 1.4, band=(8, 50)); c = pn(443, 1.0, band=(40, 160))
    lum = 0.74 + 0.08 * n01(a) + 0.05 * b + 0.04 * c
    lum *= 1 - smoothstep(0.7, 1.4, pn(444, 1.5, band=(6, 26))) * 0.35
    gray_tex("mat_bone", lum, n01(a) * 0.4 + n01(c) * 0.3 + n01(b) * 0.3, 1.8)
    # rust / rough iron
    a = pn(451, 1.9); b = pn(452, 1.1, band=(15, 80)); c = pn(453, 2.4)
    lum = 0.42 + 0.12 * n01(a) + 0.08 * n01(b) + 0.14 * np.clip(pn(454, 2.0), -1, 1)
    gray_tex("mat_rust", np.clip(lum, 0.2, 0.8), n01(a) * 0.5 + n01(b) * 0.3 + n01(c) * 0.2, 3.2)
    # gold / polished metal
    a = pn(461, 2.1); b = pn(462, 1.2, band=(10, 60))
    lum = 0.72 + 0.08 * a + 0.05 * b
    gray_tex("mat_gold", lum, n01(a) * 0.5 + n01(b) * 0.5, 1.4)
    # ground path snow / mud variations skipped
    # water normal (waves)
    ys, xs = np.mgrid[0:N, 0:N].astype(np.float32)
    w = pn(471, 2.2) * 0.6 + pn(472, 1.7, ax=2.5, ay=0.6) * 0.4
    w2 = np.sin((xs / N * 10 + w * 3.0) * math.tau) * 0.15
    h = n01(w) * 0.7 + w2
    save_png(normal_map(n01(h), 3.0), "water_normal.png")
    print("tex water_normal")

# ----------------------------------------------------------------------------
# foliage cards & particle sprites
# ----------------------------------------------------------------------------
def leaf_shape(dr, cx, cy, ln, wd, ang, col, hi, dark):
    # pointed leaf: ellipse composed of two arcs
    pts = []
    for t in np.linspace(0, 1, 7):
        w = math.sin(t * math.pi) * wd
        x = cx + math.cos(ang) * ln * t - math.sin(ang) * w
        y = cy + math.sin(ang) * ln * t + math.cos(ang) * w
        pts.append((x, y))
    for t in np.linspace(1, 0, 7):
        w = math.sin(t * math.pi) * wd
        x = cx + math.cos(ang) * ln * t + math.sin(ang) * w
        y = cy + math.sin(ang) * ln * t - math.cos(ang) * w
        pts.append((x, y))
    dr.polygon(pts, fill=col + (255,), outline=dark + (255,))
    # midrib
    dr.line([(cx, cy), (cx + math.cos(ang) * ln, cy + math.sin(ang) * ln)], fill=hi + (220,), width=1)
    # side veins
    for t in (0.3, 0.55):
        px = cx + math.cos(ang) * ln * t; py = cy + math.sin(ang) * ln * t
        for s in (-1, 1):
            a2 = ang + s * 0.9
            dr.line([(px, py), (px + math.cos(a2) * wd * 1.1, py + math.sin(a2) * wd * 1.1)], fill=hi + (130,), width=1)

def tex_cards():
    S = 256; SS = 2
    # ---- oak cluster ----
    img = Image.new("RGBA", (S * SS, S * SS), (0, 0, 0, 0)); dr = ImageDraw.Draw(img)
    rng = random.Random(501)
    greens = [((30, 52, 24), (60, 88, 38), (104, 122, 58)), ((36, 58, 26), (72, 96, 42), (120, 134, 64)), ((28, 46, 26), (52, 78, 40), (90, 110, 56))]
    for _ in range(90):
        a = rng.uniform(0, math.tau); d = abs(rng.gauss(0, 0.42)) * S * SS * 0.5
        cx = S * SS * 0.5 + math.cos(a) * d; cy = S * SS * 0.5 + math.sin(a) * d * 0.85
        pal = rng.choice(greens)
        lit = (cx + cy) < S * SS
        c = pal[2] if (lit and rng.random() < 0.5) else (pal[1] if rng.random() < 0.6 else pal[0])
        leaf_shape(dr, cx, cy, rng.uniform(18, 30) * SS / 2, rng.uniform(7, 11) * SS / 2, rng.uniform(0, math.tau), c, pal[2] if rng.random() < 0.35 else pal[1], (14, 24, 12))
    img = img.resize((S, S), Image.LANCZOS)
    img.save(os.path.join(OUT, "card_oak.png"))
    # ---- pine branch ----
    img = Image.new("RGBA", (S * SS, S * SS), (0, 0, 0, 0)); dr = ImageDraw.Draw(img)
    rng = random.Random(502)
    dr.line([(S * SS * 0.5, S * SS * 0.95), (S * SS * 0.5, S * SS * 0.35)], fill=(52, 40, 30, 255), width=4 * SS)
    for k in range(70):
        t = rng.uniform(0.08, 0.95)
        side = rng.choice((-1, 1))
        by = S * SS * (0.92 - t * 0.55)
        ln = (1 - t * 0.55) * S * SS * 0.38 * rng.uniform(0.6, 1.0)
        ang = math.atan2(-1.0, side * (1.4 - t * 0.6))
        col = rng.choice([(28, 58, 44), (40, 78, 56), (58, 96, 66), (20, 44, 34)])
        x0 = S * SS * 0.5; y0 = by
        x1 = x0 + math.cos(ang) * ln; y1 = y0 + math.sin(ang) * ln
        dr.line([(x0, y0), (x1, y1)], fill=col + (235,), width=2 * SS)
        for j in range(5):
            t2 = rng.uniform(0.2, 1.0)
            nx = x0 + (x1 - x0) * t2; ny = y0 + (y1 - y0) * t2
            for s in (-1, 1):
                a3 = ang + s * 0.9 + rng.uniform(-0.2, 0.2)
                l2 = rng.uniform(8, 16) * SS * 0.6
                dr.line([(nx, ny), (nx + math.cos(a3) * l2, ny + math.sin(a3) * l2)], fill=col + (220,), width=2)
    img = img.resize((S, S), Image.LANCZOS)
    img.save(os.path.join(OUT, "card_pine.png"))
    # ---- gold/autumn oak variant ----
    img = Image.new("RGBA", (S * SS, S * SS), (0, 0, 0, 0)); dr = ImageDraw.Draw(img)
    rng = random.Random(503)
    cols = [((64, 42, 20), (104, 70, 28), (154, 108, 40)), ((74, 50, 22), (126, 88, 36), (176, 132, 56)), ((50, 44, 24), (86, 78, 34), (132, 118, 50))]
    for _ in range(85):
        a = rng.uniform(0, math.tau); d = abs(rng.gauss(0, 0.42)) * S * SS * 0.5
        cx = S * SS * 0.5 + math.cos(a) * d; cy = S * SS * 0.5 + math.sin(a) * d * 0.85
        pal = rng.choice(cols)
        c = pal[2] if rng.random() < 0.35 else (pal[1] if rng.random() < 0.6 else pal[0])
        leaf_shape(dr, cx, cy, rng.uniform(18, 30) * SS / 2, rng.uniform(7, 11) * SS / 2, rng.uniform(0, math.tau), c, pal[2], (36, 24, 10))
    img.resize((S, S), Image.LANCZOS).save(os.path.join(OUT, "card_oak_gold.png"))
    # ---- grass tuft ----
    img = Image.new("RGBA", (128 * SS, 256 * SS), (0, 0, 0, 0)); dr = ImageDraw.Draw(img)
    rng = random.Random(504)
    for _ in range(46):
        x0 = 128 * SS * 0.5 + rng.uniform(-22, 22) * SS
        y0 = 256 * SS * 0.98
        ln = rng.uniform(120, 240) * SS * 0.5
        bend = rng.uniform(-70, 70) * SS * 0.5
        col = rng.choice([(46, 66, 30), (68, 92, 42), (92, 110, 54), (34, 50, 24)])
        pts = [(x0, y0)]
        for t in np.linspace(0.2, 1.0, 5):
            pts.append((x0 + bend * t * t, y0 - ln * t))
        dr.line(pts, fill=col + (240,), width=int(rng.uniform(3, 7) * SS * 0.5), joint="curve")
        dr.line([(p[0] + 1, p[1]) for p in pts], fill=(min(col[0] + 30, 255), min(col[1] + 30, 255), col[2]) + (150,), width=2)
    img.resize((128, 256), Image.LANCZOS).save(os.path.join(OUT, "card_grass.png"))
    # ---- fern/wheat ----
    img = Image.new("RGBA", (128 * SS, 128 * SS), (0, 0, 0, 0)); dr = ImageDraw.Draw(img)
    rng = random.Random(505)
    for k in range(7):
        ang = -math.pi / 2 + (k - 3) * 0.32
        x0 = 64 * SS; y0 = 120 * SS
        ln = rng.uniform(60, 105) * SS
        ex = x0 + math.cos(ang) * ln; ey = y0 + math.sin(ang) * ln
        dr.line([(x0, y0), (ex, ey)], fill=(70, 96, 40, 240), width=3)
        for j in range(8):
            t = (j + 1) / 9
            px = x0 + (ex - x0) * t; py = y0 + (ey - y0) * t
            for s in (-1, 1):
                a2 = ang + s * 1.1
                l2 = 22 * (1 - t * 0.7) * SS
                dr.line([(px, py), (px + math.cos(a2) * l2, py + math.sin(a2) * l2)], fill=(92, 118, 52, 235), width=3)
    img.resize((128, 128), Image.LANCZOS).save(os.path.join(OUT, "card_fern.png"))
    print("cards")

def tex_particles():
    def blob(size, fn, name, mode="RGBA"):
        ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
        u = (xs + 0.5) / size * 2 - 1; v = (ys + 0.5) / size * 2 - 1
        d = np.sqrt(u * u + v * v)
        arr = fn(u, v, d)
        arr = np.clip(arr, 0, 255).astype(np.uint8)
        Image.fromarray(arr, mode).save(os.path.join(OUT, name))
    def radial(color, power=2.0, size=64, name="p_glow.png"):
        def fn(u, v, d):
            a = np.clip(1 - d, 0, 1) ** power
            out = np.zeros((size, size, 4), np.float32)
            out[..., 0] = color[0]; out[..., 1] = color[1]; out[..., 2] = color[2]; out[..., 3] = a * 255
            return out
        blob(size, fn, name)
    radial((255, 255, 255), 2.0, 64, "p_glow.png")
    radial((255, 180, 90), 2.2, 64, "p_glow_fire.png")
    radial((120, 180, 255), 2.2, 64, "p_glow_blue.png")
    radial((255, 100, 60), 2.2, 64, "p_glow_red.png")
    radial((255, 230, 150), 2.2, 64, "p_glow_gold.png")
    radial((120, 240, 130), 2.2, 64, "p_glow_green.png")
    radial((190, 120, 255), 2.2, 64, "p_glow_purple.png")
    # fire puffs 4 frames
    for f in range(4):
        sz = 64
        rng = np.random.default_rng(600 + f)
        n1 = 4.0
        ys, xs = np.mgrid[0:sz, 0:sz].astype(np.float32)
        u = (xs + 0.5) / sz * 2 - 1; v = (ys + 0.5) / sz * 2 - 1
        # flame tongue: narrow bottom, wide middle, tip top
        wob = np.sin(v * 3.5 + f * 1.6) * 0.18
        width = 0.62 * np.clip(1 - (v + 1) / 2, 0, 1) ** 0.5 + 0.08
        body = np.clip(1 - np.abs(u - wob) / width, 0, 1)
        body *= np.clip(1 - np.abs(v + 0.25) / 1.15, 0, 1)
        noise = np.random.default_rng(610 + f).random((sz, sz))
        body = np.clip(body * (0.75 + 0.5 * noise), 0, 1)
        out = np.zeros((sz, sz, 4), np.float32)
        out[..., 0] = 255
        out[..., 1] = 90 + 150 * body
        out[..., 2] = 20 + 120 * body ** 2
        out[..., 3] = body ** 1.2 * 240
        Image.fromarray(out.astype(np.uint8), "RGBA").save(os.path.join(OUT, f"p_fire_{f}.png"))
    # smoke puff
    sz = 64
    ys, xs = np.mgrid[0:sz, 0:sz].astype(np.float32)
    u = (xs + 0.5) / sz * 2 - 1; v = (ys + 0.5) / sz * 2 - 1
    n = np.array(Image.fromarray((np.random.default_rng(620).random((16, 16)) * 255).astype(np.uint8)).resize((sz, sz), Image.BICUBIC)).astype(np.float32) / 255.0
    d = np.sqrt(u * u + v * v) + (n - 0.5) * 0.5
    a = np.clip(1 - d, 0, 1) ** 1.5
    out = np.zeros((sz, sz, 4), np.float32); out[..., :3] = 150; out[..., 3] = a * 170
    Image.fromarray(out.astype(np.uint8), "RGBA").save(os.path.join(OUT, "p_smoke.png"))
    # snow
    sz = 32; ys, xs = np.mgrid[0:sz, 0:sz].astype(np.float32)
    d = np.sqrt(((xs - 15.5) / 15.5) ** 2 + ((ys - 15.5) / 15.5) ** 2)
    a = np.clip(1 - d, 0, 1) ** 1.4 * 255
    out = np.zeros((sz, sz, 4), np.float32); out[..., :3] = 255; out[..., 3] = a
    Image.fromarray(out.astype(np.uint8), "RGBA").save(os.path.join(OUT, "p_snow.png"))
    # spark
    sz = 32; out = np.zeros((sz, sz, 4), np.float32)
    out[16, 2:30, :3] = 255; out[16, 2:30, 3] = 220
    out[2:30, 16, :3] = 255; out[2:30, 16, 3] = 220
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "p_spark.png"))
    # ember / leaf / dust
    s = 16; out = np.zeros((s, s, 4), np.float32)
    ys, xs = np.mgrid[0:s, 0:s].astype(np.float32)
    d = np.sqrt(((xs - 7.5) / 7.5) ** 2 + ((ys - 7.5) / 7.5) ** 2)
    out[..., 0] = 255; out[..., 1] = 160; out[..., 2] = 60; out[..., 3] = np.clip(1 - d, 0, 1) ** 1.5 * 255
    Image.fromarray(out.astype(np.uint8), "RGBA").save(os.path.join(OUT, "p_ember.png"))
    s = 24; img = Image.new("RGBA", (s, s), (0, 0, 0, 0)); dr = ImageDraw.Draw(img)
    dr.ellipse([4, 8, 20, 16], fill=(150, 104, 44, 255), outline=(60, 40, 16, 255)); dr.line([(4, 12), (20, 12)], fill=(80, 54, 22, 255))
    img.save(os.path.join(OUT, "p_leaf.png"))
    # moon
    sz = 256; ys, xs = np.mgrid[0:sz, 0:sz].astype(np.float32)
    u = (xs - 127.5) / 127.5; v = (ys - 127.5) / 127.5; d = np.sqrt(u * u + v * v)
    inside = d < 0.96
    light = np.clip(0.55 + 0.55 * (-(u * 0.5 + v * 0.5) + 0.3), 0, 1)
    n = np.array(Image.fromarray((np.random.default_rng(630).random((24, 24)) * 255).astype(np.uint8)).resize((sz, sz), Image.BICUBIC)).astype(np.float32) / 255.0
    out = np.zeros((sz, sz, 4), np.float32)
    out[..., 0] = (190 + 40 * n) * light; out[..., 1] = (96 + 30 * n) * light; out[..., 2] = (58 + 20 * n) * light
    # craters
    rng = np.random.default_rng(631)
    for _ in range(12):
        cx = rng.uniform(60, 196); cy = rng.uniform(60, 196); r = rng.uniform(6, 20)
        m = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2) < r
        out[m, :3] *= 0.8
    out[..., 3] = np.where(inside, np.clip((0.96 - d) / 0.06, 0, 1) * 255, 0)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "moon.png"))
    # godray? no
    print("particles")

def tex_blood():
    # ground blood decals
    for i in range(3):
        sz = 128; img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0)); dr = ImageDraw.Draw(img)
        rng = random.Random(700 + i)
        for _ in range(rng.randint(4, 8)):
            x = 64 + rng.uniform(-22, 22); y = 64 + rng.uniform(-22, 22); r = rng.uniform(8, 22)
            for ox in (-sz, 0, sz):
                for oy in (-sz, 0, sz):
                    dr.ellipse([x + ox - r, y + oy - r * 0.7, x + ox + r, y + oy + r * 0.7], fill=(70, 8, 8, rng.randint(150, 210)))
        for _ in range(8):
            a = rng.uniform(0, math.tau); d = rng.uniform(24, 52)
            x = 64 + math.cos(a) * d; y = 64 + math.sin(a) * d
            dr.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(64, 8, 8, 190))
        img.save(os.path.join(OUT, f"decal_blood_{i}.png"))
    print("decals")

def main():
    tex_grass(); tex_dirt(); tex_path(); tex_cobble(); tex_sand(); tex_snow()
    tex_stone_floor(); tex_cave_floor(); tex_hell_floor(); tex_ice_floor()
    tex_walls()
    tex_misc(); tex_materials_gray()
    tex_cards(); tex_particles(); tex_blood()
    # contact sheet for review
    names = ["grass", "dirt", "path", "cobble", "sand", "snow", "stone_floor", "cave_floor", "hell_floor", "ice_floor",
             "brick_crypt", "brick_moss", "brick_tower", "brick_hell", "brick_desert", "brick_ice", "brick_cave", "brick_sand",
             "wood", "bark", "rock", "mat_metal", "mat_chain", "mat_scale", "mat_leather", "mat_cloth", "mat_skin", "mat_bone", "mat_rust", "mat_gold"]
    cols = 6; rows = (len(names) + cols - 1) // cols; cell = 160
    sheet = Image.new("RGB", (cols * cell * 2, rows * cell), (20, 20, 24))
    for i, nm in enumerate(names):
        a = Image.open(os.path.join(OUT, nm + "_albedo.png")).resize((cell, cell), Image.LANCZOS)
        n = Image.open(os.path.join(OUT, nm + "_normal.png")).resize((cell, cell), Image.LANCZOS)
        x = (i % cols) * cell * 2; y = (i // cols) * cell
        sheet.paste(a, (x, y)); sheet.paste(n, (x + cell, y))
    sheet.save(os.path.join(ROOT, "shots", "preview_tex3d.png"))
    print("done")

if __name__ == "__main__":
    main()
