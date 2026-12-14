"""Procedural character sprite atlases: heroes, NPCs, monsters.

Frames are rendered with a small 2D rig (Pen at 3x supersampling) in 5 unique
facing directions; the game mirrors them for the remaining 3 directions.
Atlas: columns = 4 frames, rows = anim x dir.
"""
import math, os, random
import numpy as np
from PIL import Image
from art_common import *

FW, FH = 104, 120
FOOT_X, FOOT_Y = 52, 112
DIRS = [("S", 0.0, 1.0), ("SE", 0.707, 0.707), ("E", 1.0, 0.0), ("NE", 0.707, -0.707), ("N", 0.0, -1.0)]
ANIMS = [("idle", 2, 3.0), ("hit", 1, 6.0), ("walk", 4, 8.0), ("attack", 4, 9.0), ("cast", 2, 6.0)]

# ---------------------------------------------------------------------------
# vector helpers
# ---------------------------------------------------------------------------
def vadd(a, b): return (a[0] + b[0], a[1] + b[1])
def vsub(a, b): return (a[0] - b[0], a[1] - b[1])
def vmul(a, s): return (a[0] * s, a[1] * s)
def vlerp(a, b, t): return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
def vlen(a): return math.hypot(a[0], a[1])
def vnorm(a):
    l = vlen(a) or 1.0
    return (a[0] / l, a[1] / l)
def vperp(a): return (-a[1], a[0])
def vdir(ang): return (math.cos(ang), math.sin(ang))

# ---------------------------------------------------------------------------
# weapons & shields
# ---------------------------------------------------------------------------
def draw_weapon(p, kind, hand, ang, L, pal, glow_amt=0.0):
    d = vdir(ang); n = vperp(d)
    out = (12, 9, 10)
    metal = pal.get("metal", (176, 180, 190)); metal_d = shade(metal, 0.6); metal_l = shade(metal, 1.3)
    wood = pal.get("wood", (92, 66, 40)); wood_l = shade(wood, 1.22); wood_d = shade(wood, 0.62)
    glow = pal.get("glow", (255, 200, 90))
    if kind == "none" or kind is None:
        return
    if kind == "sword" or kind == "greatsword" or kind == "rustysword":
        if kind == "rustysword":
            metal = (150, 132, 108); metal_d = (86, 70, 54); metal_l = (196, 178, 148)
        w = max(2.2, L * 0.062)
        if kind == "greatsword": w *= 1.35
        hilt = vadd(hand, vmul(d, L * 0.14))
        tip = vadd(hand, vmul(d, L))
        base1 = vadd(hilt, vmul(n, w)); base2 = vsub(hilt, vmul(n, w))
        tip1 = vadd(vadd(hand, vmul(d, L * 0.90)), vmul(n, w * 0.25)); tip2 = vadd(vadd(hand, vmul(d, L * 0.90)), vmul(n, -w * 0.25))
        blade = [base1, tip1, tip, tip2, base2]
        p.poly(blade, metal, outline=out, width=1.2)
        p.poly([base1, tip1, tip, vadd(hand, vmul(d, L * 0.6))], metal_l)
        p.line([vadd(hand, vmul(d, L * 0.2)), tip], metal_d, 1.2)
        # guard & grip
        gpos = vadd(hand, vmul(d, L * 0.12))
        p.capsule(vadd(gpos, vmul(n, L * 0.11)), vsub(gpos, vmul(n, L * 0.11)), max(2.4, L * 0.045), metal_d, outline=out, outline_w=1.0)
        p.capsule(vsub(hand, vmul(d, L * 0.10)), vadd(hand, vmul(d, L * 0.10)), max(2.2, L * 0.05), wood_d, outline=out, outline_w=0.9)
        p.ellipse(*vsub(hand, vmul(d, L * 0.13)), max(1.6, L * 0.035), max(1.6, L * 0.035), metal, outline=out, width=1.0)
        if glow_amt > 0:
            p.line([vadd(hilt, vmul(d, L * 0.06)), tip], glow + (170,), max(1.2, w * 0.35))
    elif kind == "axe" or kind == "greataxe":
        if kind == "greataxe": L *= 1.08
        shaft_top = vadd(hand, vmul(d, L * 0.92)); shaft_bot = vsub(hand, vmul(d, L * 0.12))
        p.capsule(shaft_bot, shaft_top, max(2.6, L * 0.055), wood, outline=out, outline_w=1.0)
        p.line([shaft_bot, shaft_top], wood_l, max(0.8, L * 0.014))
        hd = vadd(hand, vmul(d, L * 0.80)); e = L * 0.24
        blade = [vadd(hd, vmul(n, L * 0.02)), vadd(vadd(hd, vmul(n, e)), vmul(d, L * 0.12)),
                 vadd(vadd(hd, vmul(n, e * 1.25)), vmul(d, -L * 0.02)),
                 vadd(vadd(hd, vmul(n, e * 0.8)), vmul(d, -L * 0.14)), vsub(hd, vmul(n, L * 0.02))]
        p.poly(blade, metal, outline=out, width=1.4)
        p.line([vadd(hd, vmul(n, e * 0.9)), vadd(hd, vmul(n, L * 0.01))], metal_l, max(1.0, L * 0.02))
        # back spike
        p.poly([vsub(hd, vmul(n, L * 0.02)), vadd(vsub(hd, vmul(n, e * 0.45)), vmul(d, L * 0.06)), vadd(hd, vmul(d, L * 0.04))], metal_d, outline=out, width=1.0)
    elif kind == "mace" or kind == "club" or kind == "hammer":
        top = vadd(hand, vmul(d, L * 0.86)); bot = vsub(hand, vmul(d, L * 0.12))
        p.capsule(bot, top, max(2.6, L * 0.06), wood, outline=out, outline_w=1.0)
        if kind == "club":
            p.ellipse(top[0], top[1], L * 0.10, L * 0.13, wood, outline=out, width=1.4)
            p.ellipse(top[0] - L * 0.02, top[1] - L * 0.03, L * 0.04, L * 0.05, wood_l)
        else:
            r = L * 0.115
            pts = []
            for k in range(10):
                rr = r * (1.35 if k % 2 == 0 else 0.8)
                a = k * math.pi / 5
                pts.append((top[0] + math.cos(a) * rr, top[1] + math.sin(a) * rr))
            p.poly(pts, metal, outline=out, width=1.4)
            p.ellipse(top[0], top[1], r * 0.72, r * 0.72, metal_l if kind == "hammer" else metal)
            if kind == "hammer":
                p.poly([(top[0] - r * 1.5, top[1] - r * 0.9), (top[0] + r * 1.2, top[1] - r * 0.9), (top[0] + r * 1.2, top[1] + r * 0.3), (top[0] - r * 1.5, top[1] + r * 0.3)], metal, outline=out, width=1.4)
                p.ellipse(top[0], top[1], r * 0.25, r * 0.25, metal_l)
    elif kind == "dagger":
        w = max(2.0, L * 0.09)
        hilt = vadd(hand, vmul(d, L * 0.12)); tip = vadd(hand, vmul(d, L))
        p.poly([vadd(hilt, vmul(n, w)), tip, vsub(hilt, vmul(n, w))], metal, outline=out, width=1.1)
        p.line([hilt, tip], metal_l, max(0.8, w * 0.5))
        p.capsule(vadd(hand, vmul(n, w * 1.5)), vsub(hand, vmul(n, w * 1.5)), 2.0, metal_d, outline=out, outline_w=0.8)
    elif kind == "spear" or kind == "javelin":
        top = vadd(hand, vmul(d, L * 1.0)); bot = vsub(hand, vmul(d, L * 0.45 if kind == "spear" else 0.15))
        p.capsule(bot, top, max(2.0, L * 0.035), wood, outline=out, outline_w=0.9)
        p.line([bot, top], wood_l, max(0.7, L * 0.012))
        bl = L * 0.20
        p.poly([vadd(top, vmul(n, bl * 0.22)), vadd(top, vmul(d, bl * 0.75)), vsub(top, vmul(n, bl * 0.22)), vsub(top, vmul(d, bl * 0.1))], metal, outline=out, width=1.1)
        p.line([top, vadd(top, vmul(d, bl * 0.7))], metal_l, 1.0)
    elif kind == "staff":
        top = vadd(hand, vmul(d, L * 0.86)); bot = vsub(hand, vmul(d, L * 0.42))
        p.capsule(bot, top, max(2.4, L * 0.045), wood, outline=out, outline_w=1.0)
        p.line([bot, top], wood_l, max(0.8, L * 0.012))
        # head ornament
        hd = vadd(hand, vmul(d, L * 0.90))
        p.ellipse(hd[0], hd[1], L * 0.075, L * 0.075, glow, outline=out, width=1.2)
        p.ellipse(hd[0] - L * 0.02, hd[1] - L * 0.02, L * 0.03, L * 0.03, shade(glow, 1.4))
        for s in (-1, 1):
            tip = vadd(hd, vadd(vmul(d, L * 0.10), vmul(n, s * L * 0.09)))
            p.capsule(hd, tip, max(1.6, L * 0.03), wood_d, outline=out, outline_w=0.8)
    elif kind == "wand":
        top = vadd(hand, vmul(d, L * 0.8)); bot = vsub(hand, vmul(d, L * 0.2))
        p.capsule(bot, top, max(2.0, L * 0.07), wood, outline=out, outline_w=0.9)
        hd = vadd(hand, vmul(d, L * 0.9))
        p.ellipse(hd[0], hd[1], L * 0.12, L * 0.12, glow, outline=out, width=1.1)
        p.ellipse(hd[0], hd[1], L * 0.05, L * 0.05, shade(glow, 1.5))
    elif kind == "bow":
        # bow drawn along perpendicular; `hand` is grip, d is facing direction
        tip_a = vadd(vadd(hand, vmul(n, L * 0.5)), vmul(d, -L * 0.10))
        tip_b = vadd(vsub(hand, vmul(n, L * 0.5)), vmul(d, -L * 0.10))
        mid = vadd(hand, vmul(d, -L * 0.22))
        p.line([tip_a, vlerp(tip_a, mid, 0.5), mid], wood, max(2.4, L * 0.035), joint="curve")
        p.line([mid, vlerp(tip_b, mid, 0.5), tip_b], wood, max(2.4, L * 0.035), joint="curve")
        p.line([vlerp(tip_a, mid, 0.5), mid], wood_l, max(1.0, L * 0.012))
        p.capsule(tip_a, tip_b, 1.2, (220, 214, 196))
        return (tip_a, tip_b)
    elif kind == "claw":
        for k in range(3):
            a2 = ang + (k - 1) * 0.28
            d2 = vdir(a2); tip = vadd(hand, vmul(d2, L * 0.62))
            p.capsule(hand, tip, max(2.0, L * 0.055), (224, 214, 190) if not pal.get("claw_dark") else (60, 50, 52), outline=out, outline_w=0.9)
            p.ellipse(tip[0], tip[1], 1.8, 1.8, (240, 236, 220))
    return None

def draw_shield(p, kind, center, size, pal, lat, face):
    out = (12, 9, 10)
    col = pal.get("shield", pal.get("primary", (120, 60, 50)))
    trim = pal.get("shield_trim", pal.get("metal", (180, 160, 100)))
    if kind == "round":
        p.ellipse(center[0], center[1], size * 0.5, size * 0.55, col, outline=out, width=2.0)
        p.ellipse(center[0], center[1], size * 0.34, size * 0.38, shade(col, 1.22))
        p.ellipse(center[0], center[1], size * 0.55, size * 0.60, None, outline=trim, width=1.6)
        p.ellipse(center[0], center[1], size * 0.13, size * 0.15, trim, outline=out, width=1.0)
        p.arc(center[0] - size * 0.4, center[1] - size * 0.45, center[0] + size * 0.4, center[1] + size * 0.45,
              200, 320, shade(col, 1.35), width=2.0)
    elif kind == "kite":
        top = (center[0], center[1] - size * 0.6); bot = (center[0], center[1] + size * 0.7)
        pts = [vadd(top, vmul(lat, -size * 0.48)), vadd(top, vmul(lat, size * 0.48)),
               vadd(center, vmul(lat, size * 0.42) + (0, size * 0.20)), bot,
               vadd(center, vmul(lat, -size * 0.42) + (0, size * 0.20))]
        p.poly(pts, col, outline=out, width=2.0)
        p.poly([vadd(top, vmul(lat, -size * 0.48)), vadd(top, vmul(lat, 0.0)), bot, vadd(center, vmul(lat, -size * 0.1) + (0, size * 0.2))], shade(col, 0.85))
        p.line([top, bot], trim, 2.2)
        p.line([vadd(center, vmul(lat, -size * 0.34) + (0, size * 0.02)), vadd(center, vmul(lat, size * 0.34) + (0, size * 0.02))], trim, 2.2)
        p.ellipse(center[0], center[1], size * 0.08, size * 0.08, trim, outline=out, width=0.8)
        p.line([pts[0], pts[1]], trim, 2.0)
    else:  # buckler
        p.ellipse(center[0], center[1], size * 0.42, size * 0.46, col, outline=out, width=1.8)
        p.ellipse(center[0], center[1], size * 0.42, size * 0.46, None, outline=trim, width=1.6)
        p.ellipse(center[0], center[1], size * 0.12, size * 0.13, trim, outline=out, width=1.0)

