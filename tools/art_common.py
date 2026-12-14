"""Shared helpers for the procedural art pipeline.

Everything in assets/gen is produced by these scripts from code only:
no downloaded images, no third-party art.
"""
import os, math, random, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GEN = os.path.join(ROOT, "assets", "gen")
os.makedirs(GEN, exist_ok=True)
MANIFEST_PATH = os.path.join(GEN, "manifest.json")

TILE_W, TILE_H = 128, 64

def load_manifest():
    if os.path.exists(MANIFEST_PATH):
        with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
            return json.load(f)
    return {}

def save_manifest(m):
    with open(MANIFEST_PATH, "w", encoding="utf-8") as f:
        json.dump(m, f, ensure_ascii=False, indent=1)

def save_img(img, name):
    p = os.path.join(GEN, name)
    img.save(p, optimize=True)
    return p

def font(name, size, index=0):
    paths = {
        "serif": "C:/Windows/Fonts/constan.ttf",
        "serif_b": "C:/Windows/Fonts/constanb.ttf",
        "georgia": "C:/Windows/Fonts/georgia.ttf",
        "georgia_b": "C:/Windows/Fonts/georgiab.ttf",
        "times_b": "C:/Windows/Fonts/timesbd.ttf",
        "palatino_b": "C:/Windows/Fonts/palab.ttf",
        "cn_serif": "C:/Windows/Fonts/NotoSerifSC-VF.ttf",
        "cn_song": "C:/Windows/Fonts/STSONG.TTF",
        "cn_sans": "C:/Windows/Fonts/msyh.ttc",
        "cn_sans_b": "C:/Windows/Fonts/msyhbd.ttc",
        "cn_kai": "C:/Windows/Fonts/simkai.ttf",
    }
    return ImageFont.truetype(paths[name], size, index=index)

# ----------------------------------------------------------------------------
# color utils
# ----------------------------------------------------------------------------
def c255(c, a=255):
    if len(c) == 4 and a == 255:
        a = c[3]
    return (int(max(0, min(255, c[0]))), int(max(0, min(255, c[1]))), int(max(0, min(255, c[2]))), int(a))

def shade(c, f):
    """f<1 darken, f>1 lighten (towards white)."""
    if f <= 1.0:
        return (int(c[0] * f), int(c[1] * f), int(c[2] * f))
    k = f - 1.0
    return (int(c[0] + (255 - c[0]) * k), int(c[1] + (255 - c[1]) * k), int(c[2] + (255 - c[2]) * k))

def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))

def hexc(s):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))

