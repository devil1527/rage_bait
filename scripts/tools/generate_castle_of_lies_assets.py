#!/usr/bin/env python3
"""
Procedural pixel-art & UI medallion generator for Castle of Lies (World 1: Castle of Shadows, Stage 1).
2D side-scrolling arcade scale matching Retro Rage Arcade:
- Small Devil Warrior playable character (two horns, long animated tail, glowing eyes,
  dark-fantasy shadow aura, carrying Shadow Blade, 2-phase melee sword attack, hit, death)
- Stage 1 basic sword-wielding Blade Enemy (idle, walk, windup, attack, hit stagger, death)
- Medieval castle environment (approved Stone Gatehouse, arches, masonry, floor, spikes, gate bars)
- Crisp 128x128 dark-fantasy metallic touch icons: Sword Attack & Jump (NO shield/deflect).
"""

import math
import os
import sys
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


def _draw_tail(d: ImageDraw.ImageDraw, pts: list[tuple[float, float]], col_dark, col_mid, col_tip) -> None:
    """Draw a tapered articulated devil tail ending in a sharp barbed spade tip."""
    for i in range(len(pts) - 1):
        p0 = pts[i]
        p1 = pts[i + 1]
        steps = 8
        for s in range(steps + 1):
            t = s / float(steps)
            px = int(round(p0[0] + (p1[0] - p0[0]) * t))
            py = int(round(p0[1] + (p1[1] - p0[1]) * t))
            thick = 3 if i < len(pts) - 2 else 2
            rect(d, px - thick // 2, py - thick // 2, thick, thick, col_dark)
            rect(d, px, py, max(1, thick - 1), max(1, thick - 1), col_mid)

    # Barbed devil spade tip pointing along last segment
    tx, ty = pts[-1]
    px, py = pts[-2]
    dx = tx - px
    dy = ty - py
    length = max(1e-4, math.hypot(dx, dy))
    ux, uy = dx / length, dy / length
    nx, ny = -uy, ux
    tip_pt = (tx + ux * 4.2, ty + uy * 4.2)
    left_wing = (tx - ux * 1.5 + nx * 3.0, ty - uy * 1.5 + ny * 3.0)
    right_wing = (tx - ux * 1.5 - nx * 3.0, ty - uy * 1.5 - ny * 3.0)
    d.polygon([tip_pt, left_wing, (tx - ux * 0.4, ty - uy * 0.4), right_wing], fill=col_tip)


# ==============================================================================
# 1. SMALL DEVIL WARRIOR — Playable Character (Horns, Animated Tail, Shadow Blade)
# ==============================================================================
def draw_devil_frame(pose: str = "idle", run_phase: int = 0) -> Image.Image:
    """
    44px tall dark-fantasy Small Devil Warrior (two horns, long animated tail,
    glowing eyes, shadow embers, carrying & swinging Shadow Blade).
    Normal poses: 44x44 (cx=22); Sword attack poses: 64x44 (cx=22, +20px front reach so slash never clips).
    """
    w = 64 if pose in ("attack_1", "attack_2") else 44
    h = 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Dark-fantasy palette
    aura_violet = (124, 46, 178, 190)
    aura_crimson = (188, 38, 62, 185)
    cloak_dark = (14, 12, 24, 255)
    cloak_mid = (36, 22, 48, 255)
    skin_dark = (44, 12, 20, 255)
    skin_mid = (88, 22, 34, 255)
    skin_hi = (128, 38, 48, 255)
    armor_dark = (32, 32, 46, 255)
    armor_steel = (84, 88, 114, 255)
    armor_hi = (140, 148, 180, 255)
    horn_base = (34, 18, 24, 255)
    horn_mid = (126, 46, 48, 255)
    horn_tip = (224, 198, 172, 255)
    eye_glow = (255, 220, 88, 255)
    eye_rim = (255, 64, 52, 255)
    tail_dark = (52, 12, 22, 255)
    tail_mid = (148, 32, 50, 255)
    tail_tip = (228, 56, 78, 255)
    guard_gold = (198, 158, 74, 255)
    blade_steel = (202, 212, 236, 255)
    blade_edge = (244, 248, 255, 255)
    blade_shadow = (146, 88, 234, 255)

    cx = 22
    bob = 0
    if pose == "run":
        bob = -1 if run_phase in (0, 2) else 1
    elif pose in ("jump", "double_jump"):
        bob = -2
    elif pose == "fall":
        bob = 1
    elif pose == "attack_2":
        cx += 2
    elif pose == "hit":
        cx -= 3
        bob = 1

    # Double-jump supernatural crimson-violet burst ring under feet
    if pose == "double_jump":
        for ang in range(0, 360, 20):
            rad = math.radians(ang)
            rx = int(round(cx + math.cos(rad) * 15.0))
            ry = int(round(36 + math.sin(rad) * 5.0))
            rect(d, rx - 1, ry - 1, 3, 2, (220, 68, 94, 215))
            rect(d, rx, ry - 1, 2, 1, (255, 210, 128, 225))
        rect(d, cx - 14, 34, 28, 2, aura_violet)

    # Death pose: fallen small devil figure on dark stone, fading shadow embers & shattered sword
    if pose == "death":
        rect(d, 6, 33, 30, 8, cloak_dark)
        rect(d, 8, 31, 20, 6, skin_dark)
        rect(d, 10, 30, 10, 5, armor_dark)
        rect(d, 26, 31, 7, 6, skin_mid)
        rect(d, 29, 27, 2, 4, horn_mid)
        rect(d, 31, 25, 2, 3, horn_tip)
        _draw_tail(d, [(10, 36), (6, 38), (3, 35)], tail_dark, skin_dark, tail_mid)
        rect(d, 14, 39, 14, 2, blade_steel)
        rect(d, 12, 38, 2, 4, guard_gold)
        rect(d, 12, 26, 2, 2, aura_crimson)
        rect(d, 20, 23, 2, 3, aura_violet)
        rect(d, 28, 27, 2, 2, aura_crimson)
        return img

    # Long animated devil tail (moves naturally across every state)
    if pose == "idle":
        tail_pts = [(cx - 3, 28 + bob), (cx - 10, 31 + bob), (cx - 16, 27 + bob), (cx - 18, 20 + bob)]
    elif pose == "run":
        phase_tails = [
            [(cx - 4, 28 + bob), (cx - 11, 32 + bob), (cx - 17, 30 + bob), (cx - 20, 25 + bob)],
            [(cx - 4, 28 + bob), (cx - 11, 29 + bob), (cx - 17, 26 + bob), (cx - 20, 21 + bob)],
            [(cx - 4, 28 + bob), (cx - 10, 26 + bob), (cx - 16, 22 + bob), (cx - 19, 17 + bob)],
            [(cx - 4, 28 + bob), (cx - 11, 29 + bob), (cx - 17, 28 + bob), (cx - 20, 23 + bob)],
        ]
        tail_pts = phase_tails[run_phase % 4]
    elif pose == "jump":
        tail_pts = [(cx - 3, 29 + bob), (cx - 9, 34 + bob), (cx - 14, 38 + bob), (cx - 18, 35 + bob)]
    elif pose == "double_jump":
        tail_pts = [(cx - 3, 28 + bob), (cx - 11, 31 + bob), (cx - 17, 36 + bob), (cx - 20, 30 + bob)]
    elif pose == "fall":
        tail_pts = [(cx - 3, 27 + bob), (cx - 9, 20 + bob), (cx - 14, 13 + bob), (cx - 17, 8 + bob)]
    elif pose == "attack_1":
        tail_pts = [(cx - 4, 28 + bob), (cx - 11, 31 + bob), (cx - 17, 24 + bob), (cx - 19, 16 + bob)]
    elif pose == "attack_2":
        tail_pts = [(cx - 5, 28 + bob), (cx - 13, 24 + bob), (cx - 19, 18 + bob), (cx - 21, 12 + bob)]
    else:  # hit
        tail_pts = [(cx - 3, 29 + bob), (cx - 9, 35 + bob), (cx - 14, 39 + bob), (cx - 16, 41 + bob)]
    _draw_tail(d, tail_pts, tail_dark, tail_mid, tail_tip)

    # Dark-fantasy shadow cloak & drifting shadow embers
    trail = -4 if pose in ("run", "attack_2") else (-2 if pose in ("jump", "double_jump", "fall") else 0)
    rect(d, cx - 10 + trail, 17 + bob, 11, 16, cloak_dark)
    rect(d, cx - 11 + trail, 22 + bob, 7, 11, cloak_mid)
    rect(d, cx - 12 + trail, 31 + bob, 3, 3, aura_crimson)
    rect(d, cx - 9 + trail, 33 + bob, 3, 2, aura_violet)
    rect(d, cx - 13 + trail, 25 + bob, 2, 2, aura_violet)
    if pose in ("run", "attack_2"):
        rect(d, cx - 16 + trail, 27 + bob, 3, 2, aura_violet)

    # Dark armored legs & clawed sabatons
    if pose == "run":
        offsets = [(-4, 4), (-1, 1), (4, -4), (1, -1)]
        lx, rx = offsets[run_phase % 4]
        rect(d, cx - 5 + lx, 31 + bob, 4, 8, armor_dark)
        rect(d, cx - 5 + lx, 38 + bob, 6, 4, skin_dark)
        rect(d, cx - 1 + lx, 39 + bob, 3, 3, armor_steel)
        rect(d, cx + 1 + rx, 31 + bob, 4, 8, armor_dark)
        rect(d, cx + 1 + rx, 38 + bob, 6, 4, skin_dark)
        rect(d, cx + 5 + rx, 39 + bob, 3, 3, armor_steel)
    elif pose in ("jump", "double_jump"):
        rect(d, cx - 6, 29 + bob, 4, 7, armor_dark)
        rect(d, cx - 7, 35 + bob, 6, 4, skin_dark)
        rect(d, cx + 2, 27 + bob, 4, 7, armor_dark)
        rect(d, cx + 3, 33 + bob, 6, 4, skin_dark)
    elif pose == "attack_2":
        rect(d, cx - 8, 31 + bob, 4, 8, armor_dark)
        rect(d, cx - 9, 38 + bob, 6, 4, skin_dark)
        rect(d, cx + 3, 30 + bob, 5, 9, armor_dark)
        rect(d, cx + 4, 38 + bob, 6, 4, skin_dark)
        rect(d, cx + 8, 39 + bob, 3, 3, armor_steel)
    else:
        rect(d, cx - 5, 31 + bob, 4, 8, armor_dark)
        rect(d, cx - 6, 38 + bob, 6, 4, skin_dark)
        rect(d, cx + 1, 31 + bob, 4, 8, armor_dark)
        rect(d, cx + 1, 38 + bob, 6, 4, skin_dark)
        rect(d, cx + 5, 39 + bob, 2, 3, armor_steel)

    # Dark iron cuirass, crimson waist sash & jagged shoulder pauldrons
    rect(d, cx - 6, 17 + bob, 12, 15, armor_dark)
    rect(d, cx - 5, 18 + bob, 10, 10, skin_dark)
    rect(d, cx - 4, 19 + bob, 8, 7, armor_steel)
    rect(d, cx - 2, 20 + bob, 4, 4, armor_hi)
    rect(d, cx - 6, 28 + bob, 12, 3, skin_mid)
    rect(d, cx - 2, 28 + bob, 4, 3, guard_gold)

    # Jagged dark shadow-forged pauldrons
    rect(d, cx - 9, 16 + bob, 6, 5, armor_steel)
    rect(d, cx - 10, 15 + bob, 3, 3, armor_hi)
    rect(d, cx + 3, 16 + bob, 6, 5, armor_steel)
    rect(d, cx + 7, 15 + bob, 3, 3, armor_hi)

    # Angular Devil Head, Pointed Ears & TWO Curved Horns
    rect(d, cx - 5, 7 + bob, 10, 10, skin_dark)
    rect(d, cx - 4, 8 + bob, 9, 8, skin_mid)
    rect(d, cx - 1, 9 + bob, 6, 6, skin_hi)
    # Shadowed jagged brow helmet crest
    rect(d, cx - 5, 7 + bob, 11, 3, armor_dark)
    rect(d, cx - 7, 9 + bob, 3, 2, skin_mid)
    rect(d, cx - 8, 8 + bob, 2, 2, skin_hi)
    # Two unmistakable swept curved devil horns (tapered, razor-dark silhouette)
    # Back horn curving backward-up
    rect(d, cx - 5, 5 + bob, 2, 3, horn_base)
    rect(d, cx - 6, 3 + bob, 2, 3, horn_mid)
    rect(d, cx - 8, 1 + bob, 2, 2, horn_tip)
    # Front horn curving sharply forward-up
    rect(d, cx + 1, 5 + bob, 2, 3, horn_base)
    rect(d, cx + 3, 3 + bob, 2, 3, horn_mid)
    rect(d, cx + 5, 0 + bob, 2, 3, horn_tip)

    # Fierce slanted glowing eyes inside deep shadow socket (1px tall menacing slits)
    rect(d, cx - 1, 10 + bob, 6, 3, (16, 4, 8, 255))
    rect(d, cx + 0, 10 + bob, 2, 1, eye_rim)
    rect(d, cx + 1, 11 + bob, 2, 1, eye_glow)
    rect(d, cx + 4, 10 + bob, 1, 1, eye_rim)
    rect(d, cx + 4, 11 + bob, 2, 1, eye_glow)
    # Grim fanged jaw glint
    rect(d, cx + 1, 15 + bob, 4, 1, (30, 8, 14, 255))
    rect(d, cx + 4, 14 + bob, 1, 1, horn_tip)

    # Crisp slash sparks on hit (no solid box!)
    if pose == "hit":
        d.line([(cx - 7, 13 + bob), (cx + 7, 27 + bob)], fill=(255, 86, 86, 245), width=2)
        d.line([(cx + 7, 14 + bob), (cx - 6, 26 + bob)], fill=(255, 224, 180, 245), width=1)
        rect(d, cx + 6, 10 + bob, 3, 2, (255, 232, 196, 255))

    # Shadow Blade & 2-Phase Sword Attack Arc
    if pose == "attack_1":
        rect(d, cx + 3, 14 + bob, 6, 4, armor_steel)
        rect(d, cx + 1, 10 + bob, 3, 6, guard_gold)
        for s in range(15):
            rect(d, cx - 1 - s // 2, 9 + bob - min(s, 8), 4, 2, blade_shadow)
            rect(d, cx - s // 2, 9 + bob - min(s, 8), 2, 2, blade_edge)
        d.arc([cx - 8, 1, cx + 22, 24], start=-115, end=-20, fill=(214, 130, 255, 195), width=2)
    elif pose == "attack_2":
        rect(d, cx + 6, 19 + bob, 8, 4, skin_mid)
        rect(d, cx + 7, 19 + bob, 6, 4, armor_steel)
        rect(d, cx + 13, 16 + bob, 3, 10, guard_gold)
        # Broad forged Shadow Blade extending forward (fits inside w=64 cleanly!)
        rect(d, cx + 16, 18 + bob, 18, 5, blade_shadow)
        rect(d, cx + 16, 19 + bob, 19, 3, blade_steel)
        rect(d, cx + 16, 19 + bob, 20, 1, blade_edge)
        rect(d, cx + 34, 20 + bob, 3, 2, blade_edge)
        # Unclipped wide sweeping crimson-violet crescent slash arc
        d.arc([cx + 4, 4, cx + 38, 38], start=-72, end=64, fill=(198, 72, 136, 225), width=4)
        d.arc([cx + 8, 6, cx + 37, 36], start=-58, end=56, fill=(236, 212, 255, 255), width=2)
    else:
        arm_x = cx + 4 if pose != "run" else cx + (3 if run_phase % 2 == 0 else 1)
        rect(d, arm_x, 21 + bob, 5, 5, skin_mid)
        rect(d, arm_x, 21 + bob, 4, 4, armor_steel)
        rect(d, arm_x + 3, 22 + bob, 3, 6, guard_gold)
        for s in range(12):
            bx = arm_x + 5 + s
            by = 23 + bob + (s // 4)
            rect(d, bx, by, 2, 3, blade_shadow)
            rect(d, bx, by, 2, 1, blade_edge)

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
# 2B. STAGE 2 NEW ENEMY — Shadow Assassin (Agile Agile Hooded Dual-Dagger Stalker)
# ==============================================================================
def draw_shadow_assassin_frame(pose: str = "idle", walk_phase: int = 0) -> Image.Image:
    """
    Dark-fantasy hooded Shadow Assassin with violet-trimmed obsidian cloak, shadowed cowl,
    glowing magenta-violet slit eyes, and twin curved dark-steel assassin blades.
    Poses: idle, walk_1, walk_2, dash_prep, dash, windup, attack, hit, death.
    Standard: 46x44 (cx=23); Dash: 64x44 (cx=32 centered so trails never clip); Lunge/Attack: 56-60x44.
    """
    w = 64 if pose == "dash" else (60 if pose == "attack" else (56 if pose == "windup" else 46))
    h = 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    hood_dark = (18, 16, 30, 255)
    hood_mid = (36, 32, 62, 255)
    hood_hi = (66, 62, 108, 255)
    scarf_dark = (94, 22, 58, 255)
    scarf_hi = (164, 48, 104, 255)
    leather_dark = (28, 26, 40, 255)
    leather_mid = (52, 48, 76, 255)
    boots_col = (18, 16, 24, 255)
    eye_glow = (224, 102, 255, 255)
    eye_hot = (255, 210, 255, 255)
    blade_dark = (104, 114, 148, 255)
    blade_hi = (224, 228, 255, 255)
    shadow_wisp = (144, 64, 228, 185)

    cx = 32 if pose == "dash" else 23
    bob = -1 if (pose == "walk" and walk_phase == 0) else 0
    crouch = 4 if pose == "dash_prep" else 0
    lean = 2 if pose == "attack" else (-2 if pose == "hit" else 0)
    cx += lean

    if pose == "death":
        rect(d, 5, 33, 30, 7, hood_dark)
        rect(d, 7, 31, 20, 6, hood_mid)
        rect(d, 10, 32, 10, 3, scarf_dark)
        rect(d, 25, 30, 9, 7, hood_dark)
        rect(d, 28, 31, 5, 4, hood_hi)
        # Dropped curved shadow daggers
        rect(d, 13, 39, 11, 2, blade_hi)
        rect(d, 27, 38, 9, 2, blade_dark)
        # Dissipating violet shadow wisps
        rect(d, 10, 26, 3, 2, shadow_wisp)
        rect(d, 20, 24, 2, 3, shadow_wisp)
        rect(d, 30, 27, 2, 2, shadow_wisp)
        return img

    # Trailing shadow cloak & motion wisps
    trail = -6 if pose == "dash" else (-4 if pose in ("walk", "attack") else -2)
    rect(d, cx - 12 + trail, 17 + bob + crouch, 12, 16 - crouch // 2, hood_dark)
    rect(d, cx - 13 + trail, 21 + bob + crouch, 8, 12 - crouch // 2, hood_mid)
    rect(d, cx - 14 + trail, 29 + bob, 4, 3, shadow_wisp)
    if pose == "dash":
        # Sleek speed afterimage streaks behind dashing assassin
        for sy, sw in [(14, 14), (20, 18), (27, 15), (34, 12)]:
            rect(d, cx - 10 - sw, sy, sw, 2, (150, 76, 236, 175))
            rect(d, cx - 8 - sw // 2, sy, sw // 2, 1, (226, 184, 255, 220))
    elif pose == "dash_prep":
        rect(d, cx - 14, 35, 26, 3, shadow_wisp)
        rect(d, cx - 12, 20 + crouch, 3, 3, (196, 102, 255, 235))

    # Lean legs & stealth boots
    if pose == "walk":
        lo, ro = (-4, 4) if walk_phase == 0 else (4, -4)
        rect(d, cx - 5 + lo, 31 + bob, 3, 9, leather_dark)
        rect(d, cx - 6 + lo, 38 + bob, 5, 4, boots_col)
        rect(d, cx + 1 + ro, 31 + bob, 3, 9, leather_dark)
        rect(d, cx + 1 + ro, 38 + bob, 5, 4, boots_col)
    elif pose == "dash_prep":
        rect(d, cx - 7, 33, 4, 7, leather_dark)
        rect(d, cx - 8, 38, 6, 4, boots_col)
        rect(d, cx + 2, 32, 4, 7, leather_dark)
        rect(d, cx + 3, 38, 6, 4, boots_col)
    elif pose in ("dash", "attack"):
        rect(d, cx - 8, 31, 4, 8, leather_dark)
        rect(d, cx - 9, 38, 6, 4, boots_col)
        rect(d, cx + 3, 30, 5, 9, leather_dark)
        rect(d, cx + 4, 38, 6, 4, boots_col)
    else:
        rect(d, cx - 5, 31 + bob, 4, 9, leather_dark)
        rect(d, cx - 6, 38 + bob, 5, 4, boots_col)
        rect(d, cx + 1, 31 + bob, 4, 9, leather_dark)
        rect(d, cx + 1, 38 + bob, 5, 4, boots_col)

    # Agile brigandine tunic & crimson-violet assassin scarf
    rect(d, cx - 6, 17 + bob + crouch, 12, 15 - crouch // 2, leather_dark)
    rect(d, cx - 5, 18 + bob + crouch, 10, 12 - crouch // 2, leather_mid)
    rect(d, cx - 6, 16 + bob + crouch, 12, 4, scarf_dark)
    rect(d, cx - 5, 16 + bob + crouch, 10, 2, scarf_hi)
    rect(d, cx - 9, 17 + bob + crouch, 4, 4, hood_hi)
    rect(d, cx + 4, 17 + bob + crouch, 5, 4, hood_hi)

    # Pointed Shadow Hood, Masked Lower Face & Sharp Glowing Assassin Eyes
    rect(d, cx - 6, 6 + bob + crouch, 12, 11, hood_dark)
    rect(d, cx - 8, 8 + bob + crouch, 4, 6, hood_mid)
    rect(d, cx - 5, 4 + bob + crouch, 9, 4, hood_mid)
    rect(d, cx - 3, 5 + bob + crouch, 6, 2, hood_hi)
    # Dark shadowed mask interior
    rect(d, cx - 1, 9 + bob + crouch, 6, 7, (10, 8, 16, 255))
    rect(d, cx - 1, 13 + bob + crouch, 6, 3, scarf_dark)
    rect(d, cx + 1, 10 + bob + crouch, 2, 2, eye_glow)
    rect(d, cx + 4, 10 + bob + crouch, 2, 2, eye_hot)

    if pose == "hit":
        d.line([(cx - 6, 12), (cx + 7, 26)], fill=(255, 110, 128, 255), width=2)
        d.line([(cx + 7, 13), (cx - 5, 25)], fill=(255, 232, 210, 255), width=1)

    # Twin Curved Assassin Blades
    if pose == "windup":
        # Both curved daggers raised crossed back high behind shoulder — sharp unmistakable warning
        rect(d, cx - 2, 12 + bob, 6, 4, leather_mid)
        for s in range(13):
            rect(d, cx - 4 - s // 2, 11 + bob - min(s, 8), 3, 2, blade_dark)
            rect(d, cx - 3 - s // 2, 11 + bob - min(s, 8), 1, 2, blade_hi)
        rect(d, cx + 5, 10 + bob, 2, 4, (255, 86, 132, 255))
        d.arc([cx - 12, 1, cx + 14, 22], start=-130, end=-20, fill=(238, 92, 158, 225), width=2)
    elif pose == "attack":
        # Explosive twin-blade cross slash reaching ahead
        rect(d, cx + 6, 19, 7, 4, leather_mid)
        rect(d, cx + 13, 18, 18, 3, blade_dark)
        rect(d, cx + 14, 18, 18, 1, blade_hi)
        rect(d, cx + 11, 23, 16, 3, blade_dark)
        rect(d, cx + 12, 23, 16, 1, blade_hi)
        d.arc([cx + 7, 6, cx + 35, 36], start=-68, end=66, fill=(214, 72, 255, 225), width=3)
        d.arc([cx + 11, 9, cx + 34, 33], start=-52, end=52, fill=(255, 224, 255, 245), width=2)
    elif pose == "dash":
        # Blades swept sleekly low back during high-speed shadow step
        for s in range(12):
            rect(d, cx - 8 - s // 2, 24 + s // 3, 3, 2, blade_dark)
            rect(d, cx - 7 - s // 2, 24 + s // 3, 1, 1, blade_hi)
        for s in range(10):
            rect(d, cx + 5 + s // 2, 23 + s // 3, 3, 2, blade_dark)
            rect(d, cx + 6 + s // 2, 23 + s // 3, 1, 1, blade_hi)
    else:
        # Ready twin daggers (forward + off-hand back)
        rect(d, cx + 4, 21 + bob + crouch, 4, 5, leather_mid)
        for s in range(10):
            rect(d, cx + 7 + s // 2, 22 + bob + crouch - s // 2, 2, 2, blade_dark)
            rect(d, cx + 8 + s // 2, 22 + bob + crouch - s // 2, 1, 1, blade_hi)
        for s in range(9):
            rect(d, cx - 8 - s // 2, 25 + bob + crouch + s // 3, 2, 2, blade_dark)

    return img


def draw_gargoyle_hunter_frame(pose: str, frame: int = 0) -> Image.Image:
    """Grounded perched/prowling + winged airborne Castle Gargoyle Hunter sprites.
    All frames use symmetric center alignment (cx = w // 2) so wing flips remain centered."""
    wide_wing = pose in ("takeoff", "fly", "dive_prep", "dive_attack")
    w = 64 if wide_wing else 52
    h = 48 if wide_wing else 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = w // 2

    stone_dark = (34, 38, 52, 255)
    stone_mid = (64, 70, 92, 255)
    stone_hi = (108, 118, 146, 255)
    wing_dark = (42, 22, 48, 255)
    wing_mem = (78, 34, 88, 255)
    wing_edge = (132, 68, 146, 255)
    horn_col = (146, 152, 178, 255)
    eye_col = (255, 108, 48, 255) if pose not in ("dive_prep", "dive_attack") else (255, 218, 86, 255)
    claw_col = (212, 220, 240, 255)

    if pose == "death":
        rect(d, cx - 15, 30, 30, 11, stone_dark)
        rect(d, cx - 12, 32, 24, 7, stone_mid)
        rect(d, cx - 16, 27, 10, 6, wing_dark)
        rect(d, cx + 6, 26, 9, 6, wing_mem)
        rect(d, cx - 5, 28, 7, 3, stone_hi)
        rect(d, cx + 4, 34, 5, 2, claw_col)
        rect(d, cx - 10, 36, 4, 2, horn_col)
        return img

    bob = -1 if (pose == "walk" and frame == 1) else 0
    crouch = 3 if pose == "takeoff" else (-2 if pose == "fly" else 0)
    tilt = 3 if pose == "dive_attack" else 0

    # Folded vs spread webbed castle-gargoyle wings
    if wide_wing:
        wing_y = 7 if pose in ("takeoff", "dive_prep") else 11
        # Left & right wide bat-wings behind stone torso
        d.polygon([(cx - 4, 20 + crouch), (cx - 28, wing_y), (cx - 30, wing_y + 12), (cx - 19, wing_y + 18), (cx - 11, wing_y + 14), (cx - 4, 26 + crouch)], fill=wing_mem, outline=wing_dark)
        d.polygon([(cx + 4, 20 + crouch), (cx + 28, wing_y), (cx + 30, wing_y + 12), (cx + 19, wing_y + 18), (cx + 11, wing_y + 14), (cx + 4, 26 + crouch)], fill=wing_mem, outline=wing_dark)
        d.line([(cx - 4, 20 + crouch), (cx - 28, wing_y), (cx - 30, wing_y + 12)], fill=wing_edge, width=2)
        d.line([(cx + 4, 20 + crouch), (cx + 28, wing_y), (cx + 30, wing_y + 12)], fill=wing_edge, width=2)
        # Wingtop spikes
        rect(d, cx - 29, wing_y - 2, 3, 3, horn_col)
        rect(d, cx + 26, wing_y - 2, 3, 3, horn_col)
    else:
        # Tightly folded angular wings on ground patrol / idle
        d.polygon([(cx - 4, 16 + bob), (cx - 16, 8 + bob), (cx - 19, 25 + bob), (cx - 7, 29 + bob)], fill=wing_dark)
        d.polygon([(cx - 5, 17 + bob), (cx - 15, 11 + bob), (cx - 17, 23 + bob)], fill=wing_mem)
        rect(d, cx - 17, 7 + bob, 3, 3, stone_hi)

    # Clawed gargoyle hind legs & talons
    if wide_wing:
        # Talons tucked or flared downward for swoop strike
        lo_y = 32 if pose != "dive_attack" else 34
        rect(d, cx - 7, 29, 4, 6, stone_dark)
        rect(d, cx + 3, 29, 4, 6, stone_dark)
        rect(d, cx - 9, lo_y, 6, 3, stone_mid)
        rect(d, cx + 3, lo_y, 6, 3, stone_mid)
        rect(d, cx - 9, lo_y + 3, 2, 3, claw_col)
        rect(d, cx - 5, lo_y + 3, 2, 3, claw_col)
        rect(d, cx + 4, lo_y + 3, 2, 3, claw_col)
        rect(d, cx + 8, lo_y + 3, 2, 3, claw_col)
    else:
        step = 3 if (pose == "walk" and frame == 0) else (-3 if pose == "walk" else 0)
        rect(d, cx - 6 + step, 30 + bob, 4, 9, stone_dark)
        rect(d, cx - 7 + step, 38 + bob, 6, 3, stone_mid)
        rect(d, cx + 2 - step, 30 + bob, 4, 9, stone_dark)
        rect(d, cx + 2 - step, 38 + bob, 6, 3, stone_mid)
        rect(d, cx - 1 + step, 39 + bob, 2, 2, claw_col)
        rect(d, cx + 7 - step, 39 + bob, 2, 2, claw_col)

    # Muscular hunched granite torso & chest plates
    rect(d, cx - 7 + tilt, 17 + bob + crouch, 14, 14, stone_dark)
    rect(d, cx - 5 + tilt, 18 + bob + crouch, 10, 11, stone_mid)
    rect(d, cx - 4 + tilt, 19 + bob + crouch, 8, 3, stone_hi)

    # Horned Beast Head, Snout & Glowing Amber-Crimson Eyes
    rect(d, cx - 5 + tilt, 8 + bob + crouch, 11, 10, stone_dark)
    rect(d, cx - 3 + tilt, 9 + bob + crouch, 9, 8, stone_mid)
    # Forward projecting snout/jaw
    rect(d, cx + 4 + tilt, 12 + bob + crouch, 5, 5, stone_mid)
    rect(d, cx + 5 + tilt, 15 + bob + crouch, 2, 2, claw_col)  # fang
    # Curved gargoyle horns sweeping back & up
    rect(d, cx - 5 + tilt, 4 + bob + crouch, 3, 5, horn_col)
    rect(d, cx - 8 + tilt, 3 + bob + crouch, 4, 3, stone_hi)
    rect(d, cx + 1 + tilt, 4 + bob + crouch, 3, 5, horn_col)
    rect(d, cx + 3 + tilt, 2 + bob + crouch, 3, 3, horn_col)
    # Fierce glowing eyes
    rect(d, cx + 1 + tilt, 11 + bob + crouch, 2, 2, eye_col)
    rect(d, cx + 4 + tilt, 11 + bob + crouch, 2, 2, (255, 224, 140, 255))

    # Forward Clawed Forearms
    if pose == "dive_prep":
        # Glowing red-gold attack telegraph arc & cocked claws
        rect(d, cx + 5, 22, 7, 4, stone_hi)
        rect(d, cx + 10, 23, 4, 3, claw_col)
        d.arc([cx - 10, 18, cx + 22, 42], start=-25, end=140, fill=(255, 92, 68, 225), width=2)
    elif pose == "dive_attack":
        # Forward talon slash + fierce crimson dive streak
        rect(d, cx + 6 + tilt, 22, 8, 4, stone_hi)
        rect(d, cx + 13 + tilt, 21, 5, 2, claw_col)
        rect(d, cx + 12 + tilt, 25, 5, 2, claw_col)
        d.line([(cx - 18, 12), (cx - 4, 18)], fill=(255, 94, 72, 200), width=2)
        d.line([(cx - 22, 20), (cx - 6, 26)], fill=(255, 198, 96, 220), width=2)
        d.arc([cx + 4, 16, cx + 27, 40], start=-50, end=75, fill=(255, 98, 62, 240), width=3)
    elif pose == "windup":
        # Grounded stone-armor windup: folded wings, clawed arm raised back with amber glint
        rect(d, cx - 2, 16 + bob, 6, 4, stone_mid)
        rect(d, cx - 7, 13 + bob, 6, 4, stone_hi)
        rect(d, cx - 9, 12 + bob, 4, 3, claw_col)
        d.arc([cx - 12, 8, cx + 8, 28], start=-160, end=-20, fill=(255, 168, 72, 225), width=2)
    elif pose == "attack":
        # Grounded twin-claw swipe forward
        rect(d, cx + 6, 20, 9, 4, stone_hi)
        rect(d, cx + 14, 18, 6, 2, claw_col)
        rect(d, cx + 13, 23, 6, 2, claw_col)
        d.arc([cx + 4, 11, cx + 25, 34], start=-65, end=65, fill=(255, 122, 68, 235), width=3)
    elif pose == "hit":
        d.line([(cx - 7, 10), (cx + 8, 28)], fill=(255, 110, 128, 255), width=2)
        d.line([(cx + 8, 11), (cx - 6, 26)], fill=(255, 232, 210, 255), width=1)
    else:
        rect(d, cx + 4, 21 + bob + crouch, 6, 4, stone_mid)
        rect(d, cx + 9, 22 + bob + crouch, 3, 3, claw_col)

    return img


def make_castle_spire_bell() -> Image.Image:
    """56x88 weathered bronze war-bell inside a dark stone spire frame for Stage 3 battlements."""
    w, h = 56, 88
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone_d = (36, 38, 52, 255)
    stone_m = (58, 62, 82, 255)
    bronze_d = (78, 54, 34, 255)
    bronze_m = (132, 94, 52, 255)
    bronze_hi = (196, 152, 88, 255)
    # Side masonry piers & top arch cap
    rect(d, 4, 14, 8, 72, stone_d)
    rect(d, 44, 14, 8, 72, stone_d)
    rect(d, 2, 4, 52, 12, stone_m)
    rect(d, 6, 6, 44, 6, stone_d)
    # Timber yoke + hanging bronze bell
    rect(d, 14, 16, 28, 5, (74, 46, 28, 255))
    rect(d, 25, 21, 6, 6, bronze_d)
    d.polygon([(21, 26), (35, 26), (40, 56), (16, 56)], fill=bronze_m, outline=bronze_d)
    rect(d, 22, 29, 3, 24, bronze_hi)
    rect(d, 14, 55, 28, 5, bronze_d)
    rect(d, 26, 59, 4, 5, (212, 186, 120, 255))
    return img


def make_castle_battlement_crenel() -> Image.Image:
    """64x28 crenellated castle battlement merlons for Stage 3 rooftop wall walks."""
    w, h = 64, 28
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone_d = (38, 40, 56, 255)
    stone_m = (64, 68, 92, 255)
    stone_hi = (104, 112, 142, 255)
    rect(d, 0, 18, 64, 10, stone_d)
    rect(d, 0, 18, 64, 3, stone_m)
    for mx in (2, 34):
        rect(d, mx, 4, 26, 16, stone_d)
        rect(d, mx + 2, 6, 22, 12, stone_m)
        rect(d, mx + 2, 5, 22, 3, stone_hi)
    return img


def make_castle_brazier() -> Image.Image:
    """32x52 wrought-iron dungeon floor brazier with glowing mystic violet-amber coals."""
    w, h = 32, 52
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, 30, 26], fill=(214, 98, 255, 48))
    d.ellipse([6, 4, 26, 22], fill=(255, 162, 68, 78))
    iron_d = (34, 36, 48, 255)
    iron_hi = (88, 92, 118, 255)
    # Stand legs & pedestal base
    rect(d, 7, 46, 18, 4, iron_d)
    rect(d, 9, 44, 14, 3, iron_hi)
    rect(d, 14, 28, 4, 17, iron_d)
    rect(d, 15, 28, 2, 17, iron_hi)
    # Iron bowl
    rect(d, 5, 20, 22, 8, iron_d)
    rect(d, 6, 19, 20, 3, iron_hi)
    rect(d, 8, 28, 16, 4, iron_d)
    # Flame core
    rect(d, 8, 11, 16, 8, (186, 56, 224, 240))
    rect(d, 10, 8, 12, 10, (255, 134, 72, 250))
    rect(d, 12, 10, 8, 7, (255, 232, 164, 255))
    return img


def make_castle_obsidian_banner() -> Image.Image:
    """28x76 deep midnight-violet royal castle crest banner for Stage 2's inner vault."""
    w, h = 28, 76
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rect(d, 2, 2, 24, 4, (132, 128, 152, 255))
    rect(d, 5, 6, 18, 52, (48, 24, 78, 255))
    rect(d, 6, 6, 16, 48, (72, 34, 114, 255))
    rect(d, 7, 8, 14, 44, (40, 20, 66, 255))
    # Twin-horn/diamond silver sigil
    rect(d, 13, 14, 2, 22, (194, 198, 228, 230))
    rect(d, 10, 18, 8, 2, (194, 198, 228, 230))
    rect(d, 11, 24, 6, 4, (224, 102, 255, 220))
    rect(d, 5, 58, 7, 12, (48, 24, 78, 255))
    rect(d, 16, 58, 7, 12, (48, 24, 78, 255))
    rect(d, 6, 70, 5, 5, (34, 16, 54, 255))
    rect(d, 17, 70, 5, 5, (34, 16, 54, 255))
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


def draw_cursed_sentinel_frame(pose: str = "idle", frame: int = 0) -> Image.Image:
    """
    Stage 4 Elite Castle Guardian — The Cursed Sentinel.
    Imposing dark-fantasy armored knight (54x58 normal, 80x58 windup/attack) wielding a
    massive two-handed cursed greataxe-halberd, horned iron greathelm, spiked pauldrons,
    dark crimson cloak, and supernatural glowing eyes/rune core.
    Left-edge alignment uses cx=27 so extra front width shifts forward via Sprite2D offset.x.
    """
    wide = pose in ("windup", "attack")
    w = 90 if wide else 54
    h = 58
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 27

    iron_dark = (22, 24, 34, 255)
    iron_mid = (52, 56, 76, 255)
    iron_hi = (128, 138, 174, 255)
    iron_rim = (192, 204, 232, 255)
    cape_dark = (48, 12, 22, 255)
    cape_mid = (112, 24, 40, 255)
    cape_hi = (156, 38, 56, 255)
    rune_crimson = (232, 46, 84, 255)
    rune_glow = (255, 132, 168, 255)
    eye_col = (255, 72, 108, 255)
    eye_core = (255, 228, 238, 255)
    axe_shaft = (64, 52, 48, 255)
    axe_steel = (148, 158, 186, 255)
    axe_edge = (226, 234, 250, 255)

    if pose == "death":
        # Heavy shattered plate armor crumpled across stone floor + fallen greataxe
        rect(d, 5, 42, 38, 11, iron_dark)
        rect(d, 8, 40, 28, 8, iron_mid)
        rect(d, 6, 44, 18, 6, cape_dark)
        rect(d, 10, 44, 12, 4, cape_mid)
        rect(d, 31, 39, 13, 12, iron_dark)
        rect(d, 33, 40, 9, 8, iron_mid)
        rect(d, 35, 36, 3, 5, iron_hi)
        # Fallen halberd beside body
        rect(d, 8, 51, 34, 3, axe_shaft)
        rect(d, 37, 45, 9, 10, axe_steel)
        rect(d, 44, 46, 3, 8, rune_crimson)
        # Fading cursed wisps
        rect(d, 16, 31, 2, 4, rune_crimson)
        rect(d, 26, 27, 2, 3, rune_glow)
        rect(d, 37, 30, 2, 3, rune_crimson)
        return img

    bob = -1 if (pose == "walk" and frame == 1) else (2 if pose == "recover" else 0)
    lean = -3 if pose == "hit" else (5 if pose == "attack" else (3 if pose == "recover" else 0))

    if pose == "hit":
        iron_dark = (88, 52, 62, 255)
        iron_mid = (182, 114, 126, 255)
        iron_hi = (255, 208, 214, 255)

    # Flowing dark crimson war cloak behind armored shoulders
    cloak_sway = -3 if pose == "attack" else (-1 if pose == "walk" and frame == 0 else 0)
    d.polygon(
        [
            (cx - 5 + lean, 20 + bob),
            (cx - 17 + lean + cloak_sway, 47 + bob),
            (cx - 6 + lean + cloak_sway, 51 + bob),
            (cx + 2 + lean, 38 + bob),
        ],
        fill=cape_dark,
    )
    d.polygon(
        [
            (cx - 6 + lean, 22 + bob),
            (cx - 14 + lean + cloak_sway, 44 + bob),
            (cx - 7 + lean + cloak_sway, 47 + bob),
        ],
        fill=cape_mid,
    )

    # Heavy Armored Greaves & Iron Sabatons (bottom around y=54..55)
    step = 4 if (pose == "walk" and frame == 0) else (-4 if pose == "walk" else 0)
    l_off = -4 + lean - step if pose != "attack" else -7 + lean
    r_off = 3 + lean + step if pose != "attack" else 5 + lean
    rect(d, cx + l_off, 38 + bob, 7, 13, iron_dark)
    rect(d, cx + l_off + 1, 39 + bob, 4, 10, iron_mid)
    rect(d, cx + l_off - 1, 50 + bob, 9, 5, iron_dark)
    rect(d, cx + l_off, 50 + bob, 7, 2, iron_hi)

    rect(d, cx + r_off, 38 + bob, 7, 13, iron_dark)
    rect(d, cx + r_off + 2, 39 + bob, 4, 10, iron_mid)
    rect(d, cx + r_off, 50 + bob, 9, 5, iron_dark)
    rect(d, cx + r_off + 1, 50 + bob, 7, 2, iron_hi)

    # Armored Tassets & Massive Breastplate with Glowing Cursed Rune Core
    rect(d, cx - 10 + lean, 20 + bob, 20, 20, iron_dark)
    rect(d, cx - 8 + lean, 21 + bob, 16, 17, iron_mid)
    rect(d, cx - 7 + lean, 22 + bob, 14, 5, iron_hi)
    # Waist belt & crimson tabard front strip
    rect(d, cx - 10 + lean, 35 + bob, 20, 4, iron_dark)
    rect(d, cx - 3 + lean, 38 + bob, 7, 10, cape_mid)
    rect(d, cx - 1 + lean, 39 + bob, 3, 7, cape_hi)
    # Chestplate supernatural rune core (pulses brighter on detect & windup)
    rune_bright = pose in ("detect", "windup", "attack")
    rect(d, cx - 1 + lean, 26 + bob, 4, 6, rune_glow if rune_bright else rune_crimson)
    rect(d, cx + lean, 27 + bob, 2, 4, eye_core if rune_bright else rune_glow)

    # Heavy Spiked Shoulder Pauldrons
    rect(d, cx - 15 + lean, 18 + bob, 9, 9, iron_dark)
    rect(d, cx - 14 + lean, 19 + bob, 7, 6, iron_mid)
    rect(d, cx - 14 + lean, 19 + bob, 6, 2, iron_hi)
    rect(d, cx - 16 + lean, 16 + bob, 3, 3, iron_rim)

    rect(d, cx + 6 + lean, 18 + bob, 9, 9, iron_dark)
    rect(d, cx + 7 + lean, 19 + bob, 7, 6, iron_mid)
    rect(d, cx + 8 + lean, 19 + bob, 6, 2, iron_hi)
    rect(d, cx + 13 + lean, 16 + bob, 3, 3, iron_rim)

    # Distinctive Fluted Barbute Greathelm, Spiked Crest & Supernatural Glowing Eyes
    helm_y = 6 + bob + (2 if pose == "recover" else 0)
    rect(d, cx - 7 + lean, helm_y, 15, 14, iron_dark)
    rect(d, cx - 5 + lean, helm_y + 1, 12, 11, iron_mid)
    rect(d, cx - 4 + lean, helm_y + 1, 9, 3, iron_hi)
    # Curved helm horns / crest
    rect(d, cx - 8 + lean, helm_y - 3, 3, 5, iron_hi)
    rect(d, cx - 10 + lean, helm_y - 5, 3, 3, iron_rim)
    rect(d, cx + 4 + lean, helm_y - 4, 3, 6, iron_hi)
    rect(d, cx + 6 + lean, helm_y - 6, 3, 3, iron_rim)
    # Visor slit + glowing crimson supernatural eyes
    rect(d, cx - 1 + lean, helm_y + 6, 8, 4, (10, 6, 14, 255))
    eye_w = 3 if pose in ("detect", "windup") else 2
    rect(d, cx + lean, helm_y + 7, eye_w, 2, eye_col)
    rect(d, cx + 4 + lean, helm_y + 7, eye_w, 2, eye_col)
    rect(d, cx + 1 + lean, helm_y + 7, 1, 1, eye_core)
    rect(d, cx + 5 + lean, helm_y + 7, 1, 1, eye_core)
    if pose == "detect":
        # Distinct alert supernatural eye-flare glint
        d.line([(cx + 6 + lean, helm_y + 4), (cx + 12 + lean, helm_y + 10)], fill=rune_glow, width=1)
        d.line([(cx + 12 + lean, helm_y + 4), (cx + 6 + lean, helm_y + 10)], fill=rune_glow, width=1)

    # Massive Two-Handed Cursed Halberd / Greataxe
    if pose == "windup":
        # Heavy overhead back-swing telegraph with crimson curse aura
        rect(d, cx - 4 + lean, 16 + bob, 6, 6, iron_hi)
        d.line([(cx - 12, 26), (cx + 14, 5)], fill=axe_shaft, width=3)
        d.polygon([(cx - 16, 4), (cx - 2, 2), (cx - 4, 20), (cx - 19, 17)], fill=axe_steel, outline=iron_dark)
        d.line([(cx - 17, 5), (cx - 18, 16)], fill=axe_edge, width=2)
        rect(d, cx - 12, 9, 5, 3, rune_crimson)
        d.arc([cx - 24, 0, cx + 18, 28], start=-165, end=-15, fill=(246, 62, 96, 225), width=3)
    elif pose == "attack":
        # Short controlled forward heavy cleave reaching far ahead inside w=80
        rect(d, cx + 7 + lean, 23, 8, 6, iron_hi)
        rect(d, cx + 10 + lean, 24, 34, 4, axe_shaft)
        # Massive crescent greataxe head & glowing crimson curse crescent
        d.polygon([(cx + 34 + lean, 12), (cx + 48 + lean, 15), (cx + 49 + lean, 38), (cx + 33 + lean, 36)], fill=axe_steel, outline=iron_dark)
        d.line([(cx + 47 + lean, 16), (cx + 48 + lean, 37)], fill=axe_edge, width=2)
        rect(d, cx + 38 + lean, 22, 6, 5, rune_crimson)
        d.arc([cx + 14 + lean, 4, cx + 52 + lean, 48], start=-68, end=66, fill=(238, 44, 86, 220), width=4)
        d.arc([cx + 19 + lean, 8, cx + 50 + lean, 44], start=-52, end=52, fill=(255, 198, 214, 245), width=2)
    elif pose == "recover":
        # Halberd slammed downward resting into stone (vulnerable recovery punish opening!)
        rect(d, cx + 8 + lean, 31 + bob, 6, 5, iron_mid)
        d.line([(cx + 4 + lean, 26 + bob), (cx + 19 + lean, 53)], fill=axe_shaft, width=3)
        d.polygon([(cx + 12 + lean, 40), (cx + 24 + lean, 43), (cx + 23 + lean, 56), (cx + 11 + lean, 53)], fill=axe_steel, outline=iron_dark)
        rect(d, cx + 15 + lean, 46, 4, 3, rune_crimson)
    elif pose == "detect":
        # Weapon snapped across chest in battle-ready diagonal guard
        rect(d, cx + 7 + lean, 25 + bob, 6, 5, iron_hi)
        d.line([(cx - 4 + lean, 42 + bob), (cx + 21 + lean, 11 + bob)], fill=axe_shaft, width=3)
        d.polygon([(cx + 14 + lean, 6 + bob), (cx + 25 + lean, 10 + bob), (cx + 24 + lean, 26 + bob), (cx + 12 + lean, 22 + bob)], fill=axe_steel, outline=iron_dark)
        d.line([(cx + 24 + lean, 11 + bob), (cx + 23 + lean, 25 + bob)], fill=axe_edge, width=2)
        rect(d, cx + 17 + lean, 14 + bob, 4, 3, rune_glow)
    elif pose == "hit":
        d.line([(cx - 8, 12), (cx + 10, 32)], fill=(255, 108, 128, 245), width=2)
        d.line([(cx + 10, 13), (cx - 7, 30)], fill=(255, 232, 214, 245), width=1)
        d.line([(cx + 4 + lean, 44), (cx + 15 + lean, 15)], fill=axe_shaft, width=3)
        rect(d, cx + 11 + lean, 12, 8, 12, axe_steel)
    else:
        # Upright heavy sentry posture holding towering halberd forward
        arm_x = cx + 8 + lean
        rect(d, arm_x, 25 + bob, 6, 5, iron_mid)
        rect(d, arm_x + 3, 7 + bob, 3, 46, axe_shaft)
        d.polygon([(arm_x + 4, 7 + bob), (arm_x + 15, 11 + bob), (arm_x + 14, 27 + bob), (arm_x + 4, 22 + bob)], fill=axe_steel, outline=iron_dark)
        d.line([(arm_x + 14, 12 + bob), (arm_x + 13, 26 + bob)], fill=axe_edge, width=2)
        rect(d, arm_x + 7, 15 + bob, 4, 3, rune_crimson)

    return img


def make_castle_broken_arch() -> Image.Image:
    """144x156 weathered crumbling Gothic stone arch prop for Stage 4 ruined towers."""
    w, h = 144, 156
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone_d = (34, 34, 52, 255)
    stone_m = (56, 58, 86, 255)
    stone_hi = (90, 96, 132, 255)
    # Left intact pier & half-arch crown
    rect(d, 10, 48, 22, h - 48, stone_d)
    rect(d, 14, 50, 14, h - 52, stone_m)
    rect(d, 26, 48, 4, h - 48, stone_hi)
    # Jagged broken right pier
    rect(d, w - 32, 82, 22, h - 82, stone_d)
    rect(d, w - 28, 84, 14, h - 86, stone_m)
    rect(d, w - 30, 74, 12, 10, stone_m)
    rect(d, w - 26, 68, 6, 8, stone_hi)
    # Broken upper Gothic rib curving from left pier toward jagged break
    for i in range(44):
        t = i / 43.0
        ax = int(18 + t * 62)
        ay = int(50 - math.sin(t * math.pi * 0.78) * 38)
        rect(d, ax, ay, 14, 12, stone_d)
        rect(d, ax + 2, ay + 2, 10, 7, stone_m)
        rect(d, ax + 2, ay + 1, 8, 2, stone_hi)
    return img


def make_castle_cursed_obelisk() -> Image.Image:
    """40x104 dark-basalt rune obelisk with subtle crimson curse sigils for Stage 4 halls."""
    w, h = 40, 104
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    basalt_d = (24, 24, 36, 255)
    basalt_m = (42, 44, 64, 255)
    basalt_hi = (78, 82, 114, 255)
    rune = (212, 42, 78, 220)
    rune_hi = (255, 134, 164, 235)
    # Pedestal & tapered monolith shaft
    rect(d, 4, 88, 32, 16, basalt_d)
    rect(d, 6, 89, 28, 5, basalt_m)
    d.polygon([(20, 6), (29, 22), (31, 88), (9, 88), (11, 22)], fill=basalt_d)
    d.polygon([(20, 10), (27, 23), (28, 86), (12, 86), (13, 23)], fill=basalt_m)
    d.line([(20, 10), (13, 24), (12, 86)], fill=basalt_hi, width=2)
    # Subtle glowing crimson runic glyphs along monolith face
    for ry in (30, 46, 62, 74):
        rect(d, 18, ry, 4, 7, rune)
        rect(d, 19, ry + 1, 2, 4, rune_hi)
        rect(d, 16, ry + 3, 8, 2, rune)
    return img


def draw_iron_warden_frame(pose: str = "idle", frame: int = 0) -> Image.Image:
    """
    Stage 5 Giant Enemy — THE IRON WARDEN (68x76 normal, 108x76 attack/windup poses).
    Gigantic heavily-armored castle executioner completely distinct from Cursed Sentinel:
    flat-topped riveted iron cage executioner helm (no horns), chained iron shoulder shackles
    (no cape), massive barrel-forged chestplate, and an oversized notched iron Greatcleaver-Maul.
    """
    wide = pose in ("windup_exec", "attack_exec", "windup_crush", "attack_crush")
    w = 108 if wide else 68
    h = 76
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 34

    iron_dark = (18, 20, 28, 255)
    iron_mid = (46, 50, 64, 255)
    iron_hi = (108, 116, 140, 255)
    iron_rim = (176, 186, 212, 255)
    chain_col = (84, 88, 106, 255)
    chain_hi = (154, 164, 188, 255)
    cleaver_dark = (28, 30, 42, 255)
    cleaver_steel = (118, 126, 152, 255)
    cleaver_edge = (218, 226, 242, 255)
    ember_dark = (164, 26, 46, 255)
    ember_bright = (255, 58, 92, 255)
    ember_core = (255, 218, 208, 255)

    if pose == "death":
        # Massive shattered iron executioner armor collapsed with broken cage helm & greatcleaver
        rect(d, 8, 55, 48, 15, iron_dark)
        rect(d, 12, 52, 36, 11, iron_mid)
        rect(d, 14, 52, 32, 3, iron_hi)
        # Hanging chains strewn over fallen torso
        for lx in range(12, 46, 6):
            rect(d, lx, 57, 4, 4, chain_hi)
            rect(d, lx + 2, 61, 4, 3, chain_col)
        # Cracked squared executioner helm resting beside shoulders
        rect(d, 40, 48, 18, 17, iron_dark)
        rect(d, 42, 50, 14, 12, iron_mid)
        rect(d, 44, 55, 10, 3, ember_dark)
        # Shattered Greatcleaver slab flat on stone
        rect(d, 10, 68, 44, 4, iron_dark)
        rect(d, 42, 61, 18, 12, cleaver_steel)
        rect(d, 56, 62, 4, 10, cleaver_edge)
        # Rising dying embers
        rect(d, 20, 40, 3, 5, ember_bright)
        rect(d, 34, 34, 2, 4, ember_core)
        rect(d, 49, 38, 3, 5, ember_bright)
        return img

    bob = 0
    if pose == "walk" and frame == 1:
        bob = -2
    elif pose in ("recover", "windup_crush"):
        bob = 4
    elif pose == "windup_exec":
        bob = -2

    lean = 0
    if pose == "hit":
        lean = -4
    elif pose == "attack_crush":
        lean = 8
    elif pose == "attack_exec":
        lean = 5
    elif pose == "recover":
        lean = 4
    elif pose == "windup_crush":
        lean = -4

    if pose == "hit":
        iron_dark = (78, 36, 44, 255)
        iron_mid = (164, 88, 96, 255)
        iron_hi = (255, 198, 200, 255)

    # Heavy trailing iron chains anchored from rear waist & pauldrons (distinct from Sentinel's cloak)
    chain_sway = -5 if pose in ("attack_crush", "turn") else (-2 if pose == "walk" else 0)
    prev_chain = None
    for idx in range(5):
        cy_l = 32 + bob + idx * 7
        cx_l = cx - 15 + lean + chain_sway - idx
        if prev_chain is not None:
            d.line([prev_chain, (cx_l + 2, cy_l + 2)], fill=iron_dark, width=3)
        rect(d, cx_l, cy_l, 5, 6, iron_dark)
        rect(d, cx_l + 1, cy_l + 1, 3, 4, chain_col)
        rect(d, cx_l + 1, cy_l + 1, 2, 2, chain_hi)
        prev_chain = (cx_l + 2, cy_l + 3)

    # Massive Riveted Iron Greaves & Square Executioner Boots
    step = 6 if (pose == "walk" and frame == 0) else (-6 if pose == "walk" else 0)
    if pose == "attack_crush":
        l_off, r_off = -11 + lean, 6 + lean
    elif pose in ("attack_exec", "recover", "windup_crush"):
        l_off, r_off = -10 + lean, 5 + lean
    elif pose == "turn":
        l_off, r_off = -6 + lean, 3 + lean
    else:
        l_off, r_off = -9 + lean - step, 3 + lean + step

    for leg_x in (l_off, r_off):
        rect(d, cx + leg_x, 48 + bob, 10, 18, iron_dark)
        rect(d, cx + leg_x + 2, 49 + bob, 6, 15, iron_mid)
        rect(d, cx + leg_x + 2, 49 + bob, 3, 12, iron_hi)
        # Knee bolt & massive heavy sabaton
        rect(d, cx + leg_x + 3, 53 + bob, 4, 3, iron_rim)
        rect(d, cx + leg_x - 2, 65 + bob, 13, 8, iron_dark)
        rect(d, cx + leg_x - 1, 66 + bob, 10, 4, iron_mid)
        rect(d, cx + leg_x, 66 + bob, 8, 2, iron_hi)

    # Barrel-Chested Riveted Iron Cuirass + Heavy Chain Harness
    torso_w = 24 if pose == "turn" else 30
    tx = cx - torso_w // 2 + lean
    ty = 24 + bob
    rect(d, tx, ty, torso_w, 26, iron_dark)
    rect(d, tx + 2, ty + 2, torso_w - 4, 22, iron_mid)
    rect(d, tx + 3, ty + 3, torso_w - 6, 6, iron_hi)
    # Iron waist girdle & heavy armored loin-tassets
    rect(d, tx - 1, ty + 21, torso_w + 2, 6, iron_dark)
    rect(d, tx + 1, ty + 22, torso_w - 2, 3, chain_col)
    rect(d, cx - 5 + lean, ty + 26, 11, 12, iron_dark)
    rect(d, cx - 3 + lean, ty + 27, 7, 9, ember_dark)
    # Diagonal iron chains bolted across breastplate
    for ci in range(5):
        rect(d, tx + 4 + ci * 4, ty + 4 + ci * 3, 4, 4, chain_col)
        rect(d, tx + 5 + ci * 4, ty + 5 + ci * 3, 2, 2, chain_hi)
    # Glowing furnace-crimson executioner heart seal
    glow_hi = pose in ("detect", "windup_exec", "attack_exec", "windup_crush", "attack_crush")
    rect(d, cx - 3 + lean, ty + 9, 7, 8, ember_bright if glow_hi else ember_dark)
    rect(d, cx - 1 + lean, ty + 11, 3, 4, ember_core if glow_hi else ember_bright)

    # Hulking Boulder-Shackle Pauldrons (blunt riveted blocks — NO curved horns)
    rect(d, tx - 6, ty - 2, 11, 13, iron_dark)
    rect(d, tx - 5, ty, 9, 10, iron_mid)
    rect(d, tx - 5, ty, 7, 3, iron_hi)
    rect(d, tx - 3, ty + 10, 5, 5, chain_col)

    rect(d, tx + torso_w - 5, ty - 2, 11, 13, iron_dark)
    rect(d, tx + torso_w - 4, ty, 9, 10, iron_mid)
    rect(d, tx + torso_w - 4, ty, 7, 3, iron_hi)
    rect(d, tx + torso_w - 2, ty + 10, 5, 5, chain_col)

    # Towering Flat-Topped Executioner Iron Cage-Helm (ZERO horns — distinct squared crest & mask grille)
    helm_y = 6 + bob + (3 if pose == "recover" else 0)
    helm_w = 18 if pose == "turn" else 20
    hx = cx - helm_w // 2 + lean
    rect(d, hx, helm_y, helm_w, 19, iron_dark)
    rect(d, hx + 2, helm_y + 2, helm_w - 4, 15, iron_mid)
    rect(d, hx + 2, helm_y + 1, helm_w - 4, 3, iron_rim)  # flat iron anvil crown
    # Reinforced collar gorget
    rect(d, hx - 2, helm_y + 16, helm_w + 4, 4, iron_dark)
    rect(d, hx, helm_y + 17, helm_w, 2, chain_hi)
    # Recessed executioner face cage & vertical bars
    visor_x = hx + (2 if pose == "turn" else 5)
    rect(d, visor_x, helm_y + 6, helm_w - 8, 9, (10, 6, 12, 255))
    for gx in range(visor_x + 2, visor_x + helm_w - 9, 3):
        rect(d, gx, helm_y + 6, 1, 9, iron_hi)
    # Blazing crimson eyes inside cage mask
    eye_col = ember_core if pose in ("detect", "windup_exec", "windup_crush") else ember_bright
    rect(d, visor_x + 1, helm_y + 8, 4, 3, ember_bright)
    rect(d, visor_x + helm_w - 13, helm_y + 8, 4, 3, ember_bright)
    rect(d, visor_x + 2, helm_y + 9, 2, 1, eye_col)
    rect(d, visor_x + helm_w - 12, helm_y + 9, 2, 1, eye_col)
    if pose in ("detect", "turn"):
        # Blazing crimson eye-glint flare
        d.line([(visor_x + 8, helm_y + 5), (visor_x + 16, helm_y + 13)], fill=ember_core, width=1)
        d.line([(visor_x + 16, helm_y + 5), (visor_x + 8, helm_y + 13)], fill=ember_core, width=1)

    # Helper to draw massive notched Executioner Greatcleaver-Maul at custom shaft endpoints
    def draw_cleaver_head(tip_x: int, tip_y: int, dir_x: int = 1, dir_y: int = 0) -> None:
        # Bulky scarred iron slab head with blood-ember spine vein
        if abs(dir_x) >= abs(dir_y):
            bx = tip_x - (16 if dir_x > 0 else 4)
            by = tip_y - 11
            rect(d, bx, by, 22, 22, cleaver_dark)
            rect(d, bx + 2, by + 2, 18, 18, cleaver_steel)
            edge_x = bx + 17 if dir_x > 0 else bx + 1
            rect(d, edge_x, by + 2, 4, 18, cleaver_edge)
            # Jagged executioner notch & blood-ember rune core
            rect(d, bx + 5, by + 9, 8, 4, ember_bright)
            rect(d, bx + 10, by - 2, 6, 4, cleaver_dark)
        else:
            bx = tip_x - 11
            by = tip_y - (16 if dir_y > 0 else 6)
            rect(d, bx, by, 22, 24, cleaver_dark)
            rect(d, bx + 2, by + 2, 18, 20, cleaver_steel)
            edge_y = by + 18 if dir_y > 0 else by + 2
            rect(d, bx + 2, edge_y, 18, 4, cleaver_edge)
            rect(d, bx + 8, by + 6, 5, 8, ember_bright)

    # Distinct Weapon & Arm Animations per State (keeping cage helm + glowing crimson eyes clearly legible)
    if pose == "windup_exec":
        # A. Heavy Execution Strike Preparation — colossal cleaver hoisted high over rear shoulder
        rect(d, cx - 11 + lean, 16 + bob, 9, 8, iron_hi)
        d.line([(cx + 6 + lean, 28 + bob), (cx - 18 + lean, 9)], fill=iron_dark, width=4)
        rect(d, cx - 28 + lean, 1, 23, 23, cleaver_dark)
        rect(d, cx - 26 + lean, 3, 19, 19, cleaver_steel)
        rect(d, cx - 10 + lean, 3, 4, 19, cleaver_edge)
        rect(d, cx - 21 + lean, 9, 7, 6, ember_core)
        d.arc([cx - 28, 0, cx + 48, 38], start=-145, end=8, fill=(255, 58, 92, 235), width=3)
    elif pose == "attack_exec":
        # A. Heavy Execution Strike — shattering downward slam crushing into stone directly in front!
        rect(d, cx + 10 + lean, 32, 10, 8, iron_hi)
        d.line([(cx + 12 + lean, 36), (cx + 46 + lean, 54)], fill=iron_dark, width=4)
        d.polygon(
            [
                (cx + 32 + lean, 36),
                (cx + 62 + lean, 40),
                (cx + 66 + lean, 72),
                (cx + 30 + lean, 71),
            ],
            fill=cleaver_dark,
        )
        d.polygon(
            [
                (cx + 35 + lean, 39),
                (cx + 59 + lean, 43),
                (cx + 62 + lean, 69),
                (cx + 33 + lean, 68),
            ],
            fill=cleaver_steel,
        )
        d.line([(cx + 60 + lean, 42), (cx + 63 + lean, 70)], fill=cleaver_edge, width=3)
        rect(d, cx + 41 + lean, 50, 9, 8, ember_core)
        # Towering vertical smash shockwave arc + ground impact sparks
        d.arc([cx + 18 + lean, 6, cx + 70 + lean, 73], start=-85, end=75, fill=(255, 48, 86, 235), width=5)
        d.arc([cx + 24 + lean, 12, cx + 66 + lean, 70], start=-70, end=65, fill=(255, 224, 198, 245), width=2)
        rect(d, cx + 28 + lean, 70, 42, 4, (255, 194, 150, 220))
    elif pose == "windup_crush":
        # B. Forward Crush Preparation — crouched coiled ram holding greatcleaver back & low behind hip
        rect(d, cx - 14 + lean, 40 + bob, 9, 8, iron_hi)
        d.line([(cx + 8 + lean, 39 + bob), (cx - 26 + lean, 44 + bob)], fill=iron_dark, width=4)
        draw_cleaver_head(cx - 22 + lean, 44 + bob, -1, 0)
        # Coiled forward tension glare at front shoulder
        d.line([(cx + 16 + lean, 28 + bob), (cx + 34 + lean, 28 + bob)], fill=ember_bright, width=2)
        d.line([(cx + 14 + lean, 36 + bob), (cx + 38 + lean, 36 + bob)], fill=ember_core, width=2)
    elif pose == "attack_crush":
        # B. Forward Crush — horizontal heavy battering cleave punching far forward!
        rect(d, cx + 14 + lean, 32, 10, 8, iron_hi)
        rect(d, cx + 8 + lean, 34, 42, 5, iron_dark)
        draw_cleaver_head(cx + 48 + lean, 36, 1, 0)
        d.arc([cx + 20 + lean, 18, cx + 66 + lean, 56], start=-55, end=55, fill=(255, 58, 92, 235), width=5)
        d.arc([cx + 26 + lean, 22, cx + 62 + lean, 52], start=-42, end=42, fill=(255, 222, 196, 245), width=2)
    elif pose == "recover":
        # C. Recovery Window — massive cleaver buried into floor ahead, slumped open for counterattack!
        rect(d, cx + 10 + lean, 38 + bob, 9, 8, iron_mid)
        d.line([(cx + 6 + lean, 38 + bob), (cx + 24 + lean, 66)], fill=iron_dark, width=4)
        draw_cleaver_head(cx + 22 + lean, 62, 0, 1)
    elif pose == "turn":
        # Heavy rotational pivot swing showing wide momentum across lower chest/waist
        rect(d, cx + 4 + lean, 33, 9, 8, iron_hi)
        d.line([(cx - 10 + lean, 50), (cx + 22 + lean, 37)], fill=iron_dark, width=4)
        draw_cleaver_head(cx + 22 + lean, 42, 1, 0)
    elif pose == "detect":
        # Weapon planted forward-outward beside broad shoulder so masked helm eyes stay 100% clear
        rect(d, cx + 8 + lean, 30, 9, 8, iron_hi)
        rect(d, cx + 18 + lean, 19, 4, 51, iron_dark)
        draw_cleaver_head(cx + 22 + lean, 34, 1, 0)
    elif pose == "hit":
        d.line([(cx - 12, 18), (cx + 16, 46)], fill=(255, 104, 126, 245), width=3)
        d.line([(cx + 16, 20), (cx - 10, 44)], fill=(255, 232, 214, 245), width=2)
        rect(d, cx + 18 + lean, 24, 4, 44, iron_dark)
        draw_cleaver_head(cx + 22 + lean, 38, 1, 0)
    else:
        # Heavy hulking sentry / walk stance bracing colossal cleaver forward-low at ready guard
        ax = cx + 13 + lean
        rect(d, ax - 3, 31 + bob, 9, 8, iron_mid)
        d.line([(ax - 2, 29 + bob), (ax + 9, 64 + bob)], fill=iron_dark, width=4)
        draw_cleaver_head(ax + 8, 52 + bob, 1, 0)

    return img


def make_castle_giant_iron_door() -> Image.Image:
    """136x156 monumental riveted dark-iron castle double gate for Stage 5 The Iron Gauntlet."""
    w, h = 136, 156
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone = (44, 46, 66, 255)
    stone_hi = (82, 88, 122, 255)
    iron_d = (18, 20, 28, 255)
    iron_m = (38, 42, 56, 255)
    iron_hi = (108, 118, 146, 255)
    crimson = (184, 34, 58, 235)
    # Towering stone gate piers & spiked arch crown
    rect(d, 0, 18, 20, h - 18, stone)
    rect(d, w - 20, 18, 20, h - 18, stone)
    rect(d, 16, 18, 3, h - 18, stone_hi)
    rect(d, w - 19, 18, 3, h - 18, stone_hi)
    rect(d, 6, 0, w - 12, 28, stone)
    rect(d, 10, 2, w - 20, 5, stone_hi)
    # Massive wrought-iron double doors + vertical iron bands
    rect(d, 20, 28, w - 40, h - 28, iron_d)
    rect(d, 24, 32, w // 2 - 26, h - 34, iron_m)
    rect(d, w // 2 + 2, 32, w // 2 - 26, h - 34, iron_m)
    rect(d, w // 2 - 2, 28, 4, h - 28, iron_d)
    # Horizontal iron cross-braces + heavy dome rivets + central skull-rune plates
    for hy in (46, 86, 124):
        rect(d, 20, hy, w - 40, 8, iron_d)
        rect(d, 20, hy + 1, w - 40, 2, iron_hi)
        for rx in range(28, w - 28, 14):
            rect(d, rx, hy + 3, 3, 3, iron_hi)
    # Heavy circular iron ring knockers & crimson forge seals
    d.ellipse([40, 96, 56, 112], outline=iron_hi, width=3)
    d.ellipse([w - 56, 96, w - 40, 112], outline=iron_hi, width=3)
    rect(d, 46, 62, 6, 12, crimson)
    rect(d, w - 52, 62, 6, 12, crimson)
    return img


def make_castle_execution_frame() -> Image.Image:
    """128x152 ancient executioner iron gallows & anvil chopping block frame for Stage 5."""
    w, h = 128, 152
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    iron_d = (20, 22, 32, 255)
    iron_m = (48, 52, 70, 255)
    iron_hi = (106, 114, 142, 255)
    wood_d = (42, 26, 22, 255)
    blood_rust = (118, 28, 42, 230)
    # Massive iron frame uprights & crossbeam overhead
    rect(d, 10, 12, 16, h - 12, iron_d)
    rect(d, 13, 14, 8, h - 16, iron_m)
    rect(d, w - 26, 12, 16, h - 12, iron_d)
    rect(d, w - 21, 14, 8, h - 16, iron_m)
    rect(d, 4, 6, w - 8, 18, iron_d)
    rect(d, 8, 9, w - 16, 10, iron_m)
    rect(d, 8, 8, w - 16, 3, iron_hi)
    # Suspended heavy notched guillotine/execution blade hanging by chains inside frame
    rect(d, 38, 24, 4, 24, iron_hi)
    rect(d, w - 42, 24, 4, 24, iron_hi)
    d.polygon([(30, 44), (w - 30, 44), (w - 30, 74), (30, 62)], fill=iron_m, outline=iron_d)
    d.line([(31, 61), (w - 31, 73)], fill=(198, 206, 228, 255), width=2)
    rect(d, 56, 51, 16, 6, blood_rust)
    # Base execution timber-and-iron anvil block
    rect(d, 40, h - 28, 48, 28, iron_d)
    rect(d, 44, h - 26, 40, 10, wood_d)
    rect(d, 46, h - 26, 36, 4, blood_rust)
    return img


def make_castle_hanging_chains() -> Image.Image:
    """48x140 heavy ceiling chains + suspended iron shackle cage for Stage 5 vaults."""
    w, h = 48, 140
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    chain_d = (26, 28, 40, 255)
    chain_m = (64, 70, 92, 255)
    chain_hi = (128, 138, 168, 255)
    # Left continuous forged chain (alternating wide/narrow interlocking links)
    rect(d, 12, 0, 2, 104, chain_d)
    for idx, cy in enumerate(range(0, 102, 7)):
        if idx % 2 == 0:
            rect(d, 10, cy, 6, 8, chain_d)
            rect(d, 11, cy + 1, 4, 6, chain_m)
            rect(d, 11, cy + 1, 2, 3, chain_hi)
        else:
            rect(d, 11, cy, 4, 8, chain_d)
            rect(d, 12, cy + 1, 2, 6, chain_hi)
    # Right continuous chain holding suspended iron cage/shackle ring
    rect(d, 32, 0, 2, 80, chain_d)
    for idx, cy in enumerate(range(0, 78, 7)):
        if idx % 2 == 0:
            rect(d, 30, cy, 6, 8, chain_d)
            rect(d, 31, cy + 1, 4, 6, chain_m)
            rect(d, 31, cy + 1, 2, 3, chain_hi)
        else:
            rect(d, 31, cy, 4, 8, chain_d)
            rect(d, 32, cy + 1, 2, 6, chain_hi)
    # Suspended iron shackle ring + small hanging iron cage
    rect(d, 22, 78, 22, 5, chain_d)
    rect(d, 20, 83, 26, 44, chain_d)
    for bx in (22, 28, 34, 40):
        rect(d, bx, 85, 3, 38, chain_m)
        rect(d, bx, 85, 1, 38, chain_hi)
    rect(d, 20, 123, 26, 6, chain_d)
    rect(d, 30, 96, 6, 8, (196, 42, 64, 195))  # faint cursed ember inside hanging cage
    return img


def make_castle_broken_pillar() -> Image.Image:
    """48x112 sheared crumbling ancient stone column for Stage 5 ruined defensive corridors."""
    w, h = 48, 112
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone_d = (28, 30, 44, 255)
    stone_m = (52, 56, 82, 255)
    stone_hi = (94, 102, 138, 255)
    # Plinth & sheared shaft
    rect(d, 4, h - 18, 40, 18, stone_d)
    rect(d, 6, h - 16, 36, 6, stone_hi)
    d.polygon([(9, 26), (18, 14), (26, 32), (37, 20), (39, h - 18), (9, h - 18)], fill=stone_d)
    d.polygon([(12, 28), (18, 18), (26, 35), (35, 23), (36, h - 20), (12, h - 20)], fill=stone_m)
    rect(d, 13, 32, 4, h - 54, stone_hi)
    rect(d, 22, 44, 3, h - 66, stone_d)
    return img


# ==============================================================================
# 4. ARCADE TOUCH BUTTON ICONS (128x128: Crisp Metallic Sword + Jump)
# ==============================================================================
def make_arcade_circle_btn(kind: str, pressed: bool) -> Image.Image:
    """
    Draw 256x256 dark-fantasy metallic circular button and downsample via LANCZOS to 128x128
    to match Retro Rage Arcade's standard 128x128 touch controls (Coin Hell / Bullet Betrayal).
    """
    hi_size = 256
    img = Image.new("RGBA", (hi_size, hi_size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = hi_size // 2, hi_size // 2

    if kind == "sword":
        outer_ring = (232, 92, 108, 255) if pressed else (178, 184, 206, 238)
        inner_ring = (255, 198, 160, 185) if pressed else (106, 112, 138, 145)
        bg_fill = (52, 22, 34, 235) if pressed else (22, 24, 38, 215)
    else:  # jump gold
        outer_ring = (255, 234, 134, 255) if pressed else (238, 194, 62, 240)
        inner_ring = (255, 246, 190, 175) if pressed else (178, 144, 52, 145)
        bg_fill = (58, 44, 14, 235) if pressed else (24, 20, 12, 215)

    d.ellipse([8, 8, hi_size - 9, hi_size - 9], fill=bg_fill, outline=outer_ring, width=10)
    d.ellipse([22, 22, hi_size - 23, hi_size - 23], outline=inner_ring, width=4)

    if kind == "sword":
        s2 = math.sqrt(0.5)
        ux, uy = s2, -s2
        nx, ny = -s2, -s2

        def pt(along: float, perp: float) -> tuple[float, float]:
            return (cx + ux * along + nx * perp, cy + uy * along + ny * perp)

        # Sharp metallic broadsword silhouette
        d.polygon(
            [pt(86, 0), pt(64, -15), pt(-22, -16), pt(-22, 16), pt(64, 15)],
            fill=(16, 16, 26, 255),
        )
        d.polygon(
            [pt(82, 0), pt(63, -12), pt(-20, -13), pt(-20, 0)],
            fill=(238, 244, 255, 255) if not pressed else (255, 248, 242, 255),
        )
        d.polygon(
            [pt(82, 0), pt(63, -12), pt(-18, -13), pt(-18, -8), pt(61, -8)],
            fill=(255, 255, 255, 255),
        )
        d.polygon(
            [pt(82, 0), pt(-20, 0), pt(-20, 13), pt(63, 12)],
            fill=(136, 146, 174, 255),
        )
        d.polygon(
            [pt(82, 0), pt(-18, 9), pt(-18, 13), pt(63, 12)],
            fill=(96, 104, 130, 255),
        )
        d.polygon(
            [pt(52, 0), pt(46, -3), pt(-18, -3), pt(-18, 3), pt(46, 3)],
            fill=(62, 68, 92, 255),
        )

        guard_dark = (34, 28, 24, 255)
        guard_body = (182, 144, 72, 255) if not pressed else (228, 184, 96, 255)
        guard_hi = (240, 210, 132, 255)
        d.polygon([pt(-16, -42), pt(-29, -46), pt(-32, 46), pt(-16, 42)], fill=guard_dark)
        d.polygon([pt(-18, -38), pt(-27, -41), pt(-29, 41), pt(-18, 38)], fill=guard_body)
        d.polygon([pt(-18, -34), pt(-22, -36), pt(-22, 36), pt(-18, 34)], fill=guard_hi)
        d.polygon([pt(-11, 0), pt(-23, -14), pt(-35, 0), pt(-23, 14)], fill=guard_body, outline=guard_hi)

        d.polygon(
            [pt(-29, -8), pt(-64, -7), pt(-64, 7), pt(-29, 8)],
            fill=(78, 26, 32, 255),
            outline=(26, 16, 18, 255),
        )
        for cord in (-38, -48, -58):
            d.line([pt(cord, -7), pt(cord - 3, 7)], fill=(138, 52, 60, 255), width=3)

        d.polygon([pt(-60, 0), pt(-74, -14), pt(-88, 0), pt(-74, 14)], fill=guard_body, outline=guard_dark)
        d.polygon([pt(-64, 0), pt(-74, -10), pt(-84, 0)], fill=guard_hi)
    else:
        col_hi = (255, 246, 186, 255) if pressed else (248, 212, 92, 255)
        col_lo = (212, 164, 48, 255)
        d.polygon(
            [(cx, cy - 66), (cx + 52, cy - 8), (cx + 22, cy - 8), (cx + 22, cy + 54),
             (cx - 22, cy + 54), (cx - 22, cy - 8), (cx - 52, cy - 8)],
            fill=col_lo,
            outline=(38, 28, 12, 255),
        )
        d.polygon(
            [(cx, cy - 58), (cx + 42, cy - 12), (cx + 16, cy - 12), (cx + 16, cy + 48),
             (cx - 16, cy + 48), (cx - 16, cy - 12), (cx - 42, cy - 12)],
            fill=col_hi,
        )

    return img.resize((128, 128), Image.Resampling.LANCZOS)


def main() -> None:
    obsolete = [
        "col_shadow_shield", "col_btn_shield", "col_btn_shield_pressed",
        "col_btn_deflect", "col_btn_deflect_pressed",
        "col_btn_blade", "col_btn_blade_pressed",
        "col_shadow_idle", "col_shadow_jump", "col_shadow_double_jump",
        "col_shadow_fall", "col_shadow_attack", "col_shadow_deflect", "col_shadow_death",
    ] + [f"col_shadow_run_{i}" for i in range(1, 5)]
    for old_name in obsolete:
        for ext in (".png", ".png.import"):
            p = os.path.join(OUT_DIR, f"{old_name}{ext}")
            if os.path.exists(p):
                os.remove(p)

    # Small Devil Warrior (Horns, Tail, Shadow Blade, 2-phase slash, Hit, Death)
    save_img("col_devil_idle", draw_devil_frame("idle"))
    for i in range(4):
        save_img(f"col_devil_run_{i + 1}", draw_devil_frame("run", i))
    save_img("col_devil_jump", draw_devil_frame("jump"))
    save_img("col_devil_double_jump", draw_devil_frame("double_jump"))
    save_img("col_devil_fall", draw_devil_frame("fall"))
    save_img("col_devil_attack_1", draw_devil_frame("attack_1"))
    save_img("col_devil_attack_2", draw_devil_frame("attack_2"))
    save_img("col_devil_hit", draw_devil_frame("hit"))
    save_img("col_devil_death", draw_devil_frame("death"))

    # Stage 1 Basic Blade Enemy
    save_img("col_enemy_blade_idle", draw_blade_enemy_frame("idle"))
    save_img("col_enemy_blade_walk_1", draw_blade_enemy_frame("walk", 0))
    save_img("col_enemy_blade_walk_2", draw_blade_enemy_frame("walk", 1))
    save_img("col_enemy_blade_windup", draw_blade_enemy_frame("windup"))
    save_img("col_enemy_blade_attack", draw_blade_enemy_frame("attack"))
    save_img("col_enemy_blade_hit", draw_blade_enemy_frame("hit"))
    save_img("col_enemy_blade_death", draw_blade_enemy_frame("death"))

    # Stage 2 Shadow Assassin Enemy
    save_img("col_enemy_assassin_idle", draw_shadow_assassin_frame("idle"))
    save_img("col_enemy_assassin_walk_1", draw_shadow_assassin_frame("walk", 0))
    save_img("col_enemy_assassin_walk_2", draw_shadow_assassin_frame("walk", 1))
    save_img("col_enemy_assassin_dash_prep", draw_shadow_assassin_frame("dash_prep"))
    save_img("col_enemy_assassin_dash", draw_shadow_assassin_frame("dash"))
    save_img("col_enemy_assassin_windup", draw_shadow_assassin_frame("windup"))
    save_img("col_enemy_assassin_attack", draw_shadow_assassin_frame("attack"))
    save_img("col_enemy_assassin_hit", draw_shadow_assassin_frame("hit"))
    save_img("col_enemy_assassin_death", draw_shadow_assassin_frame("death"))

    # Stage 3 Gargoyle Hunter Enemy
    save_img("col_enemy_gargoyle_idle", draw_gargoyle_hunter_frame("idle"))
    save_img("col_enemy_gargoyle_walk_1", draw_gargoyle_hunter_frame("walk", 0))
    save_img("col_enemy_gargoyle_walk_2", draw_gargoyle_hunter_frame("walk", 1))
    save_img("col_enemy_gargoyle_windup", draw_gargoyle_hunter_frame("windup"))
    save_img("col_enemy_gargoyle_attack", draw_gargoyle_hunter_frame("attack"))
    save_img("col_enemy_gargoyle_takeoff", draw_gargoyle_hunter_frame("takeoff"))
    save_img("col_enemy_gargoyle_fly", draw_gargoyle_hunter_frame("fly"))
    save_img("col_enemy_gargoyle_dive_prep", draw_gargoyle_hunter_frame("dive_prep"))
    save_img("col_enemy_gargoyle_dive_attack", draw_gargoyle_hunter_frame("dive_attack"))
    save_img("col_enemy_gargoyle_hit", draw_gargoyle_hunter_frame("hit"))
    save_img("col_enemy_gargoyle_death", draw_gargoyle_hunter_frame("death"))

    # Stage 4 Cursed Sentinel Enemy (9 animation frames)
    save_img("col_enemy_sentinel_idle", draw_cursed_sentinel_frame("idle"))
    save_img("col_enemy_sentinel_walk_1", draw_cursed_sentinel_frame("walk", 0))
    save_img("col_enemy_sentinel_walk_2", draw_cursed_sentinel_frame("walk", 1))
    save_img("col_enemy_sentinel_detect", draw_cursed_sentinel_frame("detect"))
    save_img("col_enemy_sentinel_windup", draw_cursed_sentinel_frame("windup"))
    save_img("col_enemy_sentinel_attack", draw_cursed_sentinel_frame("attack"))
    save_img("col_enemy_sentinel_recover", draw_cursed_sentinel_frame("recover"))
    save_img("col_enemy_sentinel_hit", draw_cursed_sentinel_frame("hit"))
    save_img("col_enemy_sentinel_death", draw_cursed_sentinel_frame("death"))

    generate_stage5_assets()

    # Approved Medieval Castle Environment + Gate Lock Bars + Stage 2/3/4 Props
    save_img("col_castle_sky_bg", make_castle_sky_bg())
    save_img("col_castle_far", make_castle_far())
    save_img("col_castle_mid", make_castle_mid())
    save_img("col_castle_wall_masonry", make_castle_wall_masonry())
    save_img("col_castle_floor_tile", make_castle_floor_tile())
    save_img("col_castle_ceiling_vault", make_castle_ceiling_vault())
    save_img("col_castle_pillar", make_castle_pillar())
    save_img("col_castle_archway_bg", make_castle_archway_bg())
    save_img("col_castle_broken_arch", make_castle_broken_arch())
    save_img("col_castle_cursed_obelisk", make_castle_cursed_obelisk())
    save_img("col_castle_gate_entrance", make_castle_gate_entrance())
    save_img("col_castle_sanctum_door", make_castle_sanctum_door())
    save_img("col_exit_gate_bars", make_exit_gate_bars())
    save_img("col_castle_torch_wall", make_castle_torch_wall())
    save_img("col_castle_banner", make_castle_banner())
    save_img("col_castle_obsidian_banner", make_castle_obsidian_banner())
    save_img("col_castle_brazier", make_castle_brazier())
    save_img("col_castle_spire_bell", make_castle_spire_bell())
    save_img("col_castle_battlement_crenel", make_castle_battlement_crenel())
    save_img("col_castle_window_slit", make_castle_window_slit())
    save_img("col_castle_spikes_emerged", make_castle_spikes_emerged())

    # 128x128 Touch Action Icons (Realistic Metallic Sword + Jump)
    save_img("col_btn_sword", make_arcade_circle_btn("sword", False))
    save_img("col_btn_sword_pressed", make_arcade_circle_btn("sword", True))
    save_img("col_btn_jump", make_arcade_circle_btn("jump", False))
    save_img("col_btn_jump_pressed", make_arcade_circle_btn("jump", True))
    print(f"Generated Devil Warrior, Sword Button & Castle assets in: {OUT_DIR}")


def generate_stage5_assets() -> None:
    """Generate only Stage 5 Iron Warden (12 poses) + Stage 5 architecture props."""
    save_img("col_enemy_warden_idle", draw_iron_warden_frame("idle"))
    save_img("col_enemy_warden_walk_1", draw_iron_warden_frame("walk", 0))
    save_img("col_enemy_warden_walk_2", draw_iron_warden_frame("walk", 1))
    save_img("col_enemy_warden_turn", draw_iron_warden_frame("turn"))
    save_img("col_enemy_warden_detect", draw_iron_warden_frame("detect"))
    save_img("col_enemy_warden_windup_exec", draw_iron_warden_frame("windup_exec"))
    save_img("col_enemy_warden_attack_exec", draw_iron_warden_frame("attack_exec"))
    save_img("col_enemy_warden_windup_crush", draw_iron_warden_frame("windup_crush"))
    save_img("col_enemy_warden_attack_crush", draw_iron_warden_frame("attack_crush"))
    save_img("col_enemy_warden_recover", draw_iron_warden_frame("recover"))
    save_img("col_enemy_warden_hit", draw_iron_warden_frame("hit"))
    save_img("col_enemy_warden_death", draw_iron_warden_frame("death"))

    save_img("col_castle_giant_iron_door", make_castle_giant_iron_door())
    save_img("col_castle_execution_frame", make_castle_execution_frame())
    save_img("col_castle_hanging_chains", make_castle_hanging_chains())
    save_img("col_castle_broken_pillar", make_castle_broken_pillar())
    print(f"Generated Stage 5 Iron Warden & Iron Gauntlet props in: {OUT_DIR}")


if __name__ == "__main__":
    if "--stage5-only" in sys.argv:
        generate_stage5_assets()
    else:
        main()