# ---------------------------------------------------------------------------
# humanoid rig
# ---------------------------------------------------------------------------
def draw_humanoid(p, cfg, dir_idx, anim, frame, nframes):
    name, fx, fy = DIRS[dir_idx]
    pal = cfg["pal"]
    H = float(cfg.get("height", 84.0))
    bulk = float(cfg.get("bulk", 1.0))
    outfit = cfg.get("outfit", "leather")
    weapon = cfg.get("weapon", "sword")
    offhand = cfg.get("offhand", None)
    headgear = cfg.get("headgear", "none")
    hairstyle = cfg.get("hair", "short")
    hunch = float(cfg.get("hunch", 0.0))
    cape = cfg.get("cape", None)
    wings = cfg.get("wings", None)
    horns = cfg.get("horns", None)
    tail = cfg.get("tail", None)
    atk_style = cfg.get("atk_style", "melee")
    scale_ws = cfg.get("weapon_scale", 1.0)
    legs_style = cfg.get("legs", "normal")
    shield_size = cfg.get("shield_size", 0.30)

    skin = pal.get("skin", (214, 168, 130)); skin_d = shade(skin, 0.70); skin_l = shade(skin, 1.16)
    primary = pal.get("primary", (100, 60, 40)); primary_d = pal.get("primary_d", shade(primary, 0.66)); primary_l = pal.get("primary_l", shade(primary, 1.2))
    secondary = pal.get("secondary", (70, 52, 36)); secondary_d = shade(secondary, 0.66); secondary_l = shade(secondary, 1.2)
    metal = pal.get("metal", (160, 162, 172)); metal_d = shade(metal, 0.6); metal_l = shade(metal, 1.3)
    hair = pal.get("hair", (44, 32, 24)); hair_l = shade(hair, 1.28)
    glow = pal.get("glow", (255, 200, 90))
    wood = pal.get("wood", (92, 66, 40))
    bone = pal.get("bone", (208, 200, 180)); bone_d = shade(bone, 0.6); bone_l = shade(bone, 1.2)
    out = (12, 9, 10)
    is_skeleton = (outfit == "skeleton")

    # --- metrics -----------------------------------------------------------
    if legs_style == "beast":
        leg_len = H * 0.42; torso_len = H * 0.31
    else:
        leg_len = H * 0.46; torso_len = H * 0.30
    sh_half = H * 0.15 * bulk
    hip_half = H * 0.075 * bulk
    head_r = H * 0.088 * (1.15 if cfg.get("big_head") else 1.0)
    arm_w = H * 0.062 * min(bulk, 1.3) * (0.72 if is_skeleton else 1.0)
    leg_w = H * 0.085 * bulk * (0.75 if is_skeleton else 1.0)
    # screen-space lateral axis; profile views get a horizontal bias so the body
    # keeps width when the true lateral axis would be almost vertical
    lat = (fy + 0.45 * fx * (1.0 - abs(fy)), -fx * 0.55)
    face = (fx, fy)
    latn = vnorm(lat) if vlen(lat) > 1e-4 else (0.0, 0.0)

    # --- pose --------------------------------------------------------------
    phase = 0.0
    bob = 0.0
    sw = 0.0
    stance = 0.0
    if anim == "walk":
        phase = frame / 4.0 * math.tau
        bob = -abs(math.sin(phase)) * H * 0.016
    elif anim == "idle":
        bob = math.sin(frame / 2.0 * math.tau) * H * 0.006
    elif anim == "attack":
        sw = [0.30, 0.74, 1.0, 0.46][frame % 4]
    elif anim == "hit":
        stance = 1.0

    hip_c = (0.0, -leg_len + bob)
    if stance > 0:
        hip_c = (hip_c[0] - face[0] * H * 0.02, hip_c[1])
    sh_c = (hip_c[0] + face[0] * H * 0.03 * hunch - (face[0] * H * 0.055 if stance > 0 else 0),
            hip_c[1] - torso_len + hunch * H * 0.035 + (H * 0.01 if stance > 0 else 0))
    head_c = (sh_c[0] + face[0] * head_r * (0.28 + 0.9 * hunch), sh_c[1] - head_r * 1.32)
    if stance > 0:
        head_c = (head_c[0] - face[0] * head_r * 0.3, head_c[1] + head_r * 0.12)

    # --- feet --------------------------------------------------------------
    if anim == "walk":
        sA = math.sin(phase); step_len = H * (0.16 if legs_style != "beast" else 0.13)
        liftA = max(0.0, math.cos(phase)) * H * 0.085
        liftB = max(0.0, -math.cos(phase)) * H * 0.085
        footA = (lat[0] * hip_half * 0.9 + face[0] * step_len * sA, lat[1] * hip_half * 0.9 + face[1] * step_len * sA * 0.65 - liftA)
        footB = (-lat[0] * hip_half * 0.9 - face[0] * step_len * sA, -lat[1] * hip_half * 0.9 - face[1] * step_len * sA * 0.65 - liftB)
    else:
        stance_w = H * (0.03 if anim == "attack" else 0.012)
        footA = (lat[0] * hip_half * 1.05 + face[0] * stance_w, lat[1] * hip_half * 1.05 + face[1] * stance_w * 0.6)
        footB = (-lat[0] * hip_half * 1.05 - face[0] * stance_w * 0.4, -lat[1] * hip_half * 1.05 - face[1] * stance_w * 0.24)
    hipA = vadd(hip_c, vmul(lat, hip_half)); hipB = vsub(hip_c, vmul(lat, hip_half))
    legs = [(hipA, footA, 1), (hipB, footB, -1)]

    # --- wings (behind everything) ----------------------------------------
    if wings:
        wcol = pal.get("wing", (72, 44, 40)); wcol_d = shade(wcol, 0.6); wcol_l = shade(wcol, 1.2)
        flap = 0.0
        if anim in ("walk", "cast", "attack"):
            flap = math.sin(phase if anim == "walk" else (frame / max(1, nframes - 1)) * math.tau) * 0.35
        base = vadd(sh_c, (0, H * 0.04))
        for s in (-1, 1):
            ax = (latn[0] * s if vlen(lat) > 0.05 else (s * 1.0)) * 1.0
            up = -1.0 + flap * 0.2
            root = vadd(base, (ax * H * 0.05, 0))
            joint = vadd(root, (ax * H * 0.22, up * H * 0.20))
            tip1 = vadd(joint, (ax * H * 0.34, up * H * 0.26 - H * 0.04))
            tip2 = vadd(joint, (ax * H * 0.36, H * 0.05 + up * H * 0.10))
            tip3 = vadd(joint, (ax * H * 0.22, H * 0.20))
            p.poly([root, joint, tip1, vlerp(tip1, tip2, 0.5), tip2, tip3, vadd(root, (ax * H * 0.08, H * 0.14))], wcol, outline=out, width=1.6)
            # membrane shading & finger bones
            p.line([root, joint, tip1], wcol_l, max(1.5, H * 0.022))
            p.line([joint, vlerp(tip1, tip2, 0.5)], wcol_l, max(1.2, H * 0.016))
            p.line([joint, tip2], wcol_l, max(1.2, H * 0.016))
            p.line([joint, tip3], wcol_d, max(1.2, H * 0.016))
            p.poly([joint, tip1, vlerp(tip1, tip2, 0.5), joint], wcol_d)

    # --- cape --------------------------------------------------------------
    if cape:
        ccol = cape[0] if isinstance(cape, (tuple, list)) and isinstance(cape[0], (tuple, list)) else cape
        if isinstance(ccol, (tuple, list)) and len(ccol) == 3 and isinstance(ccol[0], int):
            c_d = shade(ccol, 0.6); c_l = shade(ccol, 1.2)
        else:
            ccol = (90, 30, 30); c_d = shade(ccol, 0.6); c_l = shade(ccol, 1.2)
        sway = math.sin(phase) * H * 0.035 if anim == "walk" else 0.0
        topL = vadd(sh_c, vmul(lat, -sh_half * 1.02)); topR = vadd(sh_c, vmul(lat, sh_half * 1.02))
        botY = hip_c[1] + leg_len * (0.92 if outfit != "robe" else 1.0)
        flare = H * 0.10
        p.poly([topL, topR, vadd((topR[0] + lat[0] * flare + sway, botY), (lat[1] * flare * 0.4, 0)),
                vadd((sway * 0.4, botY + H * 0.01), (0, 0)),
                (topL[0] - lat[0] * flare + sway, botY + lat[1] * flare * 0.4)], ccol, outline=out, width=1.8)
        p.poly([topL, vadd((topL[0] + lat[0] * 0.03, 0), (sh_c[0] - topL[0], 0) and (0, 0)), (vlerp(topL, (topL[0] - lat[0] * flare + sway, botY), 0.6)), (topL[0] - lat[0] * flare * 0.55 + sway, botY - H * 0.01)], c_l)
        p.line([vadd(vlerp(topL, topR, 0.5), (0, H * 0.02)), (sway * 0.5, botY - H * 0.02)], c_d, max(1.2, H * 0.016))
        # collar
        p.capsule(topL, topR, max(2.4, H * 0.045), c_d, outline=out, outline_w=1.0)

    # --- tail --------------------------------------------------------------
    if tail:
        tcol = pal.get("tail", skin); tcol_d = shade(tcol, 0.6)
        rootp = vsub(hip_c, vmul(face, H * 0.03)); rootp = (rootp[0] - lat[0] * hip_half * 0.6, rootp[1] + H * 0.02)
        pts = [rootp]
        for k in range(1, 6):
            t = k / 5
            pts.append((rootp[0] - face[0] * H * 0.20 * t * (1.2) - lat[0] * H * 0.14 * t + math.sin(phase + k * 0.8) * H * 0.03,
                        rootp[1] + H * 0.05 * t + math.sin(k * 0.9) * H * 0.04 - H * 0.10 * t * t))
        for k in range(len(pts) - 1):
            p.capsule(pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1], max(1.5, H * 0.055 * (1 - k / 7)), skin if k % 2 == 0 else tcol, outline=out, outline_w=1.0)
        tip = pts[-1]
        p.poly([vadd(tip, (H * 0.05, -H * 0.02)), vadd(tip, (-H * 0.01, H * 0.03)), vadd(tip, (H * 0.0, -H * 0.02))], tcol_d)

    # --- draw legs ---------------------------------------------------------
    for (hip, foot, side) in sorted(legs, key=lambda L: L[0][1] + L[1][1]):
        lift = max(0.0, -foot[1]) if anim == "walk" else 0.0
        knee = vlerp(hip, foot, 0.52)
        knee = (knee[0] + face[0] * H * 0.035, knee[1] + (0, 0)[1] - lift * 0.25 + H * 0.006)
        if legs_style == "robe":
            # mostly hidden: just dark boots
            p.capsule(knee, foot, leg_w * 0.5, secondary_d, outline=out, outline_w=1.0)
            p.ellipse(foot[0] + face[0] * H * 0.015, foot[1], H * 0.055, H * 0.028, secondary_d, outline=out, width=1.1)
            continue
        if is_skeleton:
            thigh_col, shin_col, boot_col = bone, bone, bone_d
            p.capsule(hip[0], hip[1], knee[0], knee[1], leg_w * 0.42, thigh_col, outline=out, outline_w=1.0)
            p.capsule(knee[0], knee[1], foot[0], foot[1] - H * 0.02, leg_w * 0.36, shin_col, outline=out, outline_w=1.0)
            p.ellipse(knee[0], knee[1], leg_w * 0.3, leg_w * 0.3, bone_l, outline=out, width=0.9)
            p.capsule(foot[0] - face[0] * H * 0.015, foot[1], foot[0] + face[0] * H * 0.04, foot[1], leg_w * 0.4, boot_col, outline=out, outline_w=1.0)
            continue
        if outfit in ("bare", "beast") and cfg.get("kilt", True) and not cfg.get("trousers", False):
            thigh_col = skin if legs_style != "beast" else pal.get("fur", skin)
            shin_col = skin if legs_style != "beast" else pal.get("fur", skin)
            boot_col = secondary_d
        elif legs_style == "beast":
            thigh_col = pal.get("fur", (110, 90, 66)); shin_col = thigh_col; boot_col = pal.get("hoof", (42, 34, 28))
        else:
            thigh_col = primary if outfit in ("plate",) else secondary
            shin_col = (metal_d if outfit == "plate" else secondary_d) if not cfg.get("bare_legs") else skin
            boot_col = secondary_d if outfit != "plate" else metal_d
        if outfit == "leather" or outfit == "rags":
            thigh_col = secondary; shin_col = secondary_d; boot_col = shade(secondary_d, 0.7)
        p.capsule(hip[0], hip[1], knee[0], knee[1], leg_w, thigh_col, outline=out, outline_w=1.1)
        hl = shade(thigh_col, 1.15) if outfit != "bare" else skin_l
        p.line([vadd(hip, vmul(lat, 0.012 * H)), vadd(knee, vmul(lat, 0.012 * H))], hl, max(0.8, leg_w * 0.14))
        if legs_style == "beast":
            # digitigrade bend
            hock = vadd(foot, (-face[0] * H * 0.03 - lat[0] * 0.0, -H * 0.06))
            p.capsule(knee[0], knee[1], hock[0], hock[1], leg_w * 0.8, shin_col, outline=out, outline_w=1.0)
            p.ellipse(foot[0] + face[0] * H * 0.02, foot[1] - H * 0.012, H * 0.045, H * 0.028, boot_col, outline=out, width=1.1)
        else:
            p.capsule(knee[0], knee[1], foot[0], foot[1] - H * 0.025, leg_w * 0.82, shin_col, outline=out, outline_w=1.0)
            # boot
            bc = boot_col if cfg.get("boots", True) else shin_col
            p.ellipse(foot[0] + face[0] * H * 0.018, foot[1] - H * 0.012, H * 0.058, H * 0.032, bc, outline=out, width=1.2)
            if cfg.get("boots", True):
                p.capsule(vadd(foot, (0, -H * 0.09)), vadd(foot, (0, -H * 0.025)), leg_w * 0.86, bc, outline=out, outline_w=1.0)
    # --- robe skirt --------------------------------------------------------
    if outfit == "robe":
        sway = math.sin(phase) * H * 0.03 if anim == "walk" else 0.0
        topL = vadd(hip_c, vmul(lat, -hip_half * 1.05)) 
        topR = vadd(hip_c, vmul(lat, hip_half * 1.05))
        hem_y = -H * 0.035
        hemL = (-lat[0] * hip_half * 1.55 + sway * 0.6 + fx * H * 0.01, hem_y + lat[1] * 0.6)
        hemR = (lat[0] * hip_half * 1.55 + sway * 0.6 + fx * H * 0.01, hem_y - lat[1] * 0.6 + 0)
        p.poly([topL, topR, hemR, (hemR[0] - lat[0] * hip_half * 0.55, hem_y + (0, 0)[1] + H * 0.008), hemL], primary, outline=out, width=1.8)
        p.poly([topL, vadd(vlerp(topL, topR, 0.45), (0, 0)), vlerp((vadd(topL, topR)[0] * 0.5, hem_y), (topL[0] * 0.5, hem_y), 0.0) if False else (vlerp(topL, topR, 0.45)[0] + lat[0] * H * 0.02 + sway * 0.3, hem_y), hemL], primary_l)
        p.line([(sh_c[0] + sway * 0.5, hip_c[1] + H * 0.04), (hemL[0] * 0.35 + hemR[0] * 0.65, hem_y - H * 0.005)], primary_d, max(1.4, H * 0.02))
        p.line([hemL, vadd(topL, (0, 0))], primary_d, max(1.2, H * 0.016))
        # trim hem
        p.line([hemL, hemR], pal.get("trim", (190, 160, 90)), max(1.6, H * 0.02))
    elif outfit in ("leather", "plate", "rags", "bare", "beast", "skin", "skeleton") and cfg.get("tabard", True):
        # cloth / kilt hanging from waist
        if outfit in ("bare", "beast", "skin"):
            kcol = pal.get("kilt_col", secondary); kcol_d = shade(kcol, 0.65)
            klen = H * 0.19
        elif outfit == "plate":
            kcol = pal.get("tabard_col", primary); kcol_d = shade(kcol, 0.7); klen = H * 0.17
        elif outfit == "skeleton":
            kcol = (56, 46, 40); kcol_d = (34, 28, 24); klen = H * 0.10
        elif outfit == "rags":
            kcol = secondary; kcol_d = secondary_d; klen = H * 0.13
        else:
            kcol = primary; kcol_d = primary_d; klen = H * 0.13
        sway = math.sin(phase) * H * 0.015 if anim == "walk" else 0.0
        tL = vadd(hip_c, vmul(lat, -hip_half * 1.0)); tR = vadd(hip_c, vmul(lat, hip_half * 1.0))
        bL = (hip_c[0] - lat[0] * hip_half * 1.15 + sway, hip_c[1] + klen + (0, 0)[1])
        bR = (hip_c[0] + lat[0] * hip_half * 1.15 + sway, hip_c[1] + klen)
        p.poly([vadd(tL, (0, -H * 0.02)), vadd(tR, (0, -H * 0.02)), bR, ((bL[0] + bR[0]) * 0.5, bL[1] + H * 0.02), bL], kcol, outline=out, width=1.6)
        p.poly([vadd(tL, (0, -H * 0.02)), vlerp(tL, tR, 0.4), (vlerp(bL, bR, 0.38)[0], bL[1] - H * 0.01), bL], shade(kcol, 1.16))
        p.line([vlerp(bL, bR, 0.4), (vlerp(bL, bR, 0.4)[0] + sway * 0.3, bL[1] - H * 0.02)], kcol_d, max(1.0, H * 0.015))

    # --- arms & weapons ----------------------------------------------------
    swing = 0.0
    if anim == "walk":
        swing = math.sin(phase)

    # default rest positions
    shA = vadd(sh_c, vadd(vmul(lat, sh_half * 0.92), (0, H * 0.03 + lat[1] * sh_half * 0.92)))
    shB = vadd(sh_c, vadd(vmul(lat, -sh_half * 0.92), (0, H * 0.03 - lat[1] * sh_half * 0.92)))
    hand_w = (shA[0] + lat[0] * H * 0.03 - face[0] * H * 0.05 * swing, shA[1] + H * 0.18 + face[1] * H * 0.03 * (-swing))
    hand_o = (shB[0] - lat[0] * H * 0.03 + face[0] * H * 0.05 * swing, shB[1] + H * 0.17 + face[1] * H * 0.03 * swing)
    if anim == "idle":
        hand_w = (hand_w[0], hand_w[1] + math.sin(frame / 2.0 * math.tau) * H * 0.004)
        hand_o = (hand_o[0], hand_o[1] + math.sin(frame / 2.0 * math.tau) * H * 0.004)
    if legs_style == "beast" and weapon in ("claw", "none", None):
        hand_w = (shA[0] - face[0] * H * 0.04, shA[1] + H * 0.17)
        hand_o = (shB[0] - face[0] * H * 0.04, shB[1] + H * 0.17)

    w_ang = math.radians(35) + (math.sin(phase) * 0.25 if anim == "walk" else 0)
    if anim == "hit":
        hand_w = vadd(hand_w, (-face[0] * H * 0.05, -H * 0.07))
        hand_o = vadd(hand_o, (-face[0] * H * 0.04, -H * 0.05))
        w_ang = math.radians(-60)

    bow_tips = None
    glow_hand = 0.0
    if atk_style == "melee" and anim == "attack":
        ang_fwd = math.atan2(face[1] * 0.75 + latn[1] * 0.25, face[0] + latn[0] * 0.25)
        ang0 = ang_fwd - 2.25; ang1 = ang_fwd + 0.55
        w_ang = ang0 + (ang1 - ang0) * sw
        reach = H * 0.30
        hand_w = (shA[0] + math.cos(w_ang) * reach, shA[1] + math.sin(w_ang) * reach)
        hand_o = vadd(shB, (-lat[0] * H * 0.05 + face[0] * H * 0.04, H * 0.06))
        if sw > 0.9:
            # lunge
            pass
    elif atk_style == "bow" and anim == "attack":
        pull = [0.06, 0.15, 0.0, 0.04][frame % 4]
        bow_c = vadd(sh_c, vadd(vmul(face, H * 0.18), (0, H * 0.02)))
        hand_o = bow_c
        nock = vsub(bow_c, vmul(face, H * pull))
        hand_w = vadd(nock, (-lat[0] * 0.0, 0))
        w_ang = math.atan2(face[1], face[0])
    elif (atk_style == "cast" or weapon in ("staff", "wand")) and (anim in ("attack", "cast")):
        cu = ([0.5, 0.85, 1.0, 0.7][frame % 4] if anim == "attack" else [0.6, 1.0][frame % 2])
        reach = H * 0.20
        hand_w = (shA[0] + lat[0] * H * 0.02 + face[0] * H * 0.11 * cu, shA[1] - H * 0.02 - H * 0.15 * cu)
        hand_o = (shB[0] - lat[0] * H * 0.01 + face[0] * H * 0.13 * cu, shB[1] - H * 0.02 - H * 0.13 * cu)
        w_ang = math.radians(-80) + face[0] * 0.12
        glow_hand = 145 * cu
    # caster weapons at rest should point up
    if weapon in ("staff", "wand") and anim in ("idle", "walk", "hit"):
        w_ang = math.radians(-78) + face[0] * 0.1 + math.sin(phase) * 0.08
        hand_w = (shA[0] + lat[0] * H * 0.02 + face[0] * H * 0.03, shA[1] + H * 0.10)
    if weapon == "bow" and anim in ("idle", "walk", "hit", "cast"):
        w_ang = math.atan2(face[1], face[0]) if anim != "hit" else math.atan2(face[1], face[0]) - 0.5
        hand_o = vadd(shB, (lat[0] * 0.0 + face[0] * H * 0.04, H * 0.09))

    def draw_arm(sh, hand, side, sleeve_col, sleeve_d, sleeve_l, glove=None, is_weapon_arm=False):
        elbow = vlerp(sh, hand, 0.5)
        elbow = (elbow[0] + lat[0] * side * H * 0.045 + face[0] * H * 0.02, elbow[1] + H * 0.03 + lat[1] * side * H * 0.02)
        if is_skeleton:
            p.capsule(sh[0], sh[1], elbow[0], elbow[1], arm_w * 0.50, bone, outline=out, outline_w=1.0)
            p.capsule(elbow[0], elbow[1], hand[0], hand[1], arm_w * 0.44, bone, outline=out, outline_w=1.0)
            p.ellipse(elbow[0], elbow[1], arm_w * 0.36, arm_w * 0.36, bone_l, outline=out, width=0.9)
        else:
            p.capsule(sh[0], sh[1], elbow[0], elbow[1], arm_w, sleeve_col, outline=out, outline_w=1.1)
            p.capsule(elbow[0], elbow[1], hand[0], hand[1], arm_w * 0.88, sleeve_col if not cfg.get("short_sleeves") else skin, outline=out, outline_w=1.05)
            p.line([vadd(sh, vmul(lat, side * arm_w * 0.16)), vadd(elbow, vmul(lat, side * arm_w * 0.16))], sleeve_l, max(0.8, arm_w * 0.14))
        # hand
        hp = vadd(hand, (0, 0))
        p.ellipse(hp[0], hp[1], arm_w * 0.5, arm_w * 0.48, glove if glove is not None else (bone if is_skeleton else skin), outline=out, width=1.1)
        return elbow

    # far arm first (smaller y shoulder)
    arms = [(shA, hand_w, 1, True), (shB, hand_o, -1, False)]
    arms_sorted = sorted(arms, key=lambda a: a[0][1])
    far_arm, near_arm = arms_sorted[0], arms_sorted[1]

    arm_sleeve = primary if outfit in ("robe", "plate") else (secondary if outfit in ("leather", "rags", "skin", "beast", "bare") else (skin if outfit == "bare" else primary))
    if outfit in ("bare", "beast", "skin"):
        arm_sleeve = skin; arm_sleeve_d = skin_d; arm_sleeve_l = skin_l
    elif outfit == "skeleton":
        arm_sleeve = bone; arm_sleeve_d = bone_d; arm_sleeve_l = bone_l
    elif outfit == "plate":
        arm_sleeve = metal; arm_sleeve_d = metal_d; arm_sleeve_l = metal_l
    elif outfit == "robe":
        arm_sleeve = primary; arm_sleeve_d = primary_d; arm_sleeve_l = primary_l
    elif outfit == "leather":
        arm_sleeve = secondary; arm_sleeve_d = secondary_d; arm_sleeve_l = secondary_l
    else:
        arm_sleeve = primary; arm_sleeve_d = primary_d; arm_sleeve_l = primary_l

    def draw_arm_with_gear(sh, hand, side, is_weapon_arm):
        # offhand shield behind/with arm
        if (not is_weapon_arm) and offhand:
            sc = vadd(vlerp(sh, hand, 0.86), (0, H * 0.02))
            draw_shield(p, offhand, sc, H * shield_size, pal, latn, face)
        draw_arm(sh, hand, side, arm_sleeve, arm_sleeve_d, arm_sleeve_l, glove=pal.get("glove"), is_weapon_arm=is_weapon_arm)
        if is_weapon_arm:
            L = H * (0.50 if weapon in ("sword", "greatsword") else 0.46 if weapon in ("axe", "greataxe") else 0.42 if weapon in ("mace", "club", "hammer", "staff") else 0.34 if weapon in ("spear", "javelin") else 0.24 if weapon in ("dagger", "wand") else 0.14 if weapon == "claw" else 0.5)
            if weapon == "staff": L = H * 0.62
            if weapon == "spear": L = H * 0.72
            L *= scale_ws
            if weapon == "bow":
                bow_tips = draw_weapon(p, "bow", hand, w_ang, H * 0.62 * scale_ws, pal)
                if anim == "attack":
                    pull = [0.06, 0.15, 0.0, 0.04][frame % 4]
                    nock = vsub(hand, vmul(face, H * pull))
                    p.line([bow_tips[0], nock], (222, 216, 198), 1.4)
                    p.line([nock, bow_tips[1]], (222, 216, 198), 1.4)
                    if frame % 4 in (1, 2):
                        p.capsule(nock, vadd(nock, vmul(face, H * 0.30)), 1.6, (150, 122, 80))
            else:
                draw_weapon(p, weapon, hand, w_ang, L, pal, glow_amt=1.0 if (cfg.get("glowing_weapon") and anim in ("attack", "cast")) else 0.0)
            if glow_hand > 0 and weapon not in ("staff", "wand", "bow", "none", None):
                p.ellipse(hand[0] + face[0] * H * 0.05, hand[1] - H * 0.04, H * 0.07, H * 0.07, glow + (150,))
                p.ellipse(hand[0] + face[0] * H * 0.05, hand[1] - H * 0.04, H * 0.03, H * 0.03, shade(glow, 1.5))

    draw_arm_with_gear(far_arm[0], far_arm[1], far_arm[2], far_arm[3])

    # --- torso -------------------------------------------------------------
    if is_skeleton:
        # spine + ribs + pelvis
        p.capsule(hip_c, vadd(sh_c, (0, H * 0.04)), H * 0.05, bone_d, outline=out, outline_w=1.0)
        for k in range(4):
            y = sh_c[1] + H * 0.06 + k * H * 0.045
            hw = sh_half * (0.72 - k * 0.07)
            cx = hip_c[0] + face[0] * H * 0.02 + (sh_c[0] - hip_c[0]) * (0.3 + k * 0.2)
            p.arc(cx - hw, y - H * 0.035, cx + hw, y + H * 0.035, 200, 340, bone, width=max(2.0, H * 0.032))
        p.ellipse(hip_c[0], hip_c[1], hip_half * 1.05, hip_half * 0.6, bone_d, outline=out, width=1.2)
        # ragged cloth at chest
        if cfg.get("tatters"):
            p.poly([vadd(sh_c, (lat[0] * -sh_half * 0.8, H * 0.02)), vadd(sh_c, (lat[0] * sh_half * 0.8, H * 0.02)),
                    vadd(hip_c, (lat[0] * hip_half, -H * 0.02)), vadd(hip_c, (lat[0] * -hip_half, -H * 0.02))], (58, 46, 40), outline=out, width=1.4)
    else:
        neck = vlerp(hip_c, sh_c, 0.86)
        waistL = vadd(hip_c, vmul(lat, -hip_half)); waistR = vadd(hip_c, vmul(lat, hip_half))
        shL = vadd(sh_c, vmul(lat, -sh_half)); shR = vadd(sh_c, vmul(lat, sh_half))
        top_mid = (sh_c[0], sh_c[1] - H * 0.035)
        body = [waistL, waistR, vadd(shR, (0, H * 0.03)), top_mid, vadd(shL, (0, H * 0.03))]
        torso_col = primary
        if outfit == "plate":
            torso_col = metal
        elif outfit in ("bare", "beast", "skin"):
            torso_col = skin
        elif outfit == "rags":
            torso_col = secondary
        p.poly(body, torso_col, outline=out, width=2.0)
        # lit / dark halves
        if outfit == "plate":
            p.poly([waistL, (hip_c[0] + face[0] * H * 0.0, hip_c[1]), (sh_c[0], sh_c[1] + H * 0.0), vadd(shL, (0, H * 0.035))], metal_l)
            p.poly([(hip_c[0], hip_c[1]), waistR, vadd(shR, (0, H * 0.035)), (sh_c[0], sh_c[1])], metal_d)
            # chest ridge
            p.line([vlerp(shL, shR, 0.5), vlerp(waistL, waistR, 0.5)], metal_d, max(1.4, H * 0.02))
        elif outfit in ("bare", "beast", "skin"):
            # pectoral / muscle shading
            cx = (sh_c[0] + hip_c[0]) * 0.5
            p.line([(cx - sh_half * 0.4, sh_c[1] + H * 0.08), (cx + sh_half * 0.4, sh_c[1] + H * 0.08)], skin_d, max(1.2, H * 0.015))
            p.line([(cx, sh_c[1] + H * 0.06), (cx, hip_c[1] - H * 0.03)], skin_d, max(1.0, H * 0.014))
            p.line([(cx - sh_half * 0.35, sh_c[1] + H * 0.10), (cx - sh_half * 0.3, hip_c[1] - H * 0.04)], skin_l, max(1.0, H * 0.014))
            if outfit == "beast" or cfg.get("fur_torso"):
                fcol = pal.get("fur", (112, 90, 64))
                p.poly([vadd(sh_c, vmul(lat, -sh_half * 0.9)), vadd(sh_c, vmul(lat, sh_half * 0.9)), vadd(hip_c, vmul(lat, hip_half * 1.1)), vadd(hip_c, vmul(lat, -hip_half * 1.1))], fcol, outline=out, width=1.6)
                p.poly([vlerp(shL, shR, 0.4), shR, vadd(hip_c, vmul(lat, hip_half * 1.0)), vadd(hip_c, vmul(lat, hip_half * 0.4))], shade(fcol, 1.25))
        else:
            # cloth / leather with highlight and shading
            p.poly([waistL, vlerp(waistL, waistR, 0.42), vlerp(shL, shR, 0.42), vadd(shL, (0, H * 0.035))], primary_l if outfit != "leather" and outfit != "rags" else shade(torso_col, 1.22))
            p.poly([vlerp(waistL, waistR, 0.62), waistR, vadd(shR, (0, H * 0.035)), vlerp(shL, shR, 0.62)], shade(torso_col, 0.78))
            if outfit == "robe":
                p.line([vadd(shL, (lat[0] * 6, H * 0.04)), vadd(hip_c, (0, H * 0.02))], pal.get("trim", (190, 160, 90)), max(1.4, H * 0.02))
                p.line([vadd(shR, (-lat[0] * 6, H * 0.04)), vadd(hip_c, (0, H * 0.02))], pal.get("trim", (190, 160, 90)), max(1.4, H * 0.02))
                p.ellipse(vlerp(sh_c, hip_c, 0.42)[0], vlerp(sh_c, hip_c, 0.42)[1], H * 0.028, H * 0.032, pal.get("trim", (190, 160, 90)), outline=out, width=0.9)
        # belt
        by = hip_c[1] + H * 0.005
        p.capsule(vadd(hip_c, vmul(lat, -hip_half * 1.05) + (0, H * 0.01)), vadd(hip_c, vmul(lat, hip_half * 1.05) + (0, H * 0.01)), max(3.0, H * 0.04), secondary_d, outline=out, outline_w=1.0)
        p.ellipse(hip_c[0] + face[0] * H * 0.01, by + H * 0.01, H * 0.022, H * 0.022, metal_l, outline=out, width=0.9)
        # tabard front stripe for plate
        if outfit == "plate" and cfg.get("tabard_front", True):
            tc = pal.get("tabard_col", (210, 200, 180))
            p.poly([vadd(sh_c, vmul(lat, -sh_half * 0.22) + (0, H * 0.02)), vadd(sh_c, vmul(lat, sh_half * 0.22) + (0, H * 0.02)),
                    vadd(hip_c, vmul(lat, hip_half * 1.0)), vadd(hip_c, vmul(lat, -hip_half * 1.0))], tc, outline=out, width=1.0)
            p.line([vlerp(vadd(sh_c, vmul(lat, -sh_half * 0.2) + (0, H * 0.04)), vadd(hip_c, vmul(lat, -hip_half * 0.8)), 0.35),
                    vlerp(vadd(sh_c, vmul(lat, sh_half * 0.2) + (0, H * 0.04)), vadd(hip_c, vmul(lat, hip_half * 0.8)), 0.35)], pal.get("trim", (190, 40, 40)), max(1.4, H * 0.02))
            p.line([vadd(sh_c, (0, H * 0.06)), vadd(hip_c, (0, 0))], pal.get("trim", (190, 40, 40)), max(1.2, H * 0.016))
        # shoulder pauldrons
        if outfit == "plate" or cfg.get("pauldrons"):
            pm = metal if outfit == "plate" else primary
            for s in (-1, 1):
                sc = vadd(sh_c, vadd(vmul(lat, s * sh_half * 0.92), vadd((0, H * 0.03), vmul(lat, s * sh_half * 0.92 * 0.0))))
                sc = (sc[0], sh_c[1] + H * 0.03 + s * lat[1] * sh_half * 0.92 + 0.0)
                p.ellipse(sc[0], sc[1], sh_half * 0.52, sh_half * 0.42, pm, outline=out, width=1.6)
                p.ellipse(sc[0] - sh_half * 0.12, sc[1] - sh_half * 0.12, sh_half * 0.26, sh_half * 0.2, shade(pm, 1.28))
                if cfg.get("spikes"):
                    p.poly([(sc[0] - 4, sc[1] - sh_half * 0.25), (sc[0] + lat[0] * s * sh_half * 0.35, sc[1] - sh_half * 0.9), (sc[0] + 4, sc[1] - sh_half * 0.25)], (190, 180, 160), outline=out, width=1.0)
        # neck
        p.capsule(vadd(sh_c, (0, -H * 0.01)), (head_c[0], head_c[1] + head_r * 0.7), head_r * 0.55, skin_d, outline=out, outline_w=1.0)

    # --- head --------------------------------------------------------------
    fxr = head_r
    face_front = fy > -0.2
    if is_skeleton or (outfit == "bone"):
        # skull
        p.ellipse(head_c[0], head_c[1] - fxr * 0.1, fxr * 0.92, fxr * 0.95, bone, outline=out, width=1.6)
        p.ellipse(head_c[0] + fx * fxr * 0.28, head_c[1] + fxr * 0.48, fxr * (0.55 if face_front else 0.4), fxr * 0.38, bone, outline=out, width=1.3)
        p.ellipse(head_c[0] - fxr * 0.3, head_c[1] - fxr * 0.25, fxr * 0.4, fxr * 0.36, bone_l)
        if face_front:
            ex = head_c[0] + fx * fxr * 0.25
            p.ellipse(ex - fxr * 0.34, head_c[1] + fxr * 0.02, fxr * 0.24, fxr * 0.28, (16, 12, 14), outline=(40, 30, 30), width=0.6)
            p.ellipse(ex + fxr * 0.34, head_c[1] + fxr * 0.02, fxr * 0.24, fxr * 0.28, (16, 12, 14), outline=(40, 30, 30), width=0.6)
            if cfg.get("eye_glow") is not None:
                p.ellipse(ex - fxr * 0.34, head_c[1] + fxr * 0.02, fxr * 0.11, fxr * 0.12, cfg["eye_glow"])
                p.ellipse(ex + fxr * 0.34, head_c[1] + fxr * 0.02, fxr * 0.11, fxr * 0.12, cfg["eye_glow"])
            p.poly([(head_c[0] + fx * fxr * 0.25, head_c[1] + fxr * 0.25), (head_c[0] + fx * fxr * 0.25 - fxr * 0.09, head_c[1] + fxr * 0.36), (head_c[0] + fx * fxr * 0.25 + fxr * 0.09, head_c[1] + fxr * 0.36)], (24, 18, 16))
            for k in range(4):
                p.line([(head_c[0] + fx * fxr * 0.25 - fxr * 0.24 + k * fxr * 0.16, head_c[1] + fxr * 0.55),
                        (head_c[0] + fx * fxr * 0.25 - fxr * 0.24 + k * fxr * 0.16, head_c[1] + fxr * 0.76)], bone_d, 1.2)
        else:
            p.line([(head_c[0] - fxr * 0.5, head_c[1] - fxr * 0.2), (head_c[0] + fxr * 0.5, head_c[1] - fxr * 0.1)], bone_d, 1.2)
    elif cfg.get("skull_face"):
        p.ellipse(head_c[0], head_c[1], fxr * 0.95, fxr * 1.0, (40, 34, 32), outline=out, width=1.6)  # hood interior
        p.ellipse(head_c[0], head_c[1] - fxr * 0.08, fxr * 0.72, fxr * 0.82, bone, outline=out, width=1.2)
        p.ellipse(head_c[0] - fxr * 0.3, head_c[1] - fxr * 0.2, fxr * 0.25, fxr * 0.28, (18, 14, 14)); p.ellipse(head_c[0] + fxr * 0.3, head_c[1] - fxr * 0.2, fxr * 0.25, fxr * 0.28, (18, 14, 14))
        p.ellipse(head_c[0], head_c[1] + fxr * 0.3, fxr * 0.26, fxr * 0.14, (18, 14, 14))
    else:
        # hood back layer drawn before head skin
        if headgear in ("hood", "hood_dark", "cowl"):
            hc = primary if headgear != "hood_dark" else (36, 34, 40)
            hc_d = shade(hc, 0.65); hc_l = shade(hc, 1.22)
            p.ellipse(head_c[0], head_c[1] - fxr * 0.05, fxr * 1.12, fxr * 1.16, hc, outline=out, width=1.8)
            p.poly([vadd(head_c, vmul(lat, -fxr * 1.05) + (0, fxr * 0.6)), vadd(head_c, vmul(lat, fxr * 1.05) + (0, fxr * 0.6)),
                    vadd(sh_c, vmul(lat, sh_half * 0.85) + (0, -fxr * 0.1)), vadd(sh_c, vmul(lat, -sh_half * 0.85) + (0, -fxr * 0.1))], hc, outline=out, width=1.6)
        # hair back layer (long hair)
        if hairstyle == "long" and fy > -0.35:
            p.ellipse(head_c[0] - lat[0] * fxr * 0.25 * (1 if fy >= 0 else 0), head_c[1] + fxr * 0.2, fxr * 1.05, fxr * 1.2, hair, outline=out, width=1.4)
        # skin head
        p.ellipse(head_c[0], head_c[1], fxr * 0.9, fxr * 0.98, skin, outline=out, width=1.6)
        p.ellipse(head_c[0] - fxr * 0.25, head_c[1] - fxr * 0.3, fxr * 0.42, fxr * 0.36, skin_l)
        if face_front:
            # eyes & mouth shifting with facing
            ex = head_c[0] + fx * fxr * 0.30
            ey = head_c[1] - fxr * 0.02
            ecol = cfg.get("eye_glow")
            for s in (-1, 1):
                px = ex + s * fxr * 0.34 * (0.6 + 0.4 * abs(fy))
                p.ellipse(px, ey, fxr * 0.13, fxr * 0.16, ecol if ecol is not None else (24, 18, 18))
                if ecol is not None:
                    p.ellipse(px, ey, fxr * 0.26, fxr * 0.26, ecol + (70,))
            # brow
            p.line([(ex - fxr * 0.48, ey - fxr * 0.26), (ex - fxr * 0.16, ey - fxr * 0.22)], shade(hair, 0.8), max(1.0, fxr * 0.1))
            p.line([(ex + fxr * 0.16, ey - fxr * 0.22), (ex + fxr * 0.48, ey - fxr * 0.26)], shade(hair, 0.8), max(1.0, fxr * 0.1))
            # mouth/nose
            p.line([(ex, ey + fxr * 0.16), (ex + fx * fxr * 0.06, ey + fxr * 0.30), (ex - fxr * 0.06, ey + fxr * 0.34)], skin_d, 1.0)
            p.line([(ex - fxr * 0.16, ey + fxr * 0.52), (ex + fxr * 0.16, ey + fxr * 0.52)], shade(skin, 0.5), max(1.0, fxr * 0.09))
        else:
            # back of head: hair
            p.ellipse(head_c[0], head_c[1] - fxr * 0.05, fxr * 0.86, fxr * 0.88, hair, outline=out, width=1.3)
            p.ellipse(head_c[0] - fxr * 0.2, head_c[1] - fxr * 0.35, fxr * 0.4, fxr * 0.28, hair_l)
        # hair top/front
        if hairstyle in ("short", "long", "ponytail", "beard") and not (headgear in ("hood", "hood_dark", "cowl", "helm", "horned_helm")):
            p.poly([vadd(head_c, vmul(lat, -fxr * 0.95) + (0, -fxr * 0.15)), vadd(head_c, vmul(lat, -fxr * 0.75) + (0, -fxr * 0.9)),
                    vadd(head_c, (0, -fxr * 1.25)), vadd(head_c, vmul(lat, fxr * 0.75) + (0, -fxr * 0.9)), vadd(head_c, vmul(lat, fxr * 0.95) + (0, -fxr * 0.15)),
                    vadd(head_c, vmul(lat, fxr * 0.55) + (0, -fxr * 0.5)), vadd(head_c, (0, -fxr * 0.62)), vadd(head_c, vmul(lat, -fxr * 0.55) + (0, -fxr * 0.5))],
                   hair, outline=out, width=1.4)
            p.line([vadd(head_c, vmul(lat, -fxr * 0.3) + (0, -fxr * 0.95)), vadd(head_c, (0, -fxr * 0.5))], hair_l, max(1.0, fxr * 0.12))
            if hairstyle == "ponytail":
                tailp = vadd(head_c, vmul(lat, -fxr * 0.6) + (0, fxr * 0.1))
                for k in range(3):
                    p.capsule(tailp[0], tailp[1], tailp[0] - face[0] * fxr * 0.35 + lat[0] * -fxr * 0.4, tailp[1] + fxr * (0.5 + k * 0.25), fxr * 0.4, hair, outline=out, outline_w=1.0)
            if hairstyle == "long" and face_front:
                for s in (-1, 1):
                    hp0 = vadd(head_c, vmul(lat, s * fxr * 0.85) + (0, fxr * 0.2))
                    p.capsule(hp0[0], hp0[1], hp0[0] + lat[0] * s * fxr * 0.25, hp0[1] + fxr * 1.5, fxr * 0.42, hair, outline=out, outline_w=1.0)
        if hairstyle == "beard" and face_front:
            bcol = hair
            ex = head_c[0] + fx * fxr * 0.25
            p.poly([(ex - fxr * 0.42, head_c[1] + fxr * 0.32), (ex + fxr * 0.42, head_c[1] + fxr * 0.32), (ex + fxr * 0.2, head_c[1] + fxr * 1.15), (ex, head_c[1] + fxr * 1.35), (ex - fxr * 0.2, head_c[1] + fxr * 1.15)], bcol, outline=out, width=1.2)
            p.line([(ex - fxr * 0.1, head_c[1] + fxr * 0.55), (ex - fxr * 0.05, head_c[1] + fxr * 1.0)], hair_l, 1.2)

        # headgear over head
        if headgear in ("hood", "hood_dark", "cowl"):
            hc = primary if headgear != "hood_dark" else (36, 34, 40)
            hc_d = shade(hc, 0.62); hc_l = shade(hc, 1.25)
            # hood rim / opening
            p.arc(head_c[0] - fxr * 1.18, head_c[1] - fxr * 1.22, head_c[0] + fxr * 1.18, head_c[1] + fxr * 1.0, 200, 340,
                  hc_l, width=max(1.5, fxr * 0.22))
            if face_front:
                # face opening in hood: shadow ellipse + face
                cx = head_c[0] + fx * fxr * 0.28
                p.ellipse(cx, head_c[1] + fxr * 0.05, fxr * 0.74, fxr * 0.84, (20, 16, 18))
                p.ellipse(cx, head_c[1] + fxr * 0.12, fxr * 0.62, fxr * 0.74, skin, outline=(30, 22, 20), width=1.0)
                ex = cx + fx * fxr * 0.1; ey = head_c[1] + fxr * 0.02
                ecol = cfg.get("eye_glow")
                for s in (-1, 1):
                    p.ellipse(ex + s * fxr * 0.25, ey, fxr * 0.11, fxr * 0.14, ecol if ecol is not None else (24, 18, 18))
                p.line([(ex - fxr * 0.1, ey + fxr * 0.42), (ex + fxr * 0.1, ey + fxr * 0.42)], shade(skin, 0.5), 1.0)
            else:
                p.ellipse(head_c[0], head_c[1], fxr * 0.85, fxr * 0.92, hc, outline=out, width=1.2)
                p.line([vadd(head_c, (0, -fxr * 1.15)), vadd(head_c, (0, fxr * 0.7))], hc_d, max(1.2, fxr * 0.16))
            # point of hood
            p.poly([vadd(head_c, vmul(lat, -fxr * 0.5) + (0, -fxr * 1.05)), vadd(head_c, (-face[0] * fxr * 0.7, -fxr * 1.5)), vadd(head_c, vmul(lat, fxr * 0.5) + (0, -fxr * 1.05))], hc, outline=out, width=1.4)
        elif headgear in ("helm", "horned_helm", "crown_helm"):
            hc = metal; hc_d = metal_d; hc_l = metal_l
            p.arc(head_c[0] - fxr * 1.02, head_c[1] - fxr * 1.15, head_c[0] + fxr * 1.02, head_c[1] + fxr * 0.55, 180, 360,
                  hc, width=max(3.0, fxr * 0.6))
            p.poly([vadd(head_c, vmul(lat, -fxr * 0.95) + (0, -fxr * 0.25)), vadd(head_c, (0, -fxr * 1.22)), vadd(head_c, vmul(lat, fxr * 0.95) + (0, -fxr * 0.25)), vadd(head_c, vmul(lat, fxr * 0.7) + (0, -fxr * 0.05)), vadd(head_c, (0, -fxr * 0.45)), vadd(head_c, vmul(lat, -fxr * 0.7) + (0, -fxr * 0.05))], hc, outline=out, width=1.4)
            p.line([vadd(head_c, vmul(lat, -fxr * 0.45) + (0, -fxr * 0.95)), vadd(head_c, (0, -fxr * 0.5))], hc_l, max(1.2, fxr * 0.16))
            if face_front:
                p.poly([vadd(head_c, (fx * fxr * 0.2, -fxr * 0.45)), vadd(head_c, (fx * fxr * 0.2 + lat[0] * fxr * 0.14, fxr * 0.42)), vadd(head_c, (fx * fxr * 0.2 - lat[0] * fxr * 0.14, fxr * 0.42))], hc_d, outline=out, width=0.8)
                for s in (-1, 1):
                    p.ellipse(head_c[0] + fx * fxr * 0.28 + s * fxr * 0.36, head_c[1] + fxr * 0.05, fxr * 0.11, fxr * 0.12, (18, 14, 14))
            else:
                p.line([(head_c[0] - fxr * 0.7, head_c[1] - fxr * 0.2), (head_c[0] + fxr * 0.7, head_c[1] - fxr * 0.2)], hc_d, 1.4)
            if headgear in ("horned_helm", "crown_helm"):
                for s in (-1, 1):
                    base = vadd(head_c, vmul(lat, s * fxr * 0.8) + (0, -fxr * 0.55))
                    midp = vadd(base, vmul(lat, s * fxr * 0.7) + (0, -fxr * 0.55))
                    tip = vadd(midp, vmul(lat, s * fxr * 0.15) + (0, -fxr * 0.75))
                    p.capsule(base[0], base[1], midp[0], midp[1], fxr * 0.34, pal.get("horn", (206, 196, 170)), outline=out, outline_w=1.0)
                    p.capsule(midp[0], midp[1], tip[0], tip[1], fxr * 0.2, pal.get("horn", (206, 196, 170)), outline=out, outline_w=1.0)
        elif headgear == "hat":
            p.ellipse(head_c[0], head_c[1] - fxr * 0.55, fxr * 1.65, fxr * 0.42, primary, outline=out, width=1.5)
            p.poly([vadd(head_c, vmul(lat, -fxr * 0.85) + (0, -fxr * 0.55)), vadd(head_c, (-face[0] * fxr * 0.6, -fxr * 2.25)), vadd(head_c, vmul(lat, fxr * 0.85) + (0, -fxr * 0.55))], primary, outline=out, width=1.5)
            p.line([vadd(head_c, vmul(lat, -fxr * 0.7) + (0, -fxr * 0.7)), vadd(head_c, (-face[0] * fxr * 0.35, -fxr * 1.8))], primary_l, max(1.2, fxr * 0.16))
            p.line([vadd(head_c, vmul(lat, -fxr * 1.2) + (0, -fxr * 0.5)), vadd(head_c, vmul(lat, fxr * 1.2) + (0, -fxr * 0.5))], pal.get("trim", (190, 160, 90)), max(1.4, fxr * 0.16))
        elif headgear == "crown":
            cc = pal.get("crown", (226, 190, 90))
            p.poly([vadd(head_c, vmul(lat, -fxr * 0.85) + (0, -fxr * 0.55)), vadd(head_c, vmul(lat, -fxr * 0.8) + (0, -fxr * 1.25)), vadd(head_c, vmul(lat, -fxr * 0.35) + (0, -fxr * 0.75)),
                    vadd(head_c, (0, -fxr * 1.4)), vadd(head_c, vmul(lat, fxr * 0.35) + (0, -fxr * 0.75)), vadd(head_c, vmul(lat, fxr * 0.8) + (0, -fxr * 1.25)),
                    vadd(head_c, vmul(lat, fxr * 0.85) + (0, -fxr * 0.55))], cc, outline=out, width=1.4)
            p.line([vadd(head_c, vmul(lat, -fxr * 0.7) + (0, -fxr * 0.62)), vadd(head_c, vmul(lat, fxr * 0.7) + (0, -fxr * 0.62))], shade(cc, 0.6), 2)
        elif headgear == "mask":
            mc = pal.get("primary", (60, 50, 44))
            p.poly([vadd(head_c, vmul(lat, -fxr * 0.8) + (0, fxr * 0.25)), vadd(head_c, vmul(lat, fxr * 0.8) + (0, fxr * 0.25)), vadd(head_c, vmul(lat, fxr * 0.5) + (0, fxr * 0.95)), vadd(head_c, (0, fxr * 1.1)), vadd(head_c, vmul(lat, -fxr * 0.5) + (0, fxr * 0.95))], mc, outline=out, width=1.2)
            if face_front:
                for s in (-1, 1):
                    p.ellipse(head_c[0] + fx * fxr * 0.3 + s * fxr * 0.32, head_c[1] - fxr * 0.05, fxr * 0.12, fxr * 0.13, cfg.get("eye_glow", (220, 200, 120)))
        elif headgear == "wraps":
            # mummy bandages
            wc = pal.get("bandage", (192, 184, 154))
            for k in range(4):
                yy = head_c[1] - fxr * 0.8 + k * fxr * 0.42
                p.line([(head_c[0] - fxr * 0.85, yy + fxr * 0.12), (head_c[0] + fxr * 0.85, yy - fxr * 0.05)], wc, max(1.6, fxr * 0.22))
            if face_front:
                for s in (-1, 1):
                    p.ellipse(head_c[0] + fx * fxr * 0.3 + s * fxr * 0.32, head_c[1] + fxr * 0.02, fxr * 0.13, fxr * 0.15, cfg.get("eye_glow", (30, 24, 20)))
        # horns growing from head
        if horns and headgear not in ("horned_helm", "crown_helm"):
            hcol = pal.get("horn", (200, 190, 164)); hcol_d = shade(hcol, 0.6)
            for s in (-1, 1):
                base = vadd(head_c, vmul(lat, s * fxr * 0.75) + (0, -fxr * 0.55))
                midp = vadd(base, vadd(vmul(lat, s * fxr * (0.55 + 0.2 * (horns == "big"))), (0, -fxr * 0.6 * (1.3 if horns == "big" else 1.0))))
                tip = vadd(midp, vadd(vmul(lat, s * fxr * -0.1), (0, -fxr * (0.8 if horns == "big" else 0.55))))
                p.capsule(base[0], base[1], midp[0], midp[1], fxr * 0.36, hcol, outline=out, outline_w=1.0)
                p.capsule(midp[0], midp[1], tip[0], tip[1], fxr * 0.2, hcol_d, outline=out, outline_w=1.0)
                p.line([base, midp], shade(hcol, 1.3), max(1.0, fxr * 0.1))

    draw_arm_with_gear(near_arm[0], near_arm[1], near_arm[2], near_arm[3])

    # --- casting glow -----------------------------------------------------
    if glow_hand > 0 and weapon in ("staff", "wand", "bow", "none", None):
        gp = vadd(hand_w, (0, 0)) if weapon not in ("staff", "wand") else vadd(hand_w, (face[0] * 6, -H * 0.24))
        p.ellipse(gp[0], gp[1], H * 0.085, H * 0.085, glow + (150,))
        p.ellipse(gp[0], gp[1], H * 0.038, H * 0.038, shade(glow, 1.5))
    elif glow_hand > 0:
        p.ellipse(hand_w[0] + face[0] * H * 0.04, hand_w[1] - H * 0.02, H * 0.075, H * 0.075, glow + (110,))
        p.ellipse(hand_w[0] + face[0] * H * 0.04, hand_w[1] - H * 0.02, H * 0.032, H * 0.032, shade(glow, 1.5))

