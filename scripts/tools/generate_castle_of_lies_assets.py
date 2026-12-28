#!/usr/bin/env python3
"""
Procedural crisp pixel-art generator for Castle of Lies (World 1: Castle of Shadows, Stage 1).
2D side-scrolling arcade scale matching Retro Rage Arcade:
- The Shadow character with Shadow Blade melee attack & Blade Deflection parry (zero physical shield)
- Stage 1 basic sword-wielding Blade Enemy (idle, walk, windup, attack, hit stagger, death)
- Medieval castle environment (sky keep, parallax towers & arcade, masonry, floor, ceiling vault,
  pillars, arches, heavy entrance & locked/unlocked sanctum exit gates, torches, banners, spikes)
- Touch action icons: Shadow Blade Attack, Blade Deflection, Jump.
"""

import math
import os
from PIL import Image, ImageDraw

OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
    "assets",
    "sprites",
)


def save_img(name: str, img: Image.Image) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, f"{name}.png")
    img.save(path, "PNG")


def rect(draw: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int, col) -> None:
    if w <= 0 or h <= 0:
        return
    draw.rectangle([x, y, x + w - 1, y + h - 1], fill=col)


# ==============================================================================
# 1. THE SHADOW — Playable Character (Shadow Blade + Blade Deflection)
# ==============================================================================
def draw_shadow_frame(pose: str = "idle", run_phase: int = 0) -> Image.Image:
    """
    44px tall dark-fantasy Shadow survivor. Attack/deflect poses extend slightly wider (52x44)
    so Shadow Blade arcs cleanly ahead while keeping center grounded identically.
    """
    w = 52 if pose in ("attack", "deflect") else 36
    h = 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    cloak_dark = (22, 22, 34, 255)
    cloak_mid = (42, 44, 68, 255)
    cloak_hi = (74, 78, 114, 255)
    cloak_trim = (118, 102, 166, 255)
    armor_steel = (112, 122, 146, 255)
    armor_hi = (164, 174, 202, 255)
    boots_col = (34, 30, 44, 255)
    void_face = (8, 8, 14, 255)
    eye_glow = (255, 226, 130, 255)
    buckle_gold = (222, 180, 76, 255)
    blade_core = (224, 212, 255, 255)
    blade_edge = (158, 124, 250, 255)
    blade_slash = (182, 146, 255, 215)

    cx = 18
    bob = 0
    if pose == "run":
        bob = -1 if run_phase in (0, 2) else 1
    elif pose in ("jump", "double_jump"):
        bob = -2
    elif pose == "fall":
        bob = 1

    if pose == "double_jump":
        for ang in range(0, 360, 24):
            rad = math.radians(ang)
            rx = int(round(cx + math.cos(rad) * 14.0))
            ry = int(round(24 + math.sin(rad) * 7.0))
            rect(d, rx - 1, ry - 1, 2, 2, (165, 136, 255, 200))
        rect(d, 4, 31, 28, 3, (148, 120, 240, 150))

    if pose == "death":
        rect(d, 4, 30, 28, 9, cloak_dark)
        rect(d, 6, 31, 22, 5, cloak_mid)
        rect(d, 8, 28, 14, 5, cloak_hi)
        rect(d, 10, 35, 18, 2, cloak_trim)
        rect(d, 26, 34, 6, 4, boots_col)
        rect(d, 6, 32, 3, 2, (180, 80, 100, 210))
        return img

    # Back cape
    trail = 0
    if pose == "run":
        trail = -4 + (run_phase % 2) * -1
    elif pose in ("jump", "double_jump", "attack"):
        trail = -3
    elif pose == "fall":
        trail = -2

    rect(d, 6 + trail, 17 + bob, 14, 17, cloak_dark)
    rect(d, 5 + trail, 22 + bob, 10, 13, cloak_mid)
    rect(d, 5 + trail, 33 + bob, 8, 2, cloak_trim)
    if trail < 0:
        rect(d, 3 + trail, 27 + bob, 4, 7, cloak_mid)

    # Legs
    if pose == "run":
        offsets = [(-4, 4), (-1, 1), (4, -4), (1, -1)]
        lx, rx = offsets[run_phase % 4]
        rect(d, cx - 5 + lx, 31 + bob, 4, 9, cloak_dark)
        rect(d, cx - 5 + lx, 37 + bob, 5, 4, boots_col)
        rect(d, cx + 1 + rx, 31 + bob, 4, 9, cloak_dark)
        rect(d, cx + 1 + rx, 37 + bob, 5, 4, boots_col)
    elif pose in ("jump", "double_jump"):
        rect(d, cx - 6, 29 + bob, 5, 7, cloak_dark)
        rect(d, cx - 7, 34 + bob, 5, 4, boots_col)
        rect(d, cx + 2, 27 + bob, 5, 7, cloak_dark)
        rect(d, cx + 3, 32 + bob, 5, 4, boots_col)
    elif pose == "fall":
        rect(d, cx - 6, 31 + bob, 4, 9, cloak_dark)
        rect(d, cx - 7, 38 + bob, 5, 4, boots_col)
        rect(d, cx + 2, 30 + bob, 4, 9, cloak_dark)
        rect(d, cx + 2, 37 + bob, 5, 4, boots_col)
    elif pose == "attack":
        # Forward lunge stance
        rect(d, cx - 7, 31 + bob, 4, 9, cloak_dark)
        rect(d, cx - 8, 38 + bob, 5, 4, boots_col)
        rect(d, cx + 3, 30 + bob, 5, 9, cloak_dark)
        rect(d, cx + 4, 37 + bob, 5, 4, boots_col)
    else:
        rect(d, cx - 5, 31 + bob, 4, 9, cloak_dark)
        rect(d, cx - 6, 38 + bob, 5, 4, boots_col)
        rect(d, cx + 1, 31 + bob, 4, 9, cloak_dark)
        rect(d, cx + 1, 38 + bob, 5, 4, boots_col)

    # Tunic & belt
    rect(d, cx - 6, 17 + bob, 12, 15, cloak_dark)
    rect(d, cx - 5, 18 + bob, 10, 13, cloak_mid)
    rect(d, cx - 6, 27 + bob, 12, 2, (48, 34, 28, 255))
    rect(d, cx - 2, 27 + bob, 4, 2, buckle_gold)

    # Pauldrons
    rect(d, cx - 8, 16 + bob, 16, 6, cloak_mid)
    rect(d, cx - 9, 17 + bob, 5, 5, armor_steel)
    rect(d, cx - 8, 17 + bob, 3, 2, armor_hi)
    rect(d, cx + 4, 17 + bob, 5, 5, armor_steel)
    rect(d, cx + 5, 17 + bob, 3, 2, armor_hi)
    rect(d, cx - 6, 21 + bob, 12, 2, cloak_trim)

    # Hood & eyes
    rect(d, cx - 6, 6 + bob, 12, 11, cloak_dark)
    rect(d, cx - 5, 4 + bob, 9, 4, cloak_mid)
    rect(d, cx - 7, 2 + bob, 6, 3, cloak_mid)
    rect(d, cx - 8, 1 + bob, 4, 2, cloak_hi)
    rect(d, cx - 4, 7 + bob, 10, 9, cloak_mid)
    rect(d, cx - 2, 8 + bob, 7, 7, cloak_hi)
    rect(d, cx - 1, 9 + bob, 6, 6, void_face)
    rect(d, cx + 1, 11 + bob, 2, 2, eye_glow)
    rect(d, cx + 4, 11 + bob, 1, 2, eye_glow)

    # Shadow Blade poses (carried at hip normally, sweeping slash in attack, diagonal parry in deflect)
    if pose == "attack":
        # Extended arm + gleaming horizontal Shadow Blade thrust/slash + spectral arc
        rect(d, cx + 5, 20 + bob, 8, 4, armor_steel)
        rect(d, cx + 12, 18 + bob, 2, 8, buckle_gold)  # crossguard
        rect(d, cx + 14, 20 + bob, 18, 4, blade_edge)
        rect(d, cx + 14, 21 + bob, 16, 2, blade_core)
        # Crescent slash smear
        d.arc([cx + 6, 8, cx + 33, 35], start=-65, end=65, fill=blade_slash, width=3)
        d.arc([cx + 9, 10, cx + 32, 33], start=-50, end=50, fill=blade_core, width=1)
    elif pose == "deflect":
        # Raised blade parry stance — diagonal blade held forward with golden-violet deflect glint
        rect(d, cx + 4, 19 + bob, 7, 4, armor_steel)
        rect(d, cx + 9, 22 + bob, 5, 2, buckle_gold)  # crossguard
        # Angled steel/spectral blade guarding front torso-head line
        for step in range(17):
            bx = cx + 11 + step // 2
            by = 23 + bob - step
            rect(d, bx, by, 3, 2, blade_edge)
            rect(d, bx + 1, by, 1, 2, blade_core)
        # Parry spark star along edge
        rect(d, cx + 14, 12 + bob, 7, 2, (255, 240, 176, 245))
        rect(d, cx + 16, 10 + bob, 3, 6, (255, 248, 216, 255))
    else:
        # Forearm & resting sheathed/low Shadow Blade hilt hint
        arm_x = cx + 4 if pose != "run" else cx + (3 if run_phase % 2 == 0 else 1)
        rect(d, arm_x, 21 + bob, 4, 7, armor_steel)
        rect(d, arm_x + 1, 22 + bob, 2, 3, armor_hi)
        # Low trailing Shadow Blade behind hip
        rect(d, cx - 10, 27 + bob, 8, 2, blade_edge)
        rect(d, cx - 3, 26 + bob, 2, 4, buckle_gold)

    return img


