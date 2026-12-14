"""UI chrome, orbs, cursors, title screen art and logo (all procedural)."""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
from art_common import *

R = random.Random(9001)

# ---------------------------------------------------------------------------
# 9-patch panels & widgets
# ---------------------------------------------------------------------------
def stone_texture(w, h, base=(38, 34, 30), amp=10, seed=1):
    rng = np.random.default_rng(seed)
    n = fbm(w, h, rng, 3, max(2, w // 16), max(2, h // 16))
    col = np.zeros((h, w, 3), np.float32)
    for i in range(3):
        col[..., i] = base[i] + (n - 0.5) * amp * 2
    return col

def make_panel(w=128, h=128, base=(34, 30, 27), frame=(78, 68, 54), accent=(150, 122, 66), border=14, alpha=238, seed=1):
    arr = stone_texture(w, h, base, 8, seed)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    # alpha
    a = np.array(img); a[..., 3] = alpha
    img = Image.fromarray(a, "RGBA")
    dr = ImageDraw.Draw(img)
    # outer dark outline
    dr.rectangle([0, 0, w - 1, h - 1], outline=(8, 7, 6, 255), width=3)
    # stone frame band
    for i in range(3, border):
        t = (i - 3) / max(1, border - 3)
        col = mix((28, 25, 22), frame, 1 - abs(t - 0.35) * 1.6)
        dr.rectangle([i, i, w - 1 - i, h - 1 - i], outline=c255(col), width=1)
    # highlights: top & left brighter, bottom & right darker
    dr.line([(4, border - 2), (w - 5, border - 2)], fill=(frame[0] + 34, frame[1] + 30, frame[2] + 22, 255), width=1)
    dr.line([(border - 2, 4), (border - 2, h - 5)], fill=(frame[0] + 24, frame[1] + 20, frame[2] + 16, 255), width=1)
    dr.line([(border, h - border - 1), (w - border - 1, h - border - 1)], fill=(16, 14, 12, 255), width=2)
    dr.line([(w - border - 1, border), (w - border - 1, h - border - 1)], fill=(16, 14, 12, 255), width=2)
    # inner gold line
    dr.rectangle([border - 3, border - 3, w - border + 2, h - border + 2], outline=c255(accent), width=1)
    dr.rectangle([border, border, w - border - 1, h - border - 1], outline=(8, 7, 6, 255), width=1)
    # corner studs
    for (cx, cy) in [(border - 1, border - 1), (w - border, border - 1), (border - 1, h - border), (w - border, h - border)]:
        dr.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(122, 100, 58, 255), outline=(16, 12, 8, 255))
        dr.point([(cx - 1, cy - 1), (cx, cy - 2)], fill=(220, 190, 120, 255))
    return img

def make_button(base, hi, text_col=None, glow=None):
    w, h = 128, 48
    arr = stone_texture(w, h, base, 6, 5)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    dr = ImageDraw.Draw(img)
    # rounded-ish bevel
    dr.rectangle([0, 0, w - 1, h - 1], outline=(8, 7, 6, 255), width=2)
    dr.line([(3, 3), (w - 4, 3)], fill=c255(hi), width=2)
    dr.line([(3, 3), (3, h - 4)], fill=c255(shade(hi, 0.85)), width=2)
    dr.line([(4, h - 4), (w - 4, h - 4)], fill=(14, 12, 10, 255), width=2)
    dr.line([(w - 4, 4), (w - 4, h - 4)], fill=(18, 15, 12, 255), width=2)
    # inner frame
    dr.rectangle([6, 6, w - 7, h - 7], outline=c255(shade(base, 0.6)), width=1)
    dr.rectangle([7, 7, w - 8, h - 8], outline=c255(glow if glow else shade(base, 1.25)), width=1)
    # corner cuts
    for (cx, cy) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        dr.rectangle([cx - 2, cy - 2, cx + 2, cy + 2], fill=(8, 7, 6, 255))
    return img

def make_slot(size=56):
    arr = stone_texture(size, size, (15, 13, 13), 4, 8)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    dr = ImageDraw.Draw(img)
    dr.rectangle([0, 0, size - 1, size - 1], outline=(8, 7, 6, 255), width=2)
    dr.rectangle([2, 2, size - 3, size - 3], outline=(62, 54, 44, 255), width=2)
    dr.line([(4, 4), (size - 5, 4)], fill=(22, 19, 17, 255), width=2)
    dr.line([(4, 4), (4, size - 5)], fill=(22, 19, 17, 255), width=2)
    dr.line([(4, size - 5), (size - 5, size - 5)], fill=(74, 64, 50, 255), width=1)
    dr.line([(size - 5, 4), (size - 5, size - 5)], fill=(46, 40, 34, 255), width=1)
    # corner ornaments
    for (cx, cy, dx, dy) in [(4, 4, 1, 1), (size - 5, 4, -1, 1), (4, size - 5, 1, -1), (size - 5, size - 5, -1, -1)]:
        dr.line([(cx + dx * 2, cy), (cx + dx * 5, cy)], fill=(120, 98, 56, 255), width=1)
        dr.line([(cx, cy + dy * 2), (cx, cy + dy * 5)], fill=(120, 98, 56, 255), width=1)
    return img

def make_tab(active=True, w=150, h=44):
    base = (52, 44, 36) if active else (26, 23, 21)
    arr = stone_texture(w, h, base, 6, 11 if active else 12)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    dr = ImageDraw.Draw(img)
    dr.rectangle([0, 8, w - 1, h - 1], outline=(8, 7, 6, 255), width=2)
    # arch top
    dr.pieslice([8, -h + 22, w - 9, 30], 180, 360, fill=c255(base), outline=(8, 7, 6, 255), width=2)
    if active:
        dr.arc([12, 4, w - 13, 40], 190, 350, fill=c255((150, 124, 70)), width=2)
        dr.line([(3, 8), (w - 4, 8)], fill=(110, 92, 58, 255), width=1)
    else:
        dr.line([(3, 12), (w - 4, 12)], fill=(60, 52, 42, 255), width=1)
    dr.line([(2, 16), (2, h - 2)], fill=(60, 52, 42, 255), width=1)
    dr.line([(w - 3, 16), (w - 3, h - 2)], fill=(16, 14, 12, 255), width=1)
    return img

def make_tooltip():
    w, h = 64, 64
    img = Image.new("RGBA", (w, h), (12, 10, 10, 225))
    dr = ImageDraw.Draw(img)
    dr.rectangle([0, 0, w - 1, h - 1], outline=(104, 86, 54, 235), width=2)
    dr.rectangle([3, 3, w - 4, h - 4], outline=(48, 40, 30, 255), width=1)
    return img

def make_divider(w=420, h=18):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    cx = w // 2
    dr.line([(10, h // 2), (cx - 18, h // 2)], fill=(150, 122, 66, 235), width=2)
    dr.line([(cx + 18, h // 2), (w - 10, h // 2)], fill=(150, 122, 66, 235), width=2)
    dr.polygon([(cx, 2), (cx + 11, h // 2), (cx, h - 3), (cx - 11, h // 2)], fill=(190, 156, 86, 255), outline=(30, 22, 12, 255))
    dr.line([(cx - 7, h // 2), (cx + 7, h // 2)], fill=(40, 30, 16, 255), width=1)
    for x in (cx - 26, cx + 26):
        dr.ellipse([x - 3, h // 2 - 3, x + 3, h // 2 + 3], fill=(150, 122, 66, 255))
    return img

# ---------------------------------------------------------------------------
# orbs
# ---------------------------------------------------------------------------
def orb_textures(size=200):
    cx = cy = size / 2; rad = size / 2 - 4
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    p = (xx + 0.5 - cx) / rad; q = (yy + 0.5 - cy) / rad
    d = np.sqrt(p * p + q * q)
    inside = d <= 1.0
    def sphere_tex(base, hi, deep, liquid):
        out = np.zeros((size, size, 4), np.float32)
        # base sphere shading (lit from upper-left)
        light = np.clip(1.0 - ((p + 0.35) ** 2 + (q + 0.4) ** 2) * 0.75, 0, 1)
        for i in range(3):
            out[..., i] = deep[i] + (base[i] - deep[i]) * (0.35 + 0.65 * light) + (hi[i] - base[i]) * np.clip(light - 0.62, 0, 1) * 1.6
        if liquid:
            # flowing bands
            band = np.sin((q * 9 + np.sin(p * 5 + q * 4) * 1.3)) * 0.5 + 0.5
            out[..., :3] += (np.array(hi, np.float32) - np.array(base, np.float32)) * (band[..., None] * 0.18)
            # bottom deeper
            out[..., :3] *= (0.82 + 0.18 * (1 - (q * 0.5 + 0.5)))[..., None]
        else:
            out[..., :3] = np.array(deep, np.float32) * 0.55 + fbm(size, size, np.random.default_rng(3), 2, 4, 4)[..., None] * 24
        # rim darkening
        rim = np.clip((d - 0.78) / 0.22, 0, 1)
        out[..., :3] *= (1 - 0.55 * rim)[..., None]
        out[..., 3] = np.where(inside, 255, 0)
        return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")
    red = sphere_tex((200, 30, 36), (255, 150, 120), (70, 6, 10), True)
    blue = sphere_tex((40, 80, 220), (150, 210, 255), (8, 16, 70), True)
    empty = sphere_tex((40, 38, 44), (110, 110, 120), (10, 10, 14), False)
    # glass overlay: highlights & reflections, transparent center
    glass = np.zeros((size, size, 4), np.float32)
    # big crescent highlight upper-left
    h1 = np.clip(1 - np.sqrt((p + 0.42) ** 2 / 0.28 + (q + 0.48) ** 2 / 0.16), 0, 1) * 1.8
    h2 = np.clip(1 - np.sqrt((p - 0.42) ** 2 / 0.10 + (q - 0.52) ** 2 / 0.06), 0, 1) * 1.2
    glass[..., :3] = 255
    glass[..., 3] = np.clip((h1 + h2) * 150, 0, 170) * inside
    glass_img = Image.fromarray(glass.astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(1.2))
    # ring / frame
    ring_size = size + 52
    rc = ring_size / 2
    ry, rx = np.mgrid[0:ring_size, 0:ring_size].astype(np.float32)
    rp = (rx + 0.5 - rc) / (rad + 6); rq = (ry + 0.5 - rc) / (rad + 6)
    rd = np.sqrt(rp * rp + rq * rq)
    ring = np.zeros((ring_size, ring_size, 4), np.float32)
    ang = np.arctan2(rq, rp)
    band = (rd > 0.98) & (rd < 1.16)
    shade_ = 0.55 + 0.45 * np.clip(np.sin(ang + 2.2) * 0.5 + 0.5, 0, 1)
    # metallic gradient
    metal_l = np.array((214, 184, 112), np.float32); metal_d = np.array((66, 50, 26), np.float32)
    for i in range(3):
        ring[..., i] = np.where(band, metal_d[i] + (metal_l[i] - metal_d[i]) * shade_, 0)
    ring[..., 3] = np.where(band, 255, 0)
    rim_img = Image.fromarray(np.clip(ring, 0, 255).astype(np.uint8), "RGBA")
    rd2 = ImageDraw.Draw(rim_img)
    # dark outline circle
    rd2.ellipse([rc - rad - 40, rc - rad - 40, rc + rad + 40, rc + rad + 40], outline=(10, 8, 6, 0))
    # ornaments: claws / wings at top and bottom
    def ornament(cx_, cy_, s, flip=1):
        # wing-like curved horn
        for side in (-1, 1):
            pts = [(cx_ + side * 10, cy_), (cx_ + side * 26, cy_ - 14 * s * flip), (cx_ + side * 40, cy_ - 10 * s * flip), (cx_ + side * 30, cy_ + 2 * s * flip), (cx_ + side * 16, cy_ + 6 * s * flip)]
            rd2.polygon(pts, fill=(120, 96, 54, 255), outline=(20, 14, 8, 255))
            rd2.line([(cx_ + side * 14, cy_ + 1), (cx_ + side * 34, cy_ - 9 * s * flip)], fill=(206, 176, 104, 255), width=2)
        rd2.ellipse([cx_ - 8, cy_ - 8, cx_ + 8, cy_ + 8], fill=(160, 130, 72, 255), outline=(20, 14, 8, 255), width=2)
        rd2.ellipse([cx_ - 4, cy_ - 5, cx_ + 2, cy_ + 1], fill=(232, 210, 150, 255))
    ornament(rc, 16, 1.25, 1)
    ornament(rc, ring_size - 16, 1.25, -1)
    return red, blue, empty, glass_img, rim_img

# ---------------------------------------------------------------------------
# cursors
# ---------------------------------------------------------------------------
def make_cursor(kind):
    p = Pen(40, 40, 0, 0, ss=3)
    if kind == "default":
        pts = [(4, 4), (7, 26), (12, 20), (17, 31), (21, 29), (16, 18), (24, 16)]
        p.poly(pts, (222, 206, 170), outline=(12, 10, 8), width=1.6)
        p.line([(9, 12), (9, 20)], (140, 120, 90), 1.2)
    elif kind == "attack":
        p.capsule((10, 32), (32, 8), 4.0, (206, 210, 220), outline=(12, 10, 8), outline_w=1.2)
        p.line([(12, 30), (30, 10)], (250, 250, 255), 1.2)
        p.capsule((6, 30), (16, 36), 4.0, (160, 130, 70), outline=(12, 10, 8), outline_w=1.0)
        p.capsule((4, 36), (12, 28), 3.4, (80, 54, 34), outline=(12, 10, 8), outline_w=1.0)
    elif kind == "talk":
        p.ellipse(18, 16, 12, 10, (210, 196, 164), outline=(12, 10, 8), width=1.8)
        p.poly([(8, 24), (2, 32), (14, 27)], (210, 196, 164), outline=(12, 10, 8), width=1.6)
        for k in (-1, 0, 1):
            p.ellipse(18 + k * 6, 16, 1.6, 1.6, (60, 44, 30))
    elif kind == "take":
        # gauntlet hand
        p.poly([(12, 34), (10, 22), (14, 10), (24, 8), (30, 14), (30, 26), (24, 34)], (150, 146, 140), outline=(12, 10, 8), width=1.6)
        for k in range(3):
            p.line([(16 + k * 4, 12), (16 + k * 4, 22)], (80, 76, 72), 1.4)
        p.line([(12, 24), (28, 26)], (196, 166, 90), 2.0)
    elif kind == "waypoint":
        p.ellipse(20, 20, 12, 12, (30, 44, 70), outline=(140, 170, 230), width=2.4)
        p.ellipse(20, 20, 5, 5, (150, 200, 255))
        for k in range(4):
            a = k * math.pi / 2 + 0.78
            p.ellipse(20 + math.cos(a) * 16, 20 + math.sin(a) * 16, 2, 2, (170, 210, 255))
    elif kind == "portal":
        for k in range(3):
            p.ellipse(20, 20, 14 - k * 4, 14 - k * 4, None, outline=(70, 120, 240) if k % 2 else (170, 210, 255), width=2.4)
        p.ellipse(20, 20, 3, 3, (240, 246, 255))
    elif kind == "exit":
        p.poly([(6, 34), (6, 14), (20, 6), (34, 14), (34, 34)], (60, 56, 54), outline=(12, 10, 8), width=1.8)
        p.poly([(14, 34), (14, 20), (20, 14), (26, 20), (26, 34)], (8, 7, 8), outline=(140, 120, 80), width=1.4)
        p.ellipse(20, 26, 6, 6, (255, 120, 40, 120))
    img = p.finish()
    return outline_img(img, (10, 8, 10, 255), 1)

# ---------------------------------------------------------------------------
# portraits from character atlases
# ---------------------------------------------------------------------------
def make_portraits(classes=("hero_amazon", "hero_sorceress", "hero_necro", "hero_paladin", "hero_barbarian")):
    manifest = load_manifest()
    out = {}
    chars = manifest.get("chars", {})
    for cls in classes:
        meta = chars.get(cls)
        if not meta:
            continue
        sheet = Image.open(os.path.join(GEN, meta["file"]))
        fw, fh = meta["fw"], meta["fh"]
        row = meta["anims"]["idle"]["start"] + 0  # facing S
        tile = sheet.crop((0, row * fh, fw, row * fh + fh))
        # crop around head/torso
        crop = tile.crop((22, 8, 82, 100)).resize((180, 276), Image.LANCZOS)
        S = 200
        canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        bg = radial_glow(S, (60, 36, 30), 1.4)
        canvas.alpha_composite(bg)
        # vignette bg gradient
        arr = np.array(canvas).astype(np.float32)
        yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
        d = np.sqrt((xx - S / 2) ** 2 + (yy - S / 2) ** 2) / (S / 2)
        arr[..., 3] = np.clip((1 - d) * 2.4, 0, 1) * 255
        canvas = Image.fromarray(arr.astype(np.uint8), "RGBA")
        # place character: head near center
        body = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        body.alpha_composite(crop, (10, -46))
        canvas.alpha_composite(body)
        # frame
        dr = ImageDraw.Draw(canvas)
        dr.ellipse([4, 4, S - 5, S - 5], outline=(16, 12, 8, 255), width=9)
        dr.ellipse([8, 8, S - 9, S - 9], outline=(170, 138, 76, 255), width=3)
        dr.arc([8, 8, S - 9, S - 9], 200, 320, fill=(240, 214, 150, 255), width=3)
        out[cls] = canvas
        save_img(canvas, f"portrait_{cls}.png")
    return out

# ---------------------------------------------------------------------------
# title background & logo
# ---------------------------------------------------------------------------
def make_title_bg(W=1600, H=900):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    col = np.zeros((H, W, 3), np.float32)
    t = (yy / H)[..., None]
    top = np.array((6, 8, 14), np.float32); mid = np.array((34, 16, 20), np.float32); bot = np.array((70, 24, 16), np.float32)
    col[:] = top + (mid - top) * np.clip(t * 2.2, 0, 1) + (bot - mid) * np.clip(t * 2 - 0.85, 0, 1)
    # mist noise
    n = fbm(W, H, np.random.default_rng(11), 4, 6, 4)
    col += (n[..., None] - 0.5) * 24
    img = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    # moon
    mx, my, mr = 1090, 250, 150
    moon = radial_glow(1000, (255, 96, 50), 2.2)
    img.alpha_composite(moon, (mx - 500, my - 500))
    mimg = Image.new("RGBA", (W, H), (0, 0, 0, 0)); md = ImageDraw.Draw(mimg)
    md.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=(196, 104, 64, 255))
    arr = np.array(mimg).astype(np.float32)
    d = np.sqrt((xx - mx) ** 2 + (yy - my) ** 2) / mr
    light = np.clip(1 - ((xx - mx + 40) ** 2 + (yy - my + 46) ** 2) / (mr * mr * 2.4), 0, 1)
    arr[..., :3] *= (0.55 + 0.75 * light)[..., None]
    mimg = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    shade_m = Image.new("RGBA", (W, H), (0, 0, 0, 0)); sd = ImageDraw.Draw(shade_m)
    rng = random.Random(77)
    for _ in range(16):
        a = rng.uniform(0, math.tau); dd = rng.uniform(0, mr * 0.8)
        cx = mx + math.cos(a) * dd; cy = my + math.sin(a) * dd; rr = rng.uniform(6, 26)
        sd.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(90, 40, 26, 60))
    shade_m = shade_m.filter(ImageFilter.GaussianBlur(4))
    # mask shade to moon
    moon_mask = Image.new("L", (W, H), 0); ImageDraw.Draw(moon_mask).ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=255)
    mimg.alpha_composite(Image.composite(shade_m, Image.new("RGBA", (W, H), (0, 0, 0, 0)), moon_mask))
    img.alpha_composite(mimg)
    # clouds bands
    cl = Image.new("RGBA", (W, H), (0, 0, 0, 0)); cd = ImageDraw.Draw(cl)
    for _ in range(16):
        cx = rng.uniform(300, 1400); cy = rng.uniform(120, 420); cw = rng.uniform(180, 520); ch = rng.uniform(18, 52)
        cd.ellipse([cx - cw, cy - ch, cx + cw, cy + ch], fill=(16, 12, 16, rng.randint(70, 140)))
    cl = cl.filter(ImageFilter.GaussianBlur(16))
    img.alpha_composite(cl)
    d = ImageDraw.Draw(img)
    # distant mountains
    def ridge(base_y, amp, color, seed, alpha=255):
        r2 = random.Random(seed)
        pts = [(0, H)]
        x = 0
        while x <= W:
            pts.append((x, base_y - r2.uniform(0, amp) * (0.5 + 0.5 * math.sin(x * 0.004 + seed))))
            x += r2.randint(40, 120)
        pts.append((W, H))
        d.polygon(pts, fill=c255(color, alpha))
    ridge(560, 170, (14, 12, 18), 3)
    # cathedral silhouette on left
    def cathedral(cx, base, scale, color):
        c = color
        # nave
        d.rectangle([cx - 150 * scale, base - 150 * scale, cx + 150 * scale, base], fill=c)
        d.polygon([(cx - 160 * scale, base - 150 * scale), (cx, base - 240 * scale), (cx + 160 * scale, base - 150 * scale)], fill=c)
        # main spire
        d.rectangle([cx - 26 * scale, base - 300 * scale, cx + 26 * scale, base - 150 * scale], fill=c)
        d.polygon([(cx - 32 * scale, base - 300 * scale), (cx, base - 470 * scale), (cx + 32 * scale, base - 300 * scale)], fill=c)
        # side towers
        for s in (-1, 1):
            tx = cx + s * 150 * scale
            d.rectangle([tx - 34 * scale, base - 240 * scale, tx + 34 * scale, base], fill=c)
            d.polygon([(tx - 40 * scale, base - 240 * scale), (tx, base - 370 * scale), (tx + 40 * scale, base - 240 * scale)], fill=c)
            # flying buttress
            d.polygon([(tx + s * 34 * scale, base - 190 * scale), (tx + s * 90 * scale, base - 110 * scale), (tx + s * 90 * scale, base), (tx + s * 60 * scale, base), (tx + s * 60 * scale, base - 80 * scale)], fill=c)
        # window glow
        for k in range(5):
            wx = cx - 100 * scale + k * 50 * scale
            d.polygon([(wx - 10 * scale, base - 60 * scale), (wx, base - 100 * scale), (wx + 10 * scale, base - 60 * scale), (wx + 10 * scale, base - 34 * scale), (wx - 10 * scale, base - 34 * scale)], fill=(190, 70, 34, 200))
        d.polygon([(cx - 8 * scale, base - 280 * scale), (cx, base - 320 * scale), (cx + 8 * scale, base - 280 * scale)], fill=(230, 110, 50, 210))
    cathedral(360, 700, 1.0, (12, 10, 15, 255))
    # glow behind cathedral windows
    # jagged foreground rocks
    ridge(720, 90, (8, 7, 9), 9)
    # hell gate in center-right distance
    gx, gy = 1020, 700
    gl = Image.new("RGBA", (W, H), (0, 0, 0, 0)); gd = ImageDraw.Draw(gl)
    gd.ellipse([gx - 130, gy - 320, gx + 130, gy + 40], fill=(255, 96, 34, 170))
    gl = gl.filter(ImageFilter.GaussianBlur(22))
    img.alpha_composite(gl)
    d = ImageDraw.Draw(img)
    d.polygon([(gx - 150, gy), (gx - 120, gy - 230), (gx - 60, gy - 300), (gx, gy - 320), (gx + 60, gy - 300), (gx + 120, gy - 230), (gx + 150, gy)], fill=(16, 12, 12, 255))
    d.polygon([(gx - 100, gy), (gx - 84, gy - 200), (gx - 44, gy - 266), (gx, gy - 284), (gx + 44, gy - 266), (gx + 84, gy - 200), (gx + 100, gy)], fill=(230, 84, 30, 255))
    d.polygon([(gx - 70, gy), (gx - 56, gy - 180), (gx - 26, gy - 236), (gx, gy - 250), (gx + 26, gy - 236), (gx + 56, gy - 180), (gx + 70, gy)], fill=(255, 150, 60, 255))
    # foreground ledge
    d.polygon([(0, H), (0, 760), (300, 720), (600, 760), (950, 740), (1250, 790), (1600, 750), (1600, H)], fill=(5, 5, 6, 255))
    # lone warrior silhouette (hooded, sword planted) on ledge
    px, py = 480, 742
    wcol = (4, 4, 5, 255)
    # cloak
    d.polygon([(px - 34, py), (px - 26, py - 70), (px - 22, py - 112), (px - 12, py - 132), (px + 12, py - 132), (px + 24, py - 112), (px + 32, py - 70), (px + 42, py)], fill=wcol)
    d.ellipse([px - 17, py - 150, px + 17, py - 116], fill=wcol)
    # sword planted
    d.line([(px + 42, py - 100), (px + 46, py - 4)], fill=(60, 56, 58, 255), width=5)
    d.line([(px + 30, py - 104), (px + 56, py - 98)], fill=(90, 80, 60, 255), width=4)
    # rim light on warrior
    d.line([(px + 16, py - 146), (px + 24, py - 114), (px + 34, py - 60), (px + 40, py - 6)], fill=(190, 110, 60, 200), width=2)
    # cloak left edge
    # embers
    for _ in range(240):
        x = rng.uniform(0, W); y = rng.uniform(120, 820); r = rng.uniform(0.6, 2.6)
        c = rng.choice([(255, 150, 50), (255, 200, 90), (255, 100, 40), (220, 80, 30)])
        d.ellipse([x - r, y - r, x + r, y + r], fill=c + (rng.randint(70, 220),))
    # fog band
    fog = Image.new("RGBA", (W, H), (0, 0, 0, 0)); fd = ImageDraw.Draw(fog)
    for _ in range(10):
        cx = rng.uniform(0, W); cy = rng.uniform(560, 760); cw = rng.uniform(200, 520); ch = rng.uniform(18, 46)
        fd.ellipse([cx - cw, cy - ch, cx + cw, cy + ch], fill=(60, 40, 44, 40))
    fog = fog.filter(ImageFilter.GaussianBlur(24))
    img.alpha_composite(fog)
    # vignette
    v = np.clip(1.15 - np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2) * 0.86, 0, 1) ** 1.2
    arr = np.array(img).astype(np.float32)
    arr[..., :3] *= v[..., None]
    arr[..., 3] = 255
    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").convert("RGB")
    out.save(os.path.join(GEN, "title_bg.png"), optimize=True)
    return out

def make_logo():
    W, H = 1100, 380
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    txt = "DIABLO"
    f = font("serif_b", 190)
    tmp = Image.new("L", (W, H), 0)
    td = ImageDraw.Draw(tmp)
    # letter spacing
    bbox = td.textbbox((0, 0), txt, font=f)
    tw = bbox[2] - bbox[0]
    x = (W - tw) // 2 - 40; y = 30
    for ch in txt:
        td.text((x, y), ch, font=f, fill=255)
        x += td.textlength(ch, font=f) + 6
    # "II"
    f2 = font("serif_b", 230)
    x2 = x + 22
    td.text((x2, y - 30), "II", font=f2, fill=255)
    # blur glow
    glow = tmp.filter(ImageFilter.GaussianBlur(14))
    glow_img = Image.new("RGBA", (W, H), (255, 70, 20, 0))
    glow_img.putalpha(glow.point(lambda v: int(v * 0.75)))
    img.alpha_composite(glow_img)
    glow2 = tmp.filter(ImageFilter.GaussianBlur(4))
    g2 = Image.new("RGBA", (W, H), (255, 130, 40, 0)); g2.putalpha(glow2.point(lambda v: int(v * 0.85)))
    img.alpha_composite(g2)
    # text fill: vertical fire gradient
    mask = tmp
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    col = np.zeros((H, W, 4), np.float32)
    t = np.clip((yy - y) / 220.0, 0, 1)
    # top: bone yellow-white -> orange -> deep red -> dark
    topc = np.array((255, 238, 190), np.float32); midc = np.array((255, 170, 50), np.float32); lowc = np.array((190, 44, 16), np.float32); botc = np.array((70, 14, 8), np.float32)
    c1 = topc + (midc - topc) * np.clip(t * 2, 0, 1)[..., None]
    c2 = midc + (lowc - midc) * np.clip(t * 2 - 0.7, 0, 1)[..., None]
    c3 = lowc + (botc - lowc) * np.clip(t * 3 - 1.9, 0, 1)[..., None]
    col[..., :3] = np.where((t < 0.5)[..., None], c1, np.where((t < 0.85)[..., None], c2, c3))
    # grain
    col[..., :3] *= (0.9 + 0.2 * fbm(W, H, np.random.default_rng(5), 3, 30, 10))[..., None]
    col[..., 3] = np.array(mask)
    fill_img = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGBA")
    # dark outline: dilate mask
    dil = mask.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.2))
    ol = Image.new("RGBA", (W, H), (12, 6, 6, 0)); ol.putalpha(dil.point(lambda v: 255 if v > 40 else int(v * 6)))
    img.alpha_composite(ol)
    img.alpha_composite(fill_img)
    # cracks
    cd = ImageDraw.Draw(img)
    rng = random.Random(42)
    crack = Image.new("RGBA", (W, H), (0, 0, 0, 0)); crd = ImageDraw.Draw(crack)
    for _ in range(26):
        x = rng.uniform(60, W - 60); y = rng.uniform(40, 250)
        pts = [(x, y)]
        for _i in range(rng.randint(2, 5)):
            x += rng.uniform(-22, 22); y += rng.uniform(6, 24); pts.append((x, y))
        crd.line(pts, fill=(20, 8, 6, 190), width=2)
        crd.line([(px + 1, py + 1) for px, py in pts], fill=(255, 220, 150, 80), width=1)
    crack.putalpha(ImageChops.multiply(crack.split()[3], mask))
    img.alpha_composite(crack)
    # subtitle
    fz = font("cn_serif", 54)
    sub = "暗黑破坏神 II · 重生"
    sb = ImageDraw.Draw(img).textbbox((0, 0), sub, font=fz)
    sx = (W - (sb[2] - sb[0])) // 2; sy = 300
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0)); sd = ImageDraw.Draw(shadow)
    sd.text((sx + 3, sy + 3), sub, font=fz, fill=(0, 0, 0, 220))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(2)))
    dr = ImageDraw.Draw(img)
    dr.text((sx, sy), sub, font=fz, fill=(214, 190, 146, 255))
    dr.line([(sx - 60, sy + 34), (sx - 16, sy + 34)], fill=(150, 122, 66, 255), width=2)
    dr.line([(sx + sb[2] - sb[0] + 16, sy + 34), (sx + sb[2] - sb[0] + 60, sy + 34)], fill=(150, 122, 66, 255), width=2)
    img.save(os.path.join(GEN, "logo.png"))
    return img

def make_vignette(size=512):
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    d = np.sqrt(((xx - size / 2) / (size / 2)) ** 2 + ((yy - size / 2) / (size / 2)) ** 2)
    a = np.clip((d - 0.55) / 0.95, 0, 1) ** 1.5 * 255
    out = np.zeros((size, size, 4), dtype=np.uint8)
    out[..., 3] = a.astype(np.uint8)
    return Image.fromarray(out, "RGBA")

def main():
    # panels
    save_img(make_panel(128, 128, (34, 30, 27), (92, 80, 62), (152, 124, 68), 14, 242, 1), "ui_panel.png")
    save_img(make_panel(128, 128, (18, 16, 15), (56, 48, 40), (104, 86, 52), 10, 226, 2), "ui_panel_dark.png")
    save_img(make_panel(128, 128, (26, 22, 18), (110, 84, 46), (206, 170, 92), 12, 248, 3), "ui_panel_gold.png")
    save_img(make_button((48, 42, 35), (118, 102, 78)), "ui_button.png")
    save_img(make_button((64, 52, 38), (168, 140, 88), glow=(206, 170, 92)), "ui_button_hover.png")
    save_img(make_button((30, 27, 24), (80, 70, 56)), "ui_button_pressed.png")
    save_img(make_slot(56), "ui_slot.png")
    save_img(make_tab(True), "ui_tab_on.png")
    save_img(make_tab(False), "ui_tab_off.png")
    save_img(make_tooltip(), "ui_tooltip.png")
    save_img(make_divider(), "ui_divider.png")
    # orbs
    red, blue, empty, glass, ring = orb_textures(200)
    save_img(red, "orb_red.png"); save_img(blue, "orb_blue.png"); save_img(empty, "orb_empty.png")
    save_img(glass, "orb_glass.png"); save_img(ring, "orb_ring.png")
    # cursors
    for k in ("default", "attack", "talk", "take", "waypoint", "portal", "exit"):
        save_img(make_cursor(k), f"cursor_{k}.png")
    # vignette / light
    save_img(make_vignette(), "vignette.png")
    lg = radial_glow(256, (255, 255, 255), 1.8)
    save_img(lg, "light.png")
    # title
    make_title_bg()
    make_logo()
    make_portraits()
    # composite preview of title
    try:
        bg = Image.open(os.path.join(GEN, "title_bg.png")).convert("RGBA")
        logo = Image.open(os.path.join(GEN, "logo.png"))
        bg.alpha_composite(logo, ((1600 - logo.size[0]) // 2, 70))
        bg.convert("RGB").resize((1200, 675), Image.LANCZOS).save(os.path.join(ROOT, "shots", "preview_title.png"))
    except Exception as e:
        print("preview err", e)
    print("ui done")

if __name__ == "__main__":
    main()
