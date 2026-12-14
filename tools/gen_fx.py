"""Glows, particles, projectiles and AoE effect strips."""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from art_common import *

def mk(w, h, ox=0, oy=0, ss=2):
    return Pen(w, h, ox, oy, ss)

def strip(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.alpha_composite(f, (i * w, 0))
    return out

def glow(name, color, size=128, power=2.0):
    return radial_glow(size, color, power)

def radial_strip(w, h, n, fn):
    frames = []
    for f in range(n):
        frames.append(fn(f, n))
    return strip(frames)

def fx_explosion(w=128, h=128, n=6, cols=((255, 220, 120), (255, 140, 40), (200, 40, 20))):
    def frame(f, n):
        t = f / (n - 1)
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        p = mk(w, h, 0, 0, ss=1)
        rng = random.Random(55)
        cx, cy = w / 2, h / 2
        r = (0.25 + 0.75 * t) * w * 0.42
        if t < 0.85:
            p.ellipse(cx, cy, r * 0.82, r * 0.82, cols[2] + (int(220 * (1 - t * 0.8)),))
            p.ellipse(cx, cy, r * 0.62, r * 0.62, cols[1] + (int(235 * (1 - t * 0.7)),))
            p.ellipse(cx, cy, r * 0.34, r * 0.34, cols[0] + (int(240 * (1 - t * 0.6)),))
            for k in range(10):
                a = k * math.tau / 10 + f * 0.3
                rr = r * (0.9 + 0.18 * math.sin(k * 2.3 + f))
                p.ellipse(cx + math.cos(a) * rr, cy + math.sin(a) * rr, r * 0.16, r * 0.16, cols[1] + (int(200 * (1 - t)),))
        for k in range(10):
            a = rng.uniform(0, math.tau); rr = r * rng.uniform(0.7, 1.25)
            p.ellipse(cx + math.cos(a) * rr, cy + math.sin(a) * rr, 2.4, 2.4, cols[0] + (int(230 * (1 - t * 0.5)),))
        return p.finish()
    return radial_strip(w, h, n, frame)

def fx_ice(w=128, h=128, n=5):
    def frame(f, n):
        t = f / (n - 1)
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        p = mk(w, h, 0, 0, ss=1)
        cx, cy = w / 2, h / 2
        r = (0.25 + 0.75 * t) * w * 0.40
        if t < 0.85:
            p.ellipse(cx, cy, r * 0.8, r * 0.8, (120, 200, 255, int(150 * (1 - t))))
            p.ellipse(cx, cy, r * 0.5, r * 0.5, (210, 240, 255, int(210 * (1 - t))))
            for k in range(8):
                a = k * math.tau / 8 + 0.2 + f * 0.1
                p.capsule((cx + math.cos(a) * r * 0.35, cy + math.sin(a) * r * 0.35), (cx + math.cos(a) * r, cy + math.sin(a) * r), 3.0, (200, 240, 255, int(220 * (1 - t * 0.5))), outline=(40, 90, 140, int(200 * (1 - t * 0.5))), outline_w=0.8)
        return p.finish()
    return radial_strip(w, h, n, frame)

def fx_smoke(w=48, h=48, n=4):
    def frame(f, n):
        t = f / (n - 1)
        p = mk(w, h, 0, 0, ss=1)
        rng = random.Random(21 + f)
        for k in range(4):
            x = w / 2 + rng.uniform(-8, 8); y = h / 2 - t * 10 + rng.uniform(-6, 6)
            r = 8 + t * 10 + rng.uniform(-3, 3)
            p.ellipse(x, y, r, r * 0.85, (120, 116, 112, int(110 * (1 - t))))
        img = p.finish().filter(ImageFilter.GaussianBlur(3))
        return img
    return radial_strip(w, h, n, frame)

def fx_fire_patch(w=56, h=56, n=6):
    def frame(f, n):
        p = mk(w, h, 0, 0, ss=2)
        rng = random.Random(300 + f)
        for k in range(5):
            bx = w / 2 + rng.uniform(-14, 14); bh = rng.uniform(16, 34)
            sway = math.sin(f * 1.3 + k * 1.4) * 4
            bw = rng.uniform(5, 8)
            p.poly([(bx - bw, h - 6), (bx - bw * 0.4 + sway, h - 6 - bh * 0.55), (bx + sway, h - 6 - bh), (bx + bw * 0.5 + sway, h - 6 - bh * 0.4), (bx + bw, h - 6)], (236, 100, 28, 200))
            p.poly([(bx - bw * 0.55, h - 6), (bx + sway * 0.6, h - 6 - bh * 0.75), (bx + bw * 0.55, h - 6)], (255, 180, 50, 220))
            p.poly([(bx - bw * 0.3, h - 6), (bx + sway * 0.3, h - 6 - bh * 0.48), (bx + bw * 0.3, h - 6)], (255, 236, 150, 230))
        return p.finish()
    return radial_strip(w, h, n, frame)

def fx_poison_cloud(w=128, h=80, n=6):
    def frame(f, n):
        t = f / (n - 1)
        p = mk(w, h, 0, 0, ss=1)
        rng = random.Random(600 + f)
        for k in range(9):
            x = w / 2 + rng.uniform(-42, 42); y = h / 2 + rng.uniform(-18, 18) - t * 6
            r = rng.uniform(12, 24) * (0.6 + 0.5 * math.sin(t * math.pi))
            p.ellipse(x, y, r, r * 0.62, (90, 190, 70, int(100 * (1 - t * 0.7))))
            p.ellipse(x - r * 0.2, y - r * 0.15, r * 0.5, r * 0.32, (160, 230, 120, int(110 * (1 - t * 0.7))))
        return p.finish().filter(ImageFilter.GaussianBlur(2))
    return radial_strip(w, h, n, frame)

def fx_aura_ring(w=180, h=90, n=8, col=(255, 200, 90), filled=False):
    def frame(f, n):
        p = mk(w, h, 0, 0, ss=2)
        cx, cy = w / 2, h / 2
        ph = f / n * math.tau
        for k in range(2):
            rr = 1.0 + 0.05 * math.sin(ph + k * 1.5)
            p.ellipse(cx, cy, 62 * rr, 28 * rr, None, outline=col + (200,), width=5.0)
            p.ellipse(cx, cy, 56 * rr, 22 * rr, None, outline=col + (150,), width=3.0)
        for k in range(10):
            a = k * math.tau / 10 + ph * 0.5
            p.ellipse(cx + math.cos(a) * 62, cy + math.sin(a) * 28, 3.5, 2.5, shade(col, 1.4) + (230,))
        img = p.finish()
        img = img.filter(ImageFilter.GaussianBlur(0.8))
        return img
    return radial_strip(w, h, n, frame)

def fx_burst(w=160, h=160, n=8, col=(255, 180, 70)):
    def frame(f, n):
        t = (f + 0.5) / n
        p = mk(w, h, 0, 0, ss=1)
        cx, cy = w / 2, h / 2
        r = 12 + t * 66
        a = int(230 * (1 - t))
        p.ellipse(cx, cy, r, r, None, outline=col + (a,), width=max(2.0, 12 * (1 - t)))
        p.ellipse(cx, cy, r * 0.82, r * 0.82, None, outline=shade(col, 1.5) + (int(a * 0.7),), width=max(1.0, 4 * (1 - t)))
        for k in range(12):
            ang = k * math.tau / 12 + t * 0.6
            p.ellipse(cx + math.cos(ang) * r, cy + math.sin(ang) * r, 3.2 * (1 - t) + 1, 3.2 * (1 - t) + 1, col + (a,))
        return p.finish()
    return radial_strip(w, h, n, frame)

def fx_pillar(w=96, h=260, n=8, col=(255, 220, 130)):
    frames = []
    for f in range(n):
        t = f / (n - 1)
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        arr = np.zeros((h, w, 4), np.float32)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        x = (xx - w / 2) / (w / 2)
        fall = np.clip(1 - (yy / h) * 0.9, 0, 1) ** 1.5
        a = np.clip(1 - np.abs(x) * 1.6, 0, 1) ** 2 * fall
        pulse = 0.55 + 0.45 * math.sin(t * math.tau)
        arr[..., 0] = col[0]; arr[..., 1] = col[1]; arr[..., 2] = col[2]
        arr[..., 3] = a * 200 * pulse
        img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
        d = ImageDraw.Draw(img)
        rng = random.Random(90 + f)
        for k in range(14):
            px = w / 2 + rng.uniform(-26, 26); py = h - rng.uniform(0, h * 0.9)
            r = rng.uniform(1.5, 3.5)
            d.ellipse([px - r, py - r, px + r, py + r], fill=(255, 246, 210, rng.randint(120, 230)))
        frames.append(img)
    return strip(frames)

def fx_projectiles():
    out = {}
    steel = (206, 210, 220); wood = (150, 122, 78)
    def arrow_tex(col_head=(206, 210, 220), glowc=None, name="arrow"):
        p = mk(48, 20, 0, 0, ss=2)
        p.capsule((4, 10), (38, 10), 3.0, wood, outline=(14, 10, 8), outline_w=0.8)
        p.poly([(47, 10), (36, 4), (39, 10), (36, 16)], col_head, outline=(14, 10, 8), width=1.0)
        p.line([(4, 10), (12, 3)], (200, 80, 70), 2.2); p.line([(4, 10), (12, 17)], (200, 80, 70), 2.2)
        if glowc:
            p.ellipse(36, 10, 9, 7, glowc + (120,))
        return p.finish()
    out["arrow"] = (arrow_tex(), 1, 0)
    out["arrow_fire"] = (arrow_tex((255, 170, 70), (255, 110, 30), "arrow_fire"), 1, 0)
    out["arrow_ice"] = (arrow_tex((170, 230, 255), (110, 190, 255), "arrow_ice"), 1, 0)
    out["arrow_poison"] = (arrow_tex((150, 230, 120), (90, 200, 80), "arrow_poison"), 1, 0)
    out["arrow_magic"] = (arrow_tex((220, 200, 255), (160, 130, 255), "arrow_magic"), 1, 0)
    out["arrow_light"] = (arrow_tex((255, 240, 150), (250, 220, 80), "arrow_light"), 1, 0)
    # javelin / quill / tooth
    p = mk(52, 16, 0, 0, ss=2)
    p.capsule((2, 8), (40, 8), 3.2, (176, 144, 90), outline=(14, 10, 8), outline_w=0.8)
    p.poly([(51, 8), (38, 3), (42, 8), (38, 13)], steel, outline=(14, 10, 8), width=1.0)
    out["javelin"] = (p.finish(), 1, 0)
    p = mk(36, 16, 0, 0, ss=2)
    p.capsule((2, 8), (30, 8), 4.0, (120, 90, 56), outline=(14, 10, 8), outline_w=0.8)
    p.poly([(35, 8), (26, 2), (29, 8), (26, 14)], (232, 220, 180), outline=(14, 10, 8), width=0.9)
    out["quill"] = (p.finish(), 1, 0)
    p = mk(30, 16, 0, 0, ss=2)
    p.poly([(2, 5), (26, 8), (2, 11)], (228, 222, 200), outline=(20, 16, 14), width=1.2)
    out["tooth"] = (p.finish(), 1, 0)
    p = mk(40, 20, 0, 0, ss=2)
    p.poly([(2, 10), (14, 3), (38, 10), (14, 17)], (228, 222, 200), outline=(20, 16, 14), width=1.6)
    p.line([(6, 10), (34, 10)], (160, 150, 130), 1.4)
    out["bone_spear"] = (p.finish(), 1, 0)
    p = mk(44, 20, 0, 0, ss=2)
    p.capsule((3, 10), (34, 10), 7.0, (255, 236, 160, 90))
    p.capsule((6, 10), (34, 10), 4.5, (255, 244, 200), outline=(180, 150, 60), outline_w=0.8)
    p.ellipse(36, 10, 8, 8, (255, 250, 220, 180))
    out["holy_bolt"] = (p.finish(), 1, 0)
    p = mk(44, 20, 0, 0, ss=2)
    p.ellipse(26, 10, 14, 8, (255, 240, 130, 140))
    pts = [(8, 10), (18, 4), (16, 9), (26, 8), (22, 14), (32, 12), (30, 16)]
    p.line(pts, (250, 240, 120), 2.6)
    p.line(pts, (255, 255, 230), 1.0)
    out["lightning_bolt"] = (p.finish(), 1, 0)
    # fireball & ice orb & poison bolt (4 frames)
    def orb_strip(w, h, cols, n=4, trail=True):
        frames = []
        for f in range(n):
            rng = random.Random(f * 7)
            p = mk(w, h, 0, 0, ss=2)
            cx, cy = w * 0.72, h / 2
            if trail:
                for k in range(5):
                    tx = cx - 8 - k * 6; ty = cy + math.sin(f + k) * 3
                    r = 9 - k * 1.4
                    p.ellipse(tx, ty, r * 1.5, r, cols[1] + (int(150 - k * 22),))
            p.ellipse(cx, cy, 11, 9, cols[1] + (220,))
            p.ellipse(cx, cy, 7.5, 6.5, cols[0] + (240,), outline=cols[2] + (200,), width=1.2)
            p.ellipse(cx - 2, cy - 2, 3, 2.6, (255, 255, 240))
            for k in range(4):
                a = rng.uniform(0, math.tau)
                p.ellipse(cx - 12 - rng.uniform(0, 12), cy + math.sin(a) * 6, 2, 2, cols[0] + (170,))
            frames.append(p.finish())
        return strip(frames)
    out["fireball"] = (orb_strip(56, 36, ((255, 220, 130), (255, 110, 30), (170, 40, 14))), 4, 12)
    out["ice_orb"] = (orb_strip(56, 36, ((230, 248, 255), (120, 190, 255), (50, 90, 150))), 4, 12)
    out["poison_orb"] = (orb_strip(56, 36, ((200, 250, 160), (80, 190, 70), (30, 90, 30))), 4, 12)
    out["magic_orb"] = (orb_strip(56, 36, ((240, 230, 255), (170, 130, 255), (80, 50, 160))), 4, 12)
    # meteor (rock)
    p = mk(64, 64, 0, 0, ss=2)
    p.ellipse(32, 36, 20, 20, (255, 130, 40, 100))
    pts = [(30, 10), (48, 18), (54, 34), (44, 52), (26, 56), (12, 42), (10, 24), (18, 12)]
    p.poly(pts, (74, 58, 52), outline=(16, 10, 8), width=2.0)
    p.poly([(30, 10), (48, 18), (40, 32), (26, 26)], (120, 92, 76))
    p.line([(18, 24), (36, 34), (40, 50)], (255, 130, 40), 2.2)
    p.line([(44, 20), (38, 32)], (255, 170, 70), 1.8)
    out["meteor"] = (p.finish(), 1, 0)
    # snowflake & leaf & spark & ember
    p = mk(14, 14, 7, 7, ss=3)
    for k in range(3):
        a = k * math.pi / 3
        dx, dy = math.cos(a) * 6, math.sin(a) * 6
        p.line([(-dx, -dy), (dx, dy)], (240, 248, 255), 1.4)
    out["snow"] = (p.finish(), 1, 0)
    p = mk(14, 14, 7, 7, ss=3)
    p.ellipse(0, 0, 5, 3, (120, 90, 40), outline=(40, 30, 16), width=0.8)
    out["leaf"] = (p.finish(), 1, 0)
    p = mk(16, 16, 8, 8, ss=3)
    p.ellipse(0, 0, 7, 7, (255, 240, 190, 110))
    p.ellipse(0, 0, 3.2, 3.2, (255, 252, 235))
    out["spark"] = (p.finish(), 1, 0)
    p = mk(8, 8, 4, 4, ss=3)
    p.ellipse(0, 0, 3.2, 3.2, (255, 170, 60, 150))
    p.ellipse(0, 0, 1.4, 1.4, (255, 240, 180))
    out["ember"] = (p.finish(), 1, 0)
    # blood decals
    for i in range(3):
        rng = random.Random(500 + i)
        p = mk(72, 44, 0, 0, ss=1)
        for k in range(rng.randint(4, 8)):
            x = 36 + rng.uniform(-22, 22); y = 22 + rng.uniform(-10, 10)
            rr = rng.uniform(4, 12)
            p.ellipse(x, y, rr, rr * 0.55, (74, 10, 10, rng.randint(150, 210)))
        for k in range(5):
            a = rng.uniform(0, math.tau)
            p.ellipse(36 + math.cos(a) * rng.uniform(16, 30), 22 + math.sin(a) * 9, rng.uniform(1.2, 3), rng.uniform(1, 2), (70, 8, 8, 190))
        out[f"blood_{i+1}"] = (p.finish(), 1, 0)
    # scorch mark
    p = mk(72, 44, 0, 0, ss=1)
    for k in range(6):
        rng = random.Random(70 + k)
        p.ellipse(36 + rng.uniform(-14, 14), 22 + rng.uniform(-6, 6), rng.uniform(12, 22), rng.uniform(6, 10), (10, 8, 8, 130))
    out["scorch"] = (p.finish(), 1, 0)
    # target ring / click marker
    def ring_strip(w, h, col, n=4, rx=24, ry=12):
        frames = []
        for f in range(n):
            p = mk(w, h, 0, 0, ss=2)
            cx, cy = w / 2, h / 2
            s = 1.0 - f * 0.16
            p.ellipse(cx, cy, rx * s, ry * s, None, outline=col + (int(220 - f * 45),), width=2.6)
            frames.append(p.finish())
        return strip(frames)
    out["click_ring"] = (ring_strip(64, 36, (220, 200, 150)), 4, 14)
    out["target_ring"] = (ring_strip(72, 40, (220, 60, 40), n=1, rx=28, ry=14), 1, 0)
    out["ally_ring"] = (ring_strip(72, 40, (80, 180, 240), n=1, rx=28, ry=14), 1, 0)
    return out

def build_fx(manifest):
    atlas = AtlasPacker(max_w=2048, pad=2)
    colors = {
        "glow_white": (255, 255, 255), "glow_fire": (255, 140, 50), "glow_blue": (90, 160, 255), "glow_green": (100, 230, 120),
        "glow_red": (255, 70, 50), "glow_purple": (180, 100, 255), "glow_gold": (255, 210, 110), "glow_cyan": (120, 230, 240),
    }
    for name, col in colors.items():
        atlas.add(name, radial_glow(128, col, 2.2, inner=0.12), 1, 0)
    atlas.add("shadow", shadow_ellipse((128, 56), 130), 1, 0)
    atlas.add("smoke", fx_smoke(48, 48, 4), 4, 6)
    atlas.add("fire_patch", fx_fire_patch(56, 56, 6), 6, 10)
    atlas.add("poison_cloud", fx_poison_cloud(128, 80, 6), 6, 6)
    atlas.add("explosion", fx_explosion(128, 128, 6), 6, 16)
    atlas.add("explosion_blue", fx_explosion(128, 128, 6, ((220, 240, 255), (110, 180, 255), (40, 70, 160))), 6, 16)
    atlas.add("explosion_green", fx_explosion(128, 128, 6, ((220, 250, 180), (110, 210, 80), (40, 110, 40))), 6, 14)
    atlas.add("ice_burst", fx_ice(128, 128, 5), 5, 14)
    atlas.add("burst_gold", fx_burst(160, 160, 8, (255, 200, 90)), 8, 16)
    atlas.add("burst_blue", fx_burst(160, 160, 8, (130, 190, 255)), 8, 16)
    atlas.add("burst_red", fx_burst(160, 160, 8, (255, 100, 70)), 8, 16)
    atlas.add("burst_green", fx_burst(160, 160, 8, (110, 220, 110)), 8, 16)
    atlas.add("burst_purple", fx_burst(160, 160, 8, (190, 120, 255)), 8, 16)
    atlas.add("aura_gold", fx_aura_ring(180, 90, 8, (255, 200, 90)), 8, 10)
    atlas.add("aura_blue", fx_aura_ring(180, 90, 8, (110, 170, 255)), 8, 10)
    atlas.add("aura_red", fx_aura_ring(180, 90, 8, (255, 90, 60)), 8, 10)
    atlas.add("aura_green", fx_aura_ring(180, 90, 8, (110, 230, 130)), 8, 10)
    atlas.add("aura_white", fx_aura_ring(180, 90, 8, (230, 230, 255)), 8, 10)
    atlas.add("pillar", fx_pillar(96, 260, 8, (255, 220, 130)), 8, 12)
    for name, (img, frames, fps) in fx_projectiles().items():
        atlas.add(name, img, frames, fps)
    img, regions = atlas.pack()
    save_img(img, "fx.png")
    fx = {}
    for name, reg in regions.items():
        r = dict(reg); r["file"] = "fx.png"
        fx[name] = r
    manifest["fx"] = fx
    save_manifest(manifest)
    print("fx atlas", img.size, len(fx))
    prev = Image.new("RGBA", img.size, (30, 28, 34, 255)); prev.alpha_composite(img)
    prev.save(os.path.join(ROOT, "shots", "preview_fx.png"))

if __name__ == "__main__":
    m = load_manifest()
    build_fx(m)