# ==============================================================================
# 2. STAGE 1 BASIC ENEMY — Castle Blade Enemy (46x44 Sword Soldier)
# ==============================================================================
def draw_blade_enemy_frame(pose: str = "idle", walk_phase: int = 0) -> Image.Image:
    """
    Normal medieval castle sword soldier: iron nasal helmet, chainmail coif,
    crimson castle surcoat over dark steel armor, steel broadsword.
    Poses: idle, walk_1, walk_2, windup, attack, hit, death.
    """
    w = 50 if pose in ("windup", "attack") else 38
    h = 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    helm_dark = (68, 74, 92, 255)
    helm_hi = (144, 154, 180, 255)
    armor_d = (42, 46, 58, 255)
    surcoat_red = (156, 36, 46, 255)
    surcoat_hi = (196, 54, 66, 255)
    skin_shadow = (22, 16, 20, 255)
    eye_red = (255, 92, 84, 255)
    boots_c = (32, 26, 28, 255)
    steel_blade = (196, 208, 232, 255)
    steel_hi = (242, 248, 255, 255)
    hilt_gold = (196, 154, 64, 255)

    cx = 18
    bob = -1 if (pose == "walk" and walk_phase == 0) else 0

    if pose == "death":
        # Collapsed armored castle soldier
        rect(d, 3, 31, 30, 8, armor_d)
        rect(d, 6, 29, 18, 6, surcoat_red)
        rect(d, 22, 30, 10, 8, helm_dark)
        rect(d, 24, 31, 6, 3, helm_hi)
        # Dropped sword lying flat
        rect(d, 4, 39, 16, 2, steel_blade)
        rect(d, 2, 38, 2, 4, hilt_gold)
        return img

    if pose == "hit":
        # White/crimson recoil hit flash stance leaning back
        helm_dark = (232, 164, 164, 255)
        helm_hi = (255, 232, 232, 255)
        surcoat_red = (245, 92, 102, 255)
        cx -= 2

    # Boots / Legs
    if pose == "walk":
        lx, rx = (-3, 3) if walk_phase == 0 else (3, -3)
        rect(d, cx - 5 + lx, 31 + bob, 4, 9, armor_d)
        rect(d, cx - 5 + lx, 37 + bob, 5, 4, boots_c)
        rect(d, cx + 1 + rx, 31 + bob, 4, 9, armor_d)
        rect(d, cx + 1 + rx, 37 + bob, 5, 4, boots_c)
    elif pose == "attack":
        rect(d, cx - 7, 31, 4, 9, armor_d)
        rect(d, cx - 8, 38, 5, 4, boots_c)
        rect(d, cx + 3, 31, 5, 9, armor_d)
        rect(d, cx + 4, 38, 5, 4, boots_c)
    else:
        rect(d, cx - 5, 31 + bob, 4, 9, armor_d)
        rect(d, cx - 6, 38 + bob, 5, 4, boots_c)
        rect(d, cx + 1, 31 + bob, 4, 9, armor_d)
        rect(d, cx + 1, 38 + bob, 5, 4, boots_c)

    # Armored Torso + Crimson Castle Tabard
    rect(d, cx - 6, 17 + bob, 12, 15, armor_d)
    rect(d, cx - 4, 18 + bob, 9, 13, surcoat_red)
    rect(d, cx - 3, 19 + bob, 5, 9, surcoat_hi)
    rect(d, cx - 6, 27 + bob, 12, 2, (36, 28, 24, 255))
    rect(d, cx - 1, 27 + bob, 3, 2, hilt_gold)
    # Shoulder plates
    rect(d, cx - 8, 17 + bob, 5, 5, helm_dark)
    rect(d, cx - 7, 17 + bob, 3, 2, helm_hi)
    rect(d, cx + 4, 17 + bob, 5, 5, helm_dark)
    rect(d, cx + 5, 17 + bob, 3, 2, helm_hi)

    # Iron Medieval Nasal Helmet + Glowing Visor Slit
    rect(d, cx - 6, 6 + bob, 12, 11, helm_dark)
    rect(d, cx - 5, 5 + bob, 10, 4, helm_hi)
    rect(d, cx + 1, 10 + bob, 5, 4, skin_shadow)
    rect(d, cx + 3, 10 + bob, 2, 5, helm_hi)  # nasal bridge
    rect(d, cx + 2, 11 + bob, 1, 2, eye_red)
    rect(d, cx + 5, 11 + bob, 1, 2, eye_red)

    # Sword Pose
    if pose == "windup":
        # Sword raised high above/behind head — crystal-clear melee attack telegraph
        rect(d, cx - 3, 13 + bob, 5, 6, helm_dark)
        rect(d, cx - 5, 11 + bob, 8, 2, hilt_gold)
        rect(d, cx - 8, 1 + bob, 4, 11, steel_blade)
        rect(d, cx - 7, 1 + bob, 2, 10, steel_hi)
        # Sharp danger glint at blade tip (still subtle, animation-based)
        rect(d, cx - 8, 0 + bob, 4, 2, (255, 180, 140, 240))
    elif pose == "attack":
        # Forward horizontal sword slash
        rect(d, cx + 5, 20, 7, 4, helm_dark)
        rect(d, cx + 11, 18, 2, 8, hilt_gold)
        rect(d, cx + 13, 20, 19, 4, steel_blade)
        rect(d, cx + 13, 21, 17, 2, steel_hi)
        d.arc([cx + 8, 10, cx + 32, 34], start=-50, end=50, fill=(255, 120, 100, 190), width=2)
    elif pose == "hit":
        rect(d, cx + 2, 22, 6, 4, helm_dark)
        rect(d, cx + 7, 23, 3, 6, hilt_gold)
        rect(d, cx + 5, 29, 3, 10, steel_blade)
    else:
        # Ready forward angled sword
        rect(d, cx + 4, 21 + bob, 5, 4, helm_dark)
        rect(d, cx + 8, 21 + bob, 3, 4, hilt_gold)
        for s in range(13):
            rect(d, cx + 10 + s // 2, 20 + bob - s // 2, 3, 2, steel_blade)
            rect(d, cx + 10 + s // 2, 20 + bob - s // 2, 1, 2, steel_hi)

    return img


# ==============================================================================
# 3. MEDIEVAL CASTLE ENVIRONMENT & DOOR BARRIERS
# ==============================================================================
def make_castle_sky_bg() -> Image.Image:
    w, h = 960, 540
    img = Image.new("RGBA", (w, h), (10, 11, 20, 255))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / float(h)
        r = int(10 + 18 * (t ** 1.2))
        g = int(11 + 17 * (t ** 1.15))
        b = int(20 + 28 * (t ** 1.1))
        d.line([(0, y), (w, y)], fill=(r, g, b, 255))

    mx, my = 735, 115
    for rad, col in [
        (82, (46, 52, 82, 34)),
        (56, (82, 92, 134, 62)),
        (36, (194, 204, 228, 220)),
        (30, (226, 232, 248, 255)),
    ]:
        d.ellipse([mx - rad, my - rad, mx + rad, my + rad], fill=col)

    rect(d, 0, 310, w, 70, (28, 32, 54, 48))
    rect(d, 0, 380, w, 160, (16, 18, 32, 95))
    return img


def make_castle_far() -> Image.Image:
    w, h = 960, 320
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    silhouette = (20, 22, 38, 245)
    trim = (34, 38, 62, 245)
    window_amber = (196, 132, 62, 180)
    window_moon = (114, 130, 176, 120)

    rect(d, 0, 160, w, 160, silhouette)
    for x in range(0, w, 32):
        rect(d, x, 146, 18, 16, silhouette)
        rect(d, x, 146, 18, 3, trim)

    for tx, ty, tw in [(60, 52, 110), (270, 88, 84), (450, 32, 130), (690, 74, 96), (840, 58, 100)]:
        rect(d, tx, ty, tw, h - ty, silhouette)
        rect(d, tx, ty, tw, 3, trim)
        if tw >= 110:
            for cx in range(tx + 4, tx + tw - 8, 22):
                rect(d, cx, ty - 14, 12, 14, silhouette)
                rect(d, cx, ty - 14, 12, 3, trim)
            rect(d, tx + tw // 3 - 4, ty + 30, 8, 22, window_amber)
            rect(d, tx + (2 * tw) // 3 - 4, ty + 30, 8, 22, window_moon)
        else:
            mid = tx + tw // 2
            roof_h = 44
            for ry in range(roof_h):
                rw = max(2, int((ry / float(roof_h)) * (tw + 10)))
                rect(d, mid - rw // 2, ty - roof_h + ry, rw, 1, (26, 28, 48, 250))
            rect(d, mid - 3, ty + 22, 6, 18, window_amber)
    return img


def make_castle_mid() -> Image.Image:
    w, h = 480, 320
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col_wall = (28, 30, 48, 235)
    col_pier = (38, 41, 64, 245)
    col_trim = (56, 60, 92, 245)

    rect(d, 0, 26, w, 46, col_wall)
    rect(d, 0, 26, w, 4, col_trim)
    rect(d, 0, 68, w, 4, col_trim)

    for px in (0, 160, 320):
        rect(d, px + 14, 34, 32, h - 34, col_pier)
        rect(d, px + 10, 64, 40, 10, col_trim)
        span_x = px + 46
        span_w = 114
        rect(d, span_x, 72, span_w, 28, col_wall)
        for ay in range(28):
            notch = int(span_w * (0.28 + 0.56 * (ay / 28.0)))
            nx = span_x + (span_w - notch) // 2
            rect(d, nx, 72 + ay, notch, 1, (0, 0, 0, 0))
            rect(d, nx - 3, 72 + ay, 3, 1, col_trim)
            rect(d, nx + notch, 72 + ay, 3, 1, col_trim)

    rect(d, 0, 248, w, 72, col_wall)
    rect(d, 0, 248, w, 4, col_trim)
    return img


def make_castle_wall_masonry() -> Image.Image:
    w, h = 128, 160
    img = Image.new("RGBA", (w, h), (26, 28, 42, 255))
    d = ImageDraw.Draw(img)
    mortar = (16, 17, 28, 255)
    tones = [(34, 36, 54, 255), (40, 42, 62, 255), (30, 32, 48, 255), (46, 49, 72, 255)]
    row_h = 20
    for row in range(h // row_h):
        y = row * row_h
        offset = 16 if row % 2 == 1 else 0
        for col_idx in range(-1, 5):
            bx = col_idx * 32 + offset
            tone = tones[(row * 5 + col_idx * 3) % len(tones)]
            rect(d, bx, y, 32, row_h, mortar)
            rect(d, bx + 1, y + 1, 30, row_h - 2, tone)
            rect(d, bx + 2, y + 1, 28, 2, (58, 62, 88, 180))
            if (row + col_idx) % 3 == 0:
                rect(d, bx + 6, y + 6, 8, 2, (24, 26, 40, 180))
    return img


def make_castle_floor_tile() -> Image.Image:
    w, h = 64, 32
    img = Image.new("RGBA", (w, h), (28, 30, 46, 255))
    d = ImageDraw.Draw(img)
    rect(d, 0, 0, w, 3, (124, 134, 168, 255))
    rect(d, 0, 3, w, 7, (78, 84, 114, 255))
    rect(d, 0, 10, w, 2, (38, 42, 62, 255))
    for sx in (0, 20, 44):
        rect(d, sx, 2, 2, 9, (46, 50, 74, 255))
        rect(d, sx + 2, 3, 14, 2, (108, 116, 150, 255))
    rect(d, 0, 12, w, 20, (24, 26, 40, 255))
    for rx, ry, rw in [(2, 13, 28), (32, 13, 30), (0, 23, 16), (18, 23, 28), (48, 23, 16)]:
        rect(d, rx, ry, rw, 8, (46, 50, 74, 255))
        rect(d, rx + 1, ry + 1, rw - 2, 2, (64, 68, 98, 255))
    return img


def make_castle_ceiling_vault() -> Image.Image:
    w, h = 160, 56
    img = Image.new("RGBA", (w, h), (24, 26, 40, 255))
    d = ImageDraw.Draw(img)
    rect(d, 0, 0, w, 36, (34, 36, 54, 255))
    rect(d, 0, 36, w, 8, (54, 58, 86, 255))
    rect(d, 0, 44, w, 4, (78, 84, 120, 255))
    for cx in range(8, w, 40):
        rect(d, cx, 36, 16, 18, (44, 48, 72, 255))
        rect(d, cx + 2, 50, 12, 6, (68, 74, 106, 255))
        rect(d, cx + 4, 38, 8, 12, (28, 30, 48, 255))
    return img


def make_castle_pillar() -> Image.Image:
    w, h = 44, 160
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone_d = (36, 38, 58, 255)
    stone_m = (56, 60, 88, 255)
    stone_l = (86, 92, 128, 255)
    rect(d, 2, 0, 40, 8, stone_l)
    rect(d, 4, 8, 36, 7, stone_m)
    rect(d, 7, 15, 30, 5, stone_d)
    rect(d, 9, 20, 26, 120, stone_m)
    rect(d, 10, 20, 5, 120, stone_l)
    rect(d, 19, 20, 3, 120, stone_d)
    rect(d, 27, 20, 3, 120, stone_d)
    rect(d, 31, 20, 4, 120, (30, 32, 48, 255))
    rect(d, 6, 140, 32, 6, stone_l)
    rect(d, 3, 146, 38, 14, stone_m)
    rect(d, 3, 157, 38, 3, stone_d)
    return img


def make_castle_archway_bg() -> Image.Image:
    w, h = 192, 180
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    frame_outer = (56, 60, 90, 255)
    frame_hi = (88, 94, 134, 255)
    recess = (12, 13, 24, 245)
    rect(d, 12, 56, 28, h - 56, frame_outer)
    rect(d, 34, 56, 6, h - 56, frame_hi)
    rect(d, w - 40, 56, 28, h - 56, frame_outer)
    rect(d, w - 40, 56, 6, h - 56, frame_hi)
    rect(d, 40, 56, w - 80, h - 56, recess)
    cx = w // 2
    for dy in range(52):
        half_in = max(4, int((dy / 52.0) * 56))
        half_out = half_in + 26
        rect(d, cx - half_out, 6 + dy, half_out * 2, 1, frame_outer)
        rect(d, cx - half_in - 5, 6 + dy, half_in * 2 + 10, 1, frame_hi)
        rect(d, cx - half_in, 6 + dy, half_in * 2, 1, recess)
    rect(d, cx - 2, 74, 4, 80, (24, 26, 42, 180))
    return img


def make_castle_gate_entrance() -> Image.Image:
    w, h = 112, 136
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone = (64, 68, 100, 255)
    stone_hi = (98, 104, 144, 255)
    wood_d = (48, 34, 26, 255)
    wood_m = (68, 48, 36, 255)
    iron = (32, 34, 44, 255)
    iron_stud = (132, 142, 166, 255)
    rect(d, 0, 14, 18, h - 14, stone)
    rect(d, w - 18, 14, 18, h - 14, stone)
    rect(d, 6, 0, w - 12, 24, stone)
    rect(d, 8, 2, w - 16, 4, stone_hi)
    for cx in range(10, w - 20, 24):
        rect(d, cx, 0, 12, 10, stone_hi)
    rect(d, 18, 24, w - 36, h - 24, wood_d)
    for px in range(22, w - 24, 10):
        rect(d, px, 26, 8, h - 28, wood_m)
    rect(d, w // 2 - 1, 24, 2, h - 24, iron)
    for hy in (44, 82, 114):
        rect(d, 18, hy, w - 36, 6, iron)
        for rx in range(24, w - 24, 14):
            rect(d, rx, hy + 2, 2, 2, iron_stud)
    return img


def make_castle_sanctum_door() -> Image.Image:
    w, h = 104, 132
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone = (70, 74, 112, 255)
    stone_hi = (112, 118, 168, 255)
    gold_glow = (255, 224, 124, 255)
    amber_glow = (232, 164, 58, 245)
    rect(d, 2, 20, 18, h - 20, stone)
    rect(d, w - 20, 20, 18, h - 20, stone)
    rect(d, 10, 4, w - 20, 24, stone)
    rect(d, 12, 4, w - 24, 5, stone_hi)
    rect(d, w // 2 - 6, 0, 12, 22, stone_hi)
    rect(d, 20, 28, w - 40, h - 28, amber_glow)
    rect(d, 26, 34, w - 52, h - 34, gold_glow)
    rect(d, 34, 42, w - 68, h - 42, (255, 248, 206, 255))
    rect(d, 18, 28, 7, h - 28, (54, 40, 32, 255))
    rect(d, w - 25, 28, 7, h - 28, (54, 40, 32, 255))
    return img


def make_exit_gate_bars() -> Image.Image:
    """64x104 iron portcullis lock grate overlaid on ExitGate while enemies are alive."""
    w, h = 64, 104
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Dark crimson sealed backing veil
    rect(d, 0, 0, w, h, (24, 12, 22, 175))
    bar = (118, 124, 148, 255)
    bar_d = (54, 58, 76, 255)
    for bx in (8, 22, 38, 52):
        rect(d, bx, 0, 5, h, bar_d)
        rect(d, bx + 1, 0, 2, h, bar)
    for by in (20, 52, 84):
        rect(d, 0, by, w, 5, bar_d)
        rect(d, 0, by + 1, w, 2, bar)
    return img


def make_castle_torch_wall() -> Image.Image:
    w, h = 24, 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, 22, 22], fill=(255, 162, 52, 72))
    rect(d, 10, 19, 4, 21, (54, 58, 72, 255))
    rect(d, 7, 17, 10, 4, (86, 92, 114, 255))
    rect(d, 8, 30, 8, 3, (74, 78, 96, 255))
    rect(d, 8, 9, 8, 8, (242, 108, 34, 255))
    rect(d, 9, 6, 6, 8, (255, 176, 56, 255))
    rect(d, 10, 8, 4, 5, (255, 244, 172, 255))
    return img


def make_castle_banner() -> Image.Image:
    w, h = 28, 76
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rect(d, 2, 2, 24, 4, (132, 120, 92, 255))
    rect(d, 5, 6, 18, 52, (112, 24, 34, 255))
    rect(d, 6, 6, 16, 48, (148, 34, 46, 255))
    rect(d, 7, 8, 14, 44, (98, 22, 32, 255))
    rect(d, 13, 14, 2, 24, (206, 168, 78, 230))
    rect(d, 9, 20, 10, 2, (206, 168, 78, 230))
    rect(d, 5, 58, 7, 12, (112, 24, 34, 255))
    rect(d, 16, 58, 7, 12, (112, 24, 34, 255))
    rect(d, 6, 70, 5, 5, (90, 18, 28, 255))
    rect(d, 17, 70, 5, 5, (90, 18, 28, 255))
    return img


def make_castle_window_slit() -> Image.Image:
    w, h = 44, 88
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    frame = (58, 62, 92, 255)
    glass = (102, 122, 176, 195)
    glow = (164, 186, 236, 220)
    rect(d, 6, 22, 32, 62, frame)
    for dy in range(18):
        hw = max(2, int((dy / 18.0) * 16))
        rect(d, 22 - hw, 4 + dy, hw * 2, 1, frame)
        if dy > 5:
            gi = max(1, hw - 4)
            rect(d, 22 - gi, 4 + dy, gi * 2, 1, glass)
    rect(d, 10, 22, 24, 56, glass)
    rect(d, 12, 24, 20, 50, glow)
    rect(d, 21, 14, 2, 64, frame)
    rect(d, 10, 44, 24, 3, frame)
    return img


def make_castle_spikes_emerged() -> Image.Image:
    w, h = 48, 28
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rect(d, 2, h - 4, w - 4, 4, (14, 14, 22, 255))
    for sx, sh in zip([6, 16, 26, 36], [24, 27, 26, 23]):
        for row in range(sh):
            pw = max(1, int((row / float(sh)) * 8.0))
            lx = sx + 4 - pw // 2
            y = h - 3 - sh + row
            rect(d, lx, y, pw, 1, (146, 156, 184, 255))
            if pw >= 3:
                rect(d, lx, y, max(1, pw // 2), 1, (226, 232, 248, 255))
                rect(d, lx + pw - 1, y, 1, 1, (76, 82, 108, 255))
        rect(d, sx + 3, h - 3 - sh, 2, 4, (228, 72, 88, 255))
    return img


# ==============================================================================
# 4. ARCADE TOUCH BUTTON ICONS (Shadow Blade, Blade Deflection, Jump)
# ==============================================================================
def make_arcade_circle_btn(kind: str, pressed: bool) -> Image.Image:
    size = 80
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = size // 2, size // 2

    if kind == "blade":
        ring = (232, 140, 255, 255) if pressed else (190, 96, 246, 240)
        bg = (52, 20, 74, 232) if pressed else (22, 12, 34, 212)
        blade_col = (244, 232, 255, 255) if pressed else (220, 198, 255, 248)
        hilt_col = (240, 192, 86, 255)
    elif kind == "deflect":
        ring = (140, 236, 255, 255) if pressed else (96, 204, 246, 240)
        bg = (18, 46, 68, 232) if pressed else (12, 22, 36, 212)
        blade_col = (224, 248, 255, 255) if pressed else (184, 232, 255, 248)
        hilt_col = (255, 224, 124, 255)
    else:  # jump gold
        ring = (255, 230, 120, 255) if pressed else (238, 194, 62, 240)
        bg = (54, 42, 14, 232) if pressed else (22, 18, 10, 212)
        blade_col = (255, 244, 178, 255) if pressed else (246, 208, 86, 245)
        hilt_col = blade_col

    d.ellipse([3, 3, size - 4, size - 4], fill=bg, outline=ring, width=3)
    d.ellipse([7, 7, size - 8, size - 8], outline=(ring[0], ring[1], ring[2], 95), width=1)

    if kind == "blade":
        # Diagonal Shadow Blade + crescent swing glow
        for t in range(28):
            bx = cx - 10 + t
            by = cy + 12 - t
            rect(d, bx - 2, by - 2, 5, 4, blade_col)
        # Hilt & guard bottom-left
        rect(d, cx - 17, cy + 5, 11, 4, hilt_col)
        rect(d, cx - 15, cy + 9, 5, 8, hilt_col)
        d.arc([cx - 12, cy - 20, cx + 22, cy + 14], start=-70, end=25, fill=ring, width=3)
    elif kind == "deflect":
        # Angled parry blade catching crisp spark rays (NO shield shape!)
        for t in range(26):
            bx = cx - 12 + t
            by = cy + 11 - t
            rect(d, bx - 1, by - 1, 4, 3, blade_col)
        # Second parried strike bouncing off at top-right glint
        rect(d, cx + 2, cy - 12, 14, 3, hilt_col)
        rect(d, cx + 6, cy - 18, 3, 14, hilt_col)
        rect(d, cx + 1, cy - 15, 10, 8, (255, 250, 210, 220))
        rect(d, cx - 16, cy + 6, 8, 4, hilt_col)
    else:
        d.polygon([(cx, cy - 20), (cx + 16, cy - 2), (cx - 16, cy - 2)], fill=blade_col)
        rect(d, cx - 6, cy - 2, 12, 14, blade_col)
    return img


def main() -> None:
    # Remove obsolete shield visuals
    for old_name in ("col_shadow_shield", "col_btn_shield", "col_btn_shield_pressed"):
        for ext in (".png", ".png.import"):
            p = os.path.join(OUT_DIR, f"{old_name}{ext}")
            if os.path.exists(p):
                os.remove(p)

    # Player (The Shadow)
    save_img("col_shadow_idle", draw_shadow_frame("idle"))
    for i in range(4):
        save_img(f"col_shadow_run_{i + 1}", draw_shadow_frame("run", i))
    save_img("col_shadow_jump", draw_shadow_frame("jump"))
    save_img("col_shadow_double_jump", draw_shadow_frame("double_jump"))
    save_img("col_shadow_fall", draw_shadow_frame("fall"))
    save_img("col_shadow_attack", draw_shadow_frame("attack"))
    save_img("col_shadow_deflect", draw_shadow_frame("deflect"))
    save_img("col_shadow_death", draw_shadow_frame("death"))

    # Stage 1 Basic Blade Enemy
    save_img("col_enemy_blade_idle", draw_blade_enemy_frame("idle"))
    save_img("col_enemy_blade_walk_1", draw_blade_enemy_frame("walk", 0))
    save_img("col_enemy_blade_walk_2", draw_blade_enemy_frame("walk", 1))
    save_img("col_enemy_blade_windup", draw_blade_enemy_frame("windup"))
    save_img("col_enemy_blade_attack", draw_blade_enemy_frame("attack"))
    save_img("col_enemy_blade_hit", draw_blade_enemy_frame("hit"))
    save_img("col_enemy_blade_death", draw_blade_enemy_frame("death"))

    # Approved Medieval Castle Environment + Gate Lock Bars
    save_img("col_castle_sky_bg", make_castle_sky_bg())
    save_img("col_castle_far", make_castle_far())
    save_img("col_castle_mid", make_castle_mid())
    save_img("col_castle_wall_masonry", make_castle_wall_masonry())
    save_img("col_castle_floor_tile", make_castle_floor_tile())
    save_img("col_castle_ceiling_vault", make_castle_ceiling_vault())
    save_img("col_castle_pillar", make_castle_pillar())
    save_img("col_castle_archway_bg", make_castle_archway_bg())
    save_img("col_castle_gate_entrance", make_castle_gate_entrance())
    save_img("col_castle_sanctum_door", make_castle_sanctum_door())
    save_img("col_exit_gate_bars", make_exit_gate_bars())
    save_img("col_castle_torch_wall", make_castle_torch_wall())
    save_img("col_castle_banner", make_castle_banner())
    save_img("col_castle_window_slit", make_castle_window_slit())
    save_img("col_castle_spikes_emerged", make_castle_spikes_emerged())

    # Touch Action Icons
    save_img("col_btn_blade", make_arcade_circle_btn("blade", False))
    save_img("col_btn_blade_pressed", make_arcade_circle_btn("blade", True))
    save_img("col_btn_deflect", make_arcade_circle_btn("deflect", False))
    save_img("col_btn_deflect_pressed", make_arcade_circle_btn("deflect", True))
    save_img("col_btn_jump", make_arcade_circle_btn("jump", False))
    save_img("col_btn_jump_pressed", make_arcade_circle_btn("jump", True))
    print(f"Generated Stage 1 Blade & Enemy sprites in: {OUT_DIR}")


if __name__ == "__main__":
    main()