# ----------------------------------------------------------------------------
# noise helpers (numpy)
# ----------------------------------------------------------------------------
def value_noise(w, h, cells_x, cells_y, rng):
    """Smooth value noise in [0,1], tile-agnostic.  w,h output px."""
    g = rng.random((cells_y + 1, cells_x + 1)).astype(np.float32)
    # bilinear upsample to w,h
    gx = np.linspace(0, cells_x, w, endpoint=False)
    gy = np.linspace(0, cells_y, h, endpoint=False)
    x0 = np.floor(gx).astype(int); y0 = np.floor(gy).astype(int)
    fx = (gx - x0)[None, :]; fy = (gy - y0)[:, None]
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    a = g[y0][:, x0]; b = g[y0][:, x0 + 1]
    c = g[y0 + 1][:, x0]; d = g[y0 + 1][:, x0 + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy

def fbm(w, h, rng, octaves=4, base_x=4, base_y=2, gain=0.5):
    out = np.zeros((h, w), dtype=np.float32)
    amp = 1.0; total = 0.0; cx = base_x; cy = base_y
    for _ in range(octaves):
        out += value_noise(w, h, cx, cy, rng) * amp
        total += amp; amp *= gain; cx *= 2; cy *= 2
    return out / total

def diamond_mask(w=TILE_W, h=TILE_H):
    """Boolean mask of the iso diamond within a w*h tile (hard edges)."""
    ys, xs = np.mgrid[0:h, 0:w]
    p = (xs + 0.5 - w / 2) / (w / 2)
    q = (ys + 0.5 - h / 2) / (h / 2)
    return (np.abs(p) + np.abs(q)) <= 1.0 + 1e-6

def apply_diamond(arr_rgba, w=TILE_W, h=TILE_H):
    """arr_rgba: h x w x 4 uint8; zero alpha outside diamond."""
    m = diamond_mask(w, h)
    arr_rgba[~m, 3] = 0
    return arr_rgba

def noise_tile_image(arr_rgb, w=TILE_W, h=TILE_H):
    """arr_rgb: h x w x 3 float 0..255 -> RGBA PIL tile with diamond alpha."""
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[:, :, :3] = np.clip(arr_rgb, 0, 255).astype(np.uint8)
    out[:, :, 3] = 255
    apply_diamond(out, w, h)
    return Image.fromarray(out, "RGBA")

def outline_img(img, color=(8, 6, 8, 255), grow=1, soft=False):
    """Add a dark outline around opaque pixels."""
    alpha = img.split()[3]
    r = ImageFilter.MaxFilter(grow * 2 + 1) if not soft else ImageFilter.MaxFilter(grow * 2 + 1)
    grown = alpha.filter(r)
    # blur a little so the outline isn't blocky
    if soft:
        grown = grown.filter(ImageFilter.GaussianBlur(grow * 0.6))
        grown = grown.point(lambda v: 255 if v > 90 else 0)
    edge = ImageChops.subtract(grown, alpha)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    solid = Image.new("RGBA", img.size, color)
    out.paste(solid, (0, 0), edge)
    out.alpha_composite(img)
    return out

def shadow_ellipse(size=(96, 40), alpha=120):
    w, h = size
    ys, xs = np.mgrid[0:h, 0:w]
    p = (xs + 0.5 - w / 2) / (w / 2)
    q = (ys + 0.5 - h / 2) / (h / 2)
    d = np.sqrt(p * p + q * q)
    a = np.clip(1 - d, 0, 1) ** 1.5 * alpha
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[:, :, 3] = a.astype(np.uint8)
    return Image.fromarray(out, "RGBA")

def radial_glow(size=128, color=(255, 180, 80), power=2.0, inner=0.0):
    w = h = size
    ys, xs = np.mgrid[0:h, 0:w]
    p = (xs + 0.5 - w / 2) / (w / 2)
    q = (ys + 0.5 - h / 2) / (h / 2)
    d = np.sqrt(p * p + q * q)
    a = np.clip(1 - d, 0, 1) ** power
    if inner > 0:
        a = np.clip(a + np.clip(1 - d / inner, 0, 1) ** 1.5, 0, 1)
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[:, :, 0] = color[0]; out[:, :, 1] = color[1]; out[:, :, 2] = color[2]
    out[:, :, 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")

# ----------------------------------------------------------------------------
# atlas packing (shelf packer)
# ----------------------------------------------------------------------------
class AtlasPacker:
    def __init__(self, max_w=2048, pad=2):
        self.max_w = max_w; self.pad = pad
        self.items = []  # (name, img, frames)
        self.w = 0; self.h = 0
    def add(self, name, img, frames=1, fps=0):
        self.items.append((name, img, frames, fps))
    def pack(self):
        # sort by height desc
        order = sorted(self.items, key=lambda it: -it[1].size[1])
        x = 0; y = 0; shelf_h = 0
        placed = []
        for name, img, frames, fps in order:
            w, h = img.size
            if x + w > self.max_w:
                x = 0; y += shelf_h + self.pad; shelf_h = 0
            placed.append((name, img, x, y, frames, fps))
            x += w + self.pad
            shelf_h = max(shelf_h, h)
        self.w = max(p[4] if False else max(px + im.size[0] for _, im, px, py, _, _ in placed), 1)
        self.h = y + shelf_h
        W = 1
        while W < self.w: W *= 2
        H = 1
        while H < self.h: H *= 2
        atlas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        regions = {}
        for name, img, px, py, frames, fps in placed:
            atlas.paste(img, (px, py))
            regions[name] = {"x": px, "y": py, "w": img.size[0], "h": img.size[1], "frames": frames, "fps": fps}
        return atlas, regions

# ----------------------------------------------------------------------------
# generic pixel canvas with supersampling (used for characters/props)
# ----------------------------------------------------------------------------
class Pen:
    """Supersampled PIL drawing wrapper.
    Coordinates are given in final pixel space; origin is translated by (ox, oy)
    and scaled by ss.  y grows downwards like screen space.
    """
    def __init__(self, w, h, ox, oy, ss=3, bg=(0, 0, 0, 0)):
        self.w = w; self.h = h; self.ox = ox; self.oy = oy; self.ss = ss
        self.img = Image.new("RGBA", (w * ss, h * ss), bg)
        self.d = ImageDraw.Draw(self.img)

    def _t(self, pts):
        return [((self.ox + x) * self.ss, (self.oy + y) * self.ss) for x, y in pts]

    def poly(self, pts, fill, outline=None, width=1):
        p = self._t(pts)
        if fill is not None:
            self.d.polygon(p, fill=c255(fill))
        if outline is not None:
            self.d.line(p + [p[0]], fill=c255(outline), width=max(1, int(width * self.ss)), joint="curve")

    def ellipse(self, cx, cy, rx, ry, fill, outline=None, width=1):
        box = [((self.ox + cx - rx) * self.ss, (self.oy + cy - ry) * self.ss),
               ((self.ox + cx + rx) * self.ss, (self.oy + cy + ry) * self.ss)]
        self.d.ellipse(box, fill=c255(fill) if fill is not None else None, outline=c255(outline) if outline is not None else None,
                       width=max(1, int(round(width * self.ss))))

    def line(self, pts, fill, width=1, joint="curve"):
        p = self._t(pts)
        self.d.line(p, fill=c255(fill), width=max(1, int(round(width * self.ss))), joint=joint)

    def arc(self, x0, y0, x1, y1, start, end, fill, width=1.0, outline=None, outline_width=0.0):
        box = [(self.ox + x0) * self.ss, (self.oy + y0) * self.ss, (self.ox + x1) * self.ss, (self.oy + y1) * self.ss]
        box = [int(round(v)) for v in box]
        w = max(1, int(round(width * self.ss)))
        if outline is not None and outline_width > 0:
            ow = max(1, int(round(outline_width * self.ss)))
            self.d.arc(box, start, end, fill=c255(outline), width=w + ow * 2)
        self.d.arc(box, start, end, fill=c255(fill), width=w)

    def capsule(self, *args, outline=None, outline_w=1.0):
        """A thick limb segment with round ends.
        Accepts either (a_xy, b_xy, width, fill) or (x1, y1, x2, y2, width, fill).
        """
        if isinstance(args[0], (tuple, list)):
            (x1, y1), (x2, y2), w, fill = args[0], args[1], args[2], args[3]
        else:
            x1, y1, x2, y2, w, fill = args[:6]
        dx, dy = x2 - x1, y2 - y1
        L = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / L, dx / L
        r = w / 2
        pts = [(x1 + nx * r, y1 + ny * r), (x2 + nx * r, y2 + ny * r),
               (x2 - nx * r, y2 - ny * r), (x1 - nx * r, y1 - ny * r)]
        if outline is not None:
            ow = outline_w
            self.ellipse(x1, y1, r + ow, r + ow, outline)
            self.ellipse(x2, y2, r + ow, r + ow, outline)
            self.poly([(x + (nx * ow if i < 2 else -nx * ow), y + (ny * ow if i < 2 else -ny * ow)) for i, (x, y) in enumerate(pts)], outline)
        self.ellipse(x1, y1, r, r, fill)
        self.ellipse(x2, y2, r, r, fill)
        self.poly(pts, fill)
        # subtle highlight along one side
        hi = shade(fill, 1.18)
        self.line([(x1 + nx * r * 0.25, y1 + ny * r * 0.25), (x2 + nx * r * 0.25, y2 + ny * r * 0.25)], hi, max(0.7, w * 0.16))

    def finish(self):
        return self.img.resize((self.w, self.h), Image.LANCZOS)