# ---------------------------------------------------------------------------
# quadrupeds & flyers
# ---------------------------------------------------------------------------
def draw_quadruped(p, cfg, dir_idx, anim, frame, nframes):
    name, fx, fy = DIRS[dir_idx]
    kind = cfg.get("kind", "rat")
    pal = cfg["pal"]
    H = cfg.get("height", 64.0)
    out = (12, 9, 10)
    body = pal["body"]; body_d = shade(body, 0.65); body_l = shade(body, 1.2)
    belly = pal.get("belly", shade(body, 1.35)); eye = pal.get("eye_glow", (240, 200, 60))
    face = (fx, fy)
    lat = (fy, -fx * 0.55)
    phase = frame / 4.0 * math.tau if anim == "walk" else 0.0
    bob = (-abs(math.sin(phase)) * H * 0.03) if anim == "walk" else 0.0
    lunge = 0.0
    if anim == "attack":
        lunge = [0.25, 0.6, 1.0, 0.4][frame % 4]
    elif anim == "hit":
        lunge = -0.3
    fwd = (fx * (lunge * H * 0.18), fy * (lunge * H * 0.14) - H * (0.55 if kind == "spider" else 0.42) - H * 0.10)
    # ground centre for the body
    if kind == "hawk":
        cx, cy = FW / 2 + face[0] * H * 0.25, FH / 2 - H * 0.12 + (yoffset := 0)
    else:
        cx, cy = 0.0 + fx * H * 0.10, -H * (0.50 if kind != "spider" else 0.42) + bob

    def leg_pairs(base_y, spread_x, spread_y, leg_len, w, col, col_d, n=4, ankle_col=None):
        for i in range(n):
            side = -1 if i % 2 == 0 else 1
            front = -1 if i < n // 2 else 1
            fxoff = front * H * 0.26 * (1.0 if abs(fx) > 0.3 else 0.55)
            latx = lat[0] * side * spread_x; laty = lat[1] * side * spread_y * 0.5 + side * H * 0.07
            hip = (cx + fxoff * (0.6 + 0.4 * abs(fx)) + latx, base_y + laty + bob)
            ph = phase + i * (math.pi / 2) + (0 if front < 0 else math.pi)
            step = (face[0] * math.sin(ph) * H * 0.12, face[1] * math.sin(ph) * H * 0.05 - max(0, math.cos(ph)) * H * 0.07)
            foot = (hip[0] + face[0] * H * 0.06 * front + latx * 0.4 + step[0], -H * 0.03 + laty * 0.25 + step[1] - (0 if abs(fy) > 0.1 else (i % 2) * H * 0.05))
            knee = (vlerp(hip, foot, 0.5)[0] + lat[0] * side * H * 0.08 + face[0] * H * 0.06, vlerp(hip, foot, 0.5)[1] - H * 0.02)
            p.capsule(hip[0], hip[1], knee[0], knee[1], w, col, outline=out, outline_w=1.0)
            p.capsule(knee[0], knee[1], foot[0], foot[1], w * 0.8, col_d if ankle_col is None else ankle_col, outline=out, outline_w=1.0)

    if kind == "rat":
        # tail
        for k in range(4):
            t0 = vadd((cx - face[0] * H * 0.42, cy - H * 0.02), (-face[0] * k * H * 0.16 - lat[0] * k * H * 0.05, -H * (0.10 + k * 0.07) + math.sin(phase + k) * H * 0.03))
            t1 = vadd(t0, (-face[0] * H * 0.16, -H * 0.05))
            p.capsule(t0[0], t0[1], t1[0], t1[1], max(2.2, H * 0.05 - k * 0.5), body_d, outline=out, outline_w=1.0)
        leg_pairs(cy + H * 0.10, H * 0.34, H * 0.40, H * 0.2, H * 0.11, body_d, shade(body_d, 0.8))
        # body
        p.ellipse(cx, cy, H * 0.42, H * 0.30, body, outline=out, width=1.8)
        p.ellipse(cx - face[0] * H * 0.05 - lat[0] * H * 0.06, cy - H * 0.04, H * 0.28, H * 0.16, body_l)
        p.ellipse(cx + face[0] * H * 0.10, cy + H * 0.10, H * 0.28, H * 0.11, belly)
        # head
        hc = (cx + face[0] * H * 0.38 + face[0] * lunge * H * 0.10, cy - H * 0.10 + face[1] * H * 0.12)
        p.ellipse(hc[0], hc[1], H * 0.23, H * 0.20, body, outline=out, width=1.8)
        # ears
        for s in (-1, 1):
            p.poly([(hc[0] + lat[0] * s * H * 0.12, hc[1] - H * 0.12), (hc[0] + lat[0] * s * H * 0.22 + face[0] * H * 0.02, hc[1] - H * 0.38), (hc[0] + lat[0] * s * H * 0.26, hc[1] - H * 0.05)], body_d, outline=out, width=1.2)
        # snout
        p.ellipse(hc[0] + face[0] * H * 0.18, hc[1] + H * 0.05, H * 0.11, H * 0.09, body_l, outline=out, width=1.2)
        p.ellipse(hc[0] + face[0] * H * 0.27, hc[1] + H * 0.04, H * 0.04, H * 0.035, (30, 20, 20))
        # eyes
        for s in (-1, 1):
            if fy > -0.3:
                p.ellipse(hc[0] + face[0] * H * 0.08 + s * lat[0] * H * 0.11, hc[1] - H * 0.04, H * 0.035, H * 0.04, eye)
        # spikes
        for k in range(6):
            t = k / 5
            sx = cx - face[0] * H * 0.28 + face[0] * H * 0.48 * t - lat[0] * H * 0.0; sy = cy - H * 0.22 - math.sin(t * math.pi) * H * 0.10
            p.poly([(sx - H * 0.05, sy), (sx + lat[0] * 0.0, sy - H * 0.20), (sx + H * 0.05, sy)], pal.get("spike", (222, 206, 160)), outline=out, width=1.0)
        leg_pairs(cy + H * 0.10, H * 0.34, H * 0.40, H * 0.2, H * 0.10, body, shade(body, 0.75))
    elif kind == "spider":
        # 8 legs
        for i in range(8):
            side = -1 if i % 2 == 0 else 1
            front = (i // 2) - 1.5
            base = (cx + face[0] * H * 0.10 * front + lat[0] * side * H * 0.16, cy + lat[1] * side * H * 0.08)
            ph = phase + i * 0.7
            knee = (base[0] + lat[0] * side * H * 0.34 + face[0] * H * 0.12 * front / 2 + face[0] * math.sin(ph) * H * 0.05,
                    base[1] - H * 0.22 + lat[1] * side * H * 0.10)
            foot = (knee[0] + lat[0] * side * H * 0.22 + face[0] * H * 0.06 * front + face[0] * math.sin(ph) * H * 0.10,
                    -H * 0.03 + lat[1] * side * H * 0.16 + (i % 2) * H * 0.04 * abs(fy))
            p.capsule(base[0], base[1], knee[0], knee[1], H * 0.07, body_d, outline=out, outline_w=1.0)
            p.capsule(knee[0], knee[1], foot[0], foot[1], H * 0.05, body_d, outline=out, outline_w=1.0)
        # abdomen & cephalothorax
        p.ellipse(cx - face[0] * H * 0.16, cy - H * 0.02, H * 0.34, H * 0.28, body, outline=out, width=1.8)
        p.ellipse(cx - face[0] * H * 0.16 - H * 0.06, cy - H * 0.10, H * 0.16, H * 0.10, body_l)
        marks = pal.get("mark", (200, 80, 40))
        for k in range(3):
            p.ellipse(cx - face[0] * H * 0.30 + face[0] * k * H * 0.12, cy - H * 0.03, H * 0.045, H * 0.055, marks)
        hc = (cx + face[0] * H * 0.24 + face[0] * lunge * H * 0.14, cy + lat[0] * 0.0 + H * 0.02 * lunge)
        p.ellipse(hc[0], hc[1], H * 0.20, H * 0.17, body_d, outline=out, width=1.8)
        # eyes (cluster)
        for k in range(4):
            p.ellipse(hc[0] + face[0] * H * 0.10 + (k - 1.5) * lat[0] * H * 0.04, hc[1] - H * 0.02 + (k % 2) * H * 0.03, H * 0.025, H * 0.025, eye)
        # fangs
        for s in (-1, 1):
            f0 = (hc[0] + face[0] * H * 0.12, hc[1] + H * 0.10)
            f1 = (f0[0] + face[0] * H * 0.10 + lat[0] * s * H * 0.05, f0[1] + H * 0.10)
            p.capsule(f0[0], f0[1], f1[0], f1[1], H * 0.045, (232, 224, 200), outline=out, outline_w=1.0)
    elif kind == "scarab":
        for i in range(6):
            side = -1 if i % 2 == 0 else 1
            front = (i // 2) - 1
            base = (cx + face[0] * H * 0.14 * front + lat[0] * side * H * 0.20, cy + lat[1] * side * H * 0.08)
            ph = phase + i * 0.9
            knee = (base[0] + lat[0] * side * H * 0.28 + face[0] * H * 0.05 * front, base[1] - H * 0.14)
            foot = (knee[0] + lat[0] * side * H * 0.12 + face[0] * math.sin(ph) * H * 0.10, -H * 0.03 + (i % 2) * H * 0.05 * abs(fy) + lat[1] * side * H * 0.1)
            p.capsule(base[0], base[1], knee[0], knee[1], H * 0.07, body_d, outline=out, outline_w=1.0)
            p.capsule(knee[0], knee[1], foot[0], foot[1], H * 0.055, body_d, outline=out, outline_w=1.0)
        # shell
        p.ellipse(cx - face[0] * H * 0.08, cy - H * 0.04, H * 0.44, H * 0.30, body, outline=out, width=1.9)
        p.ellipse(cx - face[0] * H * 0.08 - lat[0] * 0.0 - H * 0.10, cy - H * 0.14, H * 0.26, H * 0.13, body_l)
        p.line([(cx - face[0] * H * 0.50, cy), (cx + face[0] * H * 0.30, cy)], body_d, H * 0.035)
        for k in range(2):
            p.line([(cx - face[0] * H * 0.30 + face[0] * k * H * 0.30, cy - H * 0.28), (cx - face[0] * H * 0.26 + face[0] * k * H * 0.30, cy + H * 0.20)], body_d, H * 0.035)
        # head & horn
        hc = (cx + face[0] * H * 0.36 + face[0] * lunge * H * 0.10, cy + H * 0.02)
        p.ellipse(hc[0], hc[1], H * 0.18, H * 0.15, body_d, outline=out, width=1.6)
        p.capsule(hc[0] + face[0] * H * 0.10, hc[1] - H * 0.02, hc[0] + face[0] * H * 0.36, hc[1] - H * 0.20, H * 0.07, pal.get("horn", (220, 200, 150)), outline=out, outline_w=1.0)
        for s in (-1, 1):
            if fy > -0.3:
                p.ellipse(hc[0] + face[0] * H * 0.06 + s * lat[0] * H * 0.08, hc[1] - H * 0.03, H * 0.03, H * 0.035, eye)
    elif kind == "maggot":
        hc = None
        nseg = 7
        spine = []
        for k in range(nseg):
            t = k / (nseg - 1)
            sx = cx - face[0] * H * 0.45 + face[0] * H * 0.90 * t + math.sin(phase + k * 0.9) * H * 0.03
            sy = cy + H * 0.05 + math.sin(t * math.pi) * H * 0.05 + math.cos(phase + k * 0.8) * H * 0.025 - (t ** 2) * H * 0.05
            spine.append((sx, sy, t))
        for (sx, sy, t) in reversed(spine):
            r = H * (0.16 + 0.07 * math.sin(t * math.pi))
            p.ellipse(sx, sy, r, r * 0.85, mix(body, body_l, t * 0.5), outline=out, width=1.6)
            p.ellipse(sx - r * 0.3, sy - r * 0.35, r * 0.45, r * 0.35, body_l)
        hx, hy, _ = spine[-1]
        hx += face[0] * lunge * H * 0.16; hy += face[1] * lunge * H * 0.08
        # mandibles
        for s in (-1, 1):
            b0 = (hx + face[0] * H * 0.08 + lat[0] * s * H * 0.05, hy)
            b1 = (b0[0] + face[0] * H * 0.22 + lat[0] * s * H * 0.11, b0[1] + H * 0.03)
            p.capsule(b0[0], b0[1], b1[0], b1[1], H * 0.06, pal.get("fang", (224, 212, 176)), outline=out, outline_w=1.0)
        # mouth
        p.ellipse(hx + face[0] * H * 0.12, hy + H * 0.02, H * 0.08, H * 0.07, (40, 16, 16), outline=out, width=1.0)
        for s in (-1, 1):
            if fy > -0.3:
                p.ellipse(hx + s * lat[0] * H * 0.06 + face[0] * H * 0.04, hy - H * 0.06, H * 0.03, H * 0.03, eye)
        # spikes along back
        for (sx, sy, t) in spine[1:-1]:
            p.poly([(sx - H * 0.03, sy - H * 0.12), (sx, sy - H * 0.24), (sx + H * 0.03, sy - H * 0.12)], body_d, outline=out, width=1.0)
    elif kind == "hawk":
        # body
        p.ellipse(cx, cy, H * 0.24, H * 0.16, body, outline=out, width=1.8)
        p.ellipse(cx - H * 0.04, cy - H * 0.04, H * 0.14, H * 0.08, body_l)
        # tail feathers
        for k in (-1, 0, 1):
            t0 = (cx - face[0] * H * 0.18, cy)
            t1 = (cx - face[0] * H * 0.50, cy + H * 0.08 + k * H * 0.07)
            p.poly([t0, (t1[0] + H * 0.05, t1[1]), t1, (t1[0] - H * 0.02, t1[1] - H * 0.05)], pal.get("tail", body_d), outline=out, width=1.3)
        # wings
        fl = math.sin((phase if anim == "walk" else frame / max(1, nframes - 1) * math.tau) * 1.0) * 0.5
        if anim == "attack":
            fl = [0.5, 0.1, -0.3, 0.1][frame % 4]
        for s in (-1, 1):
            ax = lat[0] * s if abs(lat[0]) > 0.2 else (s * 1.0) * (0.55 + 0.45 * abs(fy))
            rootp = (cx + ax * H * 0.06, cy - H * 0.02)
            elbow = (rootp[0] + ax * H * 0.36, rootp[1] - H * (0.28 + fl * 0.30))
            tip = (elbow[0] + ax * H * 0.34, elbow[1] + H * (0.10 + fl * 0.40))
            tipb = (elbow[0] + ax * H * 0.12, elbow[1] + H * (0.30 + fl * 0.35))
            p.poly([rootp, elbow, tip, vlerp(tip, tipb, 0.5), tipb, (rootp[0] + ax * H * 0.08, rootp[1] + H * 0.08)], pal.get("wing", body), outline=out, width=1.6)
            p.line([rootp, elbow, tip], body_l, max(1.2, H * 0.02))
            for k in range(3):
                fe = vlerp(elbow, tip, 0.45 + k * 0.25)
                p.line([elbow, (fe[0], fe[1] + H * 0.12)], body_d, max(1.0, H * 0.018))
        # head
        hc = (cx + face[0] * H * 0.28 + face[0] * lunge * H * 0.08, cy - H * 0.06)
        p.ellipse(hc[0], hc[1], H * 0.12, H * 0.11, body, outline=out, width=1.5)
        # beak
        p.poly([(hc[0] + face[0] * H * 0.08, hc[1] - H * 0.02), (hc[0] + face[0] * H * 0.26, hc[1] + H * 0.02), (hc[0] + face[0] * H * 0.08, hc[1] + H * 0.05)], pal.get("beak", (214, 174, 70)), outline=out, width=1.0)
        for s in (-1, 1):
            if fy > -0.3:
                p.ellipse(hc[0] + face[0] * H * 0.03 + s * lat[0] * H * 0.05, hc[1] - H * 0.02, H * 0.025, H * 0.028, eye)
    return

# ---------------------------------------------------------------------------
# archetype configs
# ---------------------------------------------------------------------------
def P(skin=(214, 168, 130), primary=(110, 62, 44), secondary=(70, 52, 36), metal=(166, 168, 178), hair=(44, 32, 24), **kw):
    d = {"skin": skin, "primary": primary, "secondary": secondary, "metal": metal, "hair": hair}
    d.update(kw)
    return d

PALETTES = {}

def hero_configs():
    return {
        "hero_amazon": dict(height=84, bulk=0.92, outfit="leather", weapon="spear", offhand="round", headgear="none", hair="ponytail",
                            pal=P(skin=(216, 170, 130), primary=(118, 52, 38), secondary=(84, 56, 36), metal=(176, 160, 120), hair=(150, 54, 30),
                                  shield=(130, 54, 40), shield_trim=(206, 176, 100), primary_l=(160, 82, 58), hair_l=(196, 96, 50))),
        "hero_sorceress": dict(height=82, bulk=0.84, outfit="robe", weapon="staff", offhand=None, headgear="none", hair="long", atk_style="cast", short_sleeves=False,
                               pal=P(skin=(224, 182, 148), primary=(42, 50, 112), secondary=(36, 30, 52), metal=(190, 160, 90), hair=(38, 28, 34),
                                     trim=(204, 174, 96), glow=(120, 190, 255), wood=(70, 54, 44), primary_l=(74, 86, 160), hair_l=(86, 60, 66))),
        "hero_necro": dict(height=84, bulk=0.9, outfit="robe", weapon="staff", offhand=None, headgear="hood", hair="short", atk_style="cast",
                           pal=P(skin=(176, 168, 146), primary=(38, 40, 38), secondary=(70, 62, 52), metal=(160, 160, 150), hair=(24, 22, 22),
                                 trim=(120, 132, 96), glow=(120, 230, 140), wood=(92, 86, 74), skull=True)),
        "hero_paladin": dict(height=88, bulk=1.06, outfit="plate", weapon="sword", offhand="kite", headgear="none", hair="short", cape=None,
                             pal=P(skin=(222, 178, 144), primary=(150, 152, 164), secondary=(60, 54, 48), metal=(170, 174, 188), hair=(92, 70, 44),
                                   tabard_col=(216, 210, 196), trim=(176, 48, 40), shield=(220, 214, 200), shield_trim=(196, 164, 84),
                                   metal_l=(228, 232, 240), metal_d=(92, 94, 108))),
        "hero_barbarian": dict(height=92, bulk=1.22, outfit="bare", weapon="greatsword", offhand=None, headgear="none", hair="long", hunch=0.15,
                               pal=P(skin=(206, 150, 110), primary=(110, 74, 48), secondary=(72, 52, 34), metal=(150, 150, 156), hair=(46, 32, 22),
                                     kilt_col=(92, 66, 44), tattoo=True)),
    }

def npc_configs():
    return {
        "npc_priestess": dict(height=84, bulk=0.9, outfit="robe", weapon="none", offhand=None, headgear="hood", hair="long",
                              pal=P(skin=(212, 170, 136), primary=(104, 36, 40), secondary=(52, 36, 34), metal=(214, 180, 96), hair=(58, 36, 30),
                                    trim=(214, 180, 96), primary_l=(150, 62, 58))),
        "npc_rogue": dict(height=84, bulk=0.92, outfit="leather", weapon="sword", offhand="round", headgear="none", hair="ponytail", cape=(78, 30, 32),
                          pal=P(skin=(214, 168, 132), primary=(64, 52, 44), secondary=(48, 40, 34), metal=(156, 154, 146), hair=(36, 28, 26),
                                shield=(72, 58, 48), shield_trim=(170, 146, 90))),
        "npc_smith": dict(height=88, bulk=1.2, outfit="leather", weapon="hammer", offhand=None, headgear="none", hair="short", cape=None,
                          pal=P(skin=(204, 156, 118), primary=(86, 62, 42), secondary=(62, 44, 30), metal=(150, 148, 146), hair=(70, 48, 32))),
        "npc_merchant": dict(height=82, bulk=1.18, outfit="leather", weapon="none", offhand=None, headgear="hat", hair="short",
                             pal=P(skin=(208, 162, 124), primary=(82, 104, 62), secondary=(84, 60, 36), metal=(190, 160, 80), hair=(120, 110, 100),
                                   trim=(190, 160, 80))),
        "npc_oldman": dict(height=82, bulk=0.92, outfit="robe", weapon="staff", offhand=None, headgear="hood", hair="beard", hunch=0.2, atk_style="cast",
                           pal=P(skin=(202, 172, 142), primary=(44, 46, 74), secondary=(46, 40, 36), metal=(190, 170, 110), hair=(206, 204, 198),
                                 trim=(190, 170, 110), glow=(140, 200, 255), wood=(84, 64, 44))),
        "npc_guard": dict(height=88, bulk=1.08, outfit="plate", weapon="spear", offhand="kite", headgear="helm", hair="short", cape=(140, 30, 30),
                          pal=P(skin=(212, 166, 130), primary=(110, 112, 124), secondary=(54, 50, 48), metal=(150, 154, 166), hair=(60, 46, 36),
                                tabard_col=(150, 36, 34), trim=(196, 168, 90), shield=(140, 32, 30), shield_trim=(200, 172, 96))),
        "npc_angel": dict(height=92, bulk=1.0, outfit="robe", weapon="none", offhand=None, headgear="hood_dark", hair="bald", wings=True,
                          pal=P(skin=(226, 214, 170), primary=(226, 222, 204), secondary=(196, 190, 170), metal=(250, 224, 140), hair=(230, 226, 210),
                                trim=(250, 224, 140), wing=(224, 224, 232), glow=(255, 236, 160), primary_l=(255, 252, 240), primary_d=(150, 146, 134))),
    }

def monster_configs():
    cfgs = {
        "fallen": dict(height=62, bulk=0.82, outfit="skin", weapon="dagger", offhand=None, headgear="none", hair="bald", legs="normal", hunch=0.25, big_head=True, kilt=True,
                       pal=P(skin=(150, 76, 56), primary=(110, 84, 54), secondary=(96, 70, 44), metal=(150, 140, 120), hair=(40, 26, 20),
                             kilt_col=(98, 72, 44), horn=(190, 178, 150), eye_glow=(255, 196, 70), skin_d=(84, 38, 30), skin_l=(196, 112, 80)), horns="small", ears=True, tail=None),
        "shaman": dict(height=76, bulk=0.92, outfit="robe", weapon="staff", offhand=None, headgear="hood", hair="none", hunch=0.428, atk_style="cast",
                       pal=P(skin=(116, 130, 84), primary=(92, 68, 42), secondary=(58, 44, 30), metal=(160, 140, 100), hair=(40, 30, 22),
                             trim=(150, 66, 40), glow=(255, 130, 40), wood=(80, 60, 40), primary_l=(126, 94, 60)), mask=True, ears=True),
        "zombie": dict(height=82, bulk=1.05, outfit="rags", weapon="none", offhand=None, headgear="none", hair="bald", hunch=0.45, short_sleeves=True, tabard=False,
                       pal=P(skin=(112, 128, 86), primary=(74, 68, 58), secondary=(74, 68, 58), metal=(120, 120, 110), hair=(40, 40, 34), skin_d=(62, 74, 48), skin_l=(148, 162, 114))),
        "mummy": dict(height=82, bulk=1.02, outfit="rags", weapon="none", offhand=None, headgear="wraps", hair="bald", hunch=0.42, short_sleeves=False, tabard=False, wraps=True,
                       pal=P(skin=(146, 136, 108), primary=(170, 162, 132), secondary=(160, 152, 124), metal=(120, 120, 110), hair=(80, 72, 58),
                             skin_d=(96, 88, 68), skin_l=(192, 184, 154), bandage=(202, 194, 162), eye_glow=(120, 240, 170))),
        "skeleton": dict(height=84, bulk=0.95, outfit="skeleton", weapon="rustysword", offhand="round", headgear="none", hair="bald", tabard=True,
                         pal=P(skin=(208, 200, 180), primary=(70, 60, 52), secondary=(60, 54, 48), metal=(160, 140, 110), hair=(200, 190, 170),
                               bone=(210, 202, 180), shield=(104, 80, 54), shield_trim=(150, 128, 86), eye_glow=(150, 220, 255)), tatters=False),
        "skeleton_archer": dict(height=84, bulk=0.9, outfit="skeleton", weapon="bow", offhand=None, headgear="none", hair="bald", atk_style="bow",
                                pal=P(skin=(208, 200, 180), primary=(70, 60, 52), secondary=(60, 54, 48), metal=(160, 140, 110), hair=(200, 190, 170),
                                      bone=(210, 202, 180), wood=(96, 70, 42), eye_glow=(255, 140, 60)), tatters=False, quiver=True),
        "rogue_archer": dict(height=84, bulk=0.88, outfit="leather", weapon="bow", offhand=None, headgear="hood_dark", hair="ponytail", atk_style="bow", cape=(74, 26, 28),
                             pal=P(skin=(196, 156, 126), primary=(52, 44, 42), secondary=(46, 38, 36), metal=(140, 130, 120), hair=(26, 22, 22),
                                   wood=(86, 60, 38), eye_glow=(255, 150, 60), primary_l=(86, 72, 68))),
        "goatman": dict(height=88, bulk=1.12, outfit="beast", weapon="axe", offhand=None, headgear="none", hair="none", legs="beast", hunch=0.3, horns="big", tail=True,
                        pal=P(skin=(124, 98, 72), primary=(104, 78, 56), secondary=(72, 52, 36), metal=(150, 144, 132), hair=(60, 44, 32),
                              fur=(104, 80, 58), horn=(190, 176, 146), kilt_col=(92, 66, 44), eye_glow=(250, 190, 70), skin_d=(70, 52, 38), skin_l=(164, 134, 102))),
        "brute": dict(height=106, bulk=1.5, outfit="bare", weapon="club", offhand=None, headgear="none", hair="bald", hunch=0.35, big_head=False, tabard=True,
                      pal=P(skin=(138, 112, 92), primary=(100, 78, 60), secondary=(72, 54, 40), metal=(150, 140, 120), hair=(40, 30, 24),
                            kilt_col=(96, 70, 46), fur=(128, 104, 78), eye_glow=(255, 160, 60), skin_d=(74, 56, 44), skin_l=(182, 152, 128)), torso_hair=True),
        "quillrat": dict(kind="rat", height=62, pal={"body": (104, 80, 58), "belly": (156, 132, 100), "spike": (224, 208, 164), "eye_glow": (255, 180, 60)}),
        "hawk": dict(kind="hawk", height=72, pal={"body": (92, 58, 40), "belly": (144, 100, 66), "wing": (104, 66, 46), "beak": (220, 180, 80), "eye_glow": (255, 190, 70), "tail": (70, 44, 32)}),
        "maggot": dict(kind="maggot", height=64, pal={"body": (132, 116, 82), "belly": (176, 160, 118), "fang": (228, 218, 190), "eye_glow": (250, 210, 100)}),
        "spider": dict(kind="spider", height=72, pal={"body": (44, 38, 44), "belly": (76, 64, 72), "mark": (200, 70, 40), "eye_glow": (255, 90, 60)}),
        "scarab": dict(kind="scarab", height=58, pal={"body": (120, 104, 52), "belly": (180, 156, 84), "horn": (220, 200, 140), "eye_glow": (255, 200, 80)}),
        "bandit": dict(height=88, bulk=1.05, outfit="leather", weapon="sword", offhand="buckler", headgear="mask", hair="short", hunch=0.1,
                       pal=P(skin=(190, 148, 112), primary=(72, 62, 50), secondary=(66, 52, 38), metal=(150, 146, 136), hair=(36, 28, 24),
                             shield=(82, 62, 42), shield_trim=(150, 130, 86))),
        "knight": dict(height=96, bulk=1.2, outfit="plate", weapon="greatsword", offhand="kite", headgear="horned_helm", hair="none", cape=(44, 24, 28),
                       pal=P(skin=(150, 150, 156), primary=(64, 62, 74), secondary=(40, 38, 44), metal=(118, 120, 134), hair=(30, 28, 30),
                             tabard_col=(76, 28, 30), trim=(170, 130, 70), shield=(70, 52, 58), shield_trim=(160, 140, 100),
                             metal_l=(186, 190, 204), metal_d=(60, 60, 72), eye_glow=(255, 90, 50)), spikes=True),
        "succubus": dict(height=88, bulk=0.9, outfit="bare", weapon="none", offhand=None, headgear="none", hair="long", atk_style="cast", wings=True, horns="small", tabard=True,
                         pal=P(skin=(164, 76, 104), primary=(70, 30, 60), secondary=(96, 40, 70), metal=(190, 160, 100), hair=(40, 24, 36),
                               wing=(80, 36, 66), kilt_col=(70, 30, 60), eye_glow=(255, 120, 220), glow=(255, 100, 220), horn=(220, 206, 180), skin_d=(96, 40, 64), skin_l=(204, 112, 140))),
    }
    return cfgs

def small_cfg(cfg):
    return cfg

# ---------------------------------------------------------------------------
# frame rendering & atlas build
# ---------------------------------------------------------------------------
def render_frame(cfg, dir_idx, anim, frame, nframes):
    p = Pen(FW, FH, FOOT_X, FOOT_Y, ss=3)
    kind = cfg.get("kind")
    if kind in ("rat", "spider", "scarab", "maggot", "hawk"):
        draw_quadruped(p, cfg, dir_idx, anim, frame, nframes)
    else:
        draw_humanoid(p, cfg, dir_idx, anim, frame, nframes)
    img = p.finish()
    img = outline_img(img, (10, 8, 10, 255), 1)
    return img

def build_atlas(cfg):
    anims = {}
    row = 0
    rows_meta = {}
    total_rows = sum(5 for _ in ANIMS)
    sheet = Image.new("RGBA", (FW * 4, FH * total_rows), (0, 0, 0, 0))
    for anim, nframes, fps in ANIMS:
        rows_meta[anim] = {"start": row, "n": nframes, "fps": fps}
        for d in range(5):
            for f in range(nframes):
                img = render_frame(cfg, d, anim, f, nframes)
                sheet.alpha_composite(img, (f * FW, row * FH))
            row += 1
    return sheet, rows_meta

def build_chars(manifest, only=None, preview=True):
    chars = manifest.get("chars", {})
    cfgs = {}
    cfgs.update(hero_configs()); cfgs.update(npc_configs()); cfgs.update(monster_configs())
    for name, cfg in cfgs.items():
        if only and name not in only:
            continue
        sheet, rows = build_atlas(cfg)
        fname = f"char_{name}.png"
        save_img(sheet, fname)
        chars[name] = {"file": fname, "fw": FW, "fh": FH, "dirs": ["S", "SE", "E", "NE", "N"],
                       "mirror": {"W": "E", "SW": "SE", "NW": "NE"},
                       "anims": rows, "kind": cfg.get("kind", "humanoid")}
        print("char", name, sheet.size)
    manifest["chars"] = chars
    save_manifest(manifest)
    if preview:
        make_preview(manifest)

def make_preview(manifest, names=None):
    chars = manifest["chars"]
    names = names or list(chars.keys())
    rows_out = []
    # preview: for each char: S idle0, SE idle0, E idle0, S attack2, S walk1
    picks = [("idle", 0, "S"), ("idle", 0, "SE"), ("idle", 0, "E"), ("idle", 0, "N"), ("walk", 1, "S"), ("attack", 2, "S"), ("attack", 1, "E")]
    dir_index = {"S": 0, "SE": 1, "E": 2, "NE": 3, "N": 4}
    per_row = 5
    W = per_row * (len(picks) * FW + 8); H = ((len(names) + per_row - 1) // per_row) * (FH + 4)
    canvas = Image.new("RGBA", (W, H), (26, 24, 28, 255))
    for i, name in enumerate(names):
        meta = chars[name]
        sheet = Image.open(os.path.join(GEN, meta["file"]))
        bx = (i % per_row) * (len(picks) * FW + 8); by = (i // per_row) * (FH + 4)
        for j, (anim, fr, dname) in enumerate(picks):
            ri = meta["anims"][anim]["start"] + dir_index[dname]
            if fr >= meta["anims"][anim]["n"]: fr = 0
            tile = sheet.crop((fr * FW, ri * FH, fr * FW + FW, ri * FH + FH))
            canvas.alpha_composite(tile, (bx + j * FW, by))
    scale = min(1.0, 1600 / W)
    if scale < 1:
        canvas = canvas.resize((int(W * scale), int(H * scale)), Image.LANCZOS)
    canvas.save(os.path.join(ROOT, "shots", "preview_chars.png"))

if __name__ == "__main__":
    import sys
    m = load_manifest()
    only = sys.argv[1:] or None
    build_chars(m, only=only)
