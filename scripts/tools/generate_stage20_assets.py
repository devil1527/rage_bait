"""Generate original World 4 Stage 20 ('KYUUBI — THE NINE-TAILED FOX') artwork:
- Gigantic supernatural living four-legged black nine-tailed fox (ZERO dragon/robot/armor parts).
- Natural vulpine body proportions, long snout, sharp fangs, pointed fox ears, thick dark fur,
  and bushy fluffy fox tail sprite for 9 independently animated tails.
- Compact crimson energy ball, Earthbreaker ground cracks & shockwave, and Giant Shuriken finale sprite.
- Sanctuary arena background & platform tiles.
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path(r"c:\AntiGravity\Games\rage_bait\assets\sprites")


def _draw_quadruped_fox(d: ImageDraw.ImageDraw, pose: str = "idle") -> None:
    """Draw a terrifying gigantic living 4-legged black fox facing RIGHT (+X) inside 168x112 canvas.
    Ground level is y = 106. Sleek natural fox limbs, thick furry shoulders, tapered fox muzzle,
    tall pointed furry ears, burning crimson eyes. ZERO armor, metal, horns, spikes, or dragon traits.
    """
    fur_black = (7, 5, 11, 255)
    fur_deep = (15, 10, 21, 255)
    fur_charcoal = (26, 15, 30, 255)
    fur_outline = (74, 16, 32, 255)
    inner_ear = (132, 16, 36, 255)
    crimson_eye = (255, 24, 48, 255)
    eye_core = (255, 212, 200, 255)
    jaw_crimson = (146, 12, 32, 255)
    fang_white = (240, 232, 228, 255)
    maw_glow = (255, 56, 78, 235)

    body_dy = 12
    head_dx = 0
    head_dy = 12
    jaw_open = 2

    if pose == "run1":
        body_dy = 9
        head_dx = 5
        head_dy = 13
        jaw_open = 5
    elif pose == "run2":
        body_dy = 13
        head_dx = 2
        head_dy = 15
        jaw_open = 4
    elif pose == "crouch":
        body_dy = 20
        head_dx = 8
        head_dy = 23
        jaw_open = 7
    elif pose == "mouth_charge":
        body_dy = 14
        head_dx = 6
        head_dy = 14
        jaw_open = 13
    elif pose == "paw_raise":
        # Reared back firmly onto hindquarters while lifting thick black forepaws high off ground
        body_dy = 8
        head_dx = -4
        head_dy = 4
        jaw_open = 9
    elif pose == "hurt":
        body_dy = 10
        head_dx = -5
        head_dy = 9
        jaw_open = 8
    elif pose == "weakened":
        body_dy = 23
        head_dx = 2
        head_dy = 26
        jaw_open = 5
    elif pose == "defeat":
        body_dy = 36
        head_dx = 7
        head_dy = 38
        jaw_open = 2

    # 1) FAR HIND LEG & FAR FRONT LEG (slender natural fox limb proportions)
    if pose == "run1":
        d.polygon([(36, 54 + body_dy), (48, 54 + body_dy), (28, 76 + body_dy // 2), (16, 98), (11, 98), (22, 74 + body_dy // 2)], fill=fur_black)
        d.polygon([(90, 52 + body_dy), (102, 52 + body_dy), (124, 72 + body_dy // 2), (134, 84), (124, 86), (102, 66 + body_dy // 2)], fill=fur_black)
    elif pose == "run2":
        d.polygon([(36, 54 + body_dy), (48, 54 + body_dy), (54, 78), (48, 105), (41, 105), (40, 78)], fill=fur_black)
        d.polygon([(86, 54 + body_dy), (98, 54 + body_dy), (88, 82), (80, 105), (73, 105), (78, 80)], fill=fur_black)
    elif pose == "paw_raise":
        d.polygon([(30, 56 + body_dy), (46, 56 + body_dy), (44, 82), (40, 105), (30, 105), (28, 78)], fill=fur_black)
        # Far paw raised high in air ahead of chest
        d.polygon([(92, 46 + body_dy), (106, 36 + body_dy), (126, 22 + body_dy), (134, 28 + body_dy), (126, 36 + body_dy), (104, 52 + body_dy)], fill=fur_black, outline=fur_outline)
    elif pose == "defeat":
        d.polygon([(26, 94), (46, 92), (32, 106), (12, 106)], fill=fur_black)
        d.polygon([(90, 94), (110, 94), (122, 106), (98, 106)], fill=fur_black)
    else:
        d.polygon([(36, 54 + body_dy), (48, 54 + body_dy), (46, 80), (42, 105), (34, 105), (34, 78)], fill=fur_black)
        d.polygon([(88, 52 + body_dy), (99, 52 + body_dy), (104, 80), (108, 105), (99, 105), (90, 78)], fill=fur_black)

    # 2) LITHE MUSCULAR QUADRUPEDAL FOX TORSO + THICK FURRY MANE/SPINE FLUFF
    torso_tilt = -9 if pose == "paw_raise" else (4 if pose == "crouch" else 0)
    torso = [
        (24, 52 + body_dy),
        (36, 37 + body_dy),
        (56, 38 + body_dy),
        (80, 34 + body_dy + torso_tilt),
        (102, 40 + body_dy + torso_tilt),
        (104, 60 + body_dy + torso_tilt // 2),
        (80, 66 + body_dy),
        (54, 62 + body_dy),
        (30, 66 + body_dy),
    ]
    d.polygon(torso, fill=fur_black, outline=fur_outline)

    # Sleek curved charcoal spine fur highlight (clean organic wolf-fox silhouette, ZERO spikes)
    d.line([(36, 40 + body_dy), (58, 39 + body_dy), (82, 37 + body_dy + torso_tilt)], fill=fur_charcoal, width=3)
    d.polygon([
        (76, 40 + body_dy + torso_tilt),
        (98, 41 + body_dy + torso_tilt),
        (100, 61 + body_dy + torso_tilt // 2),
        (82, 62 + body_dy),
    ], fill=fur_deep)
    d.polygon([(80, 48 + body_dy + torso_tilt), (66, 54 + body_dy), (78, 59 + body_dy)], fill=fur_charcoal)

    # 3) NEAR HIND LEG & NEAR FORELEG (athletic digitigrade fox anatomy: thigh -> hock -> slender ankle -> paw)
    if pose == "run1":
        d.polygon([(24, 48 + body_dy), (42, 50 + body_dy), (28, 72), (10, 96), (3, 98), (6, 88), (20, 66)], fill=fur_deep, outline=fur_outline)
        d.polygon([(82, 46 + body_dy), (98, 48 + body_dy), (118, 66), (134, 80), (126, 86), (110, 74), (92, 60)], fill=fur_deep, outline=fur_outline)
    elif pose == "run2":
        d.polygon([(26, 50 + body_dy), (44, 50 + body_dy), (52, 78), (48, 105), (39, 105), (38, 78)], fill=fur_deep, outline=fur_outline)
        d.polygon([(80, 46 + body_dy), (96, 48 + body_dy), (90, 78), (82, 105), (73, 105), (78, 76)], fill=fur_deep, outline=fur_outline)
    elif pose == "crouch":
        d.polygon([(22, 54 + body_dy), (44, 54 + body_dy), (32, 84), (16, 105), (8, 105), (22, 76)], fill=fur_deep, outline=fur_outline)
        d.polygon([(80, 50 + body_dy), (98, 52 + body_dy), (108, 82), (118, 105), (106, 105), (90, 78)], fill=fur_deep, outline=fur_outline)
    elif pose == "paw_raise":
        d.polygon([(22, 52 + body_dy), (42, 54 + body_dy), (34, 80), (24, 105), (14, 105), (22, 74)], fill=fur_deep, outline=fur_outline)
        # Heavy black fox foreleg lifted dramatically upward/forward BELOW jaw so both paws clearly read mid-smash!
        d.polygon([
            (76, 44 + body_dy), (94, 46 + body_dy), (124, 44 + body_dy),
            (136, 56 + body_dy), (126, 68 + body_dy), (110, 60 + body_dy), (92, 60 + body_dy),
        ], fill=fur_deep, outline=crimson_eye)
        for cx, cy in [(133, 56 + body_dy), (130, 62 + body_dy), (124, 67 + body_dy)]:
            d.polygon([(cx, cy), (cx + 8, cy + 5), (cx + 1, cy + 6)], fill=fang_white)
    elif pose == "weakened":
        d.polygon([(24, 60 + body_dy), (42, 60 + body_dy), (34, 105), (22, 105)], fill=fur_deep, outline=fur_outline)
        d.polygon([(80, 58 + body_dy), (96, 60 + body_dy), (106, 105), (94, 105)], fill=fur_deep, outline=fur_outline)
    elif pose == "defeat":
        d.polygon([(18, 92), (42, 92), (24, 106), (6, 106)], fill=fur_deep, outline=fur_outline)
        d.polygon([(82, 92), (106, 92), (124, 106), (98, 106)], fill=fur_deep, outline=fur_outline)
    else:
        # Elegant tapered fox stance
        d.polygon([(24, 48 + body_dy), (44, 50 + body_dy), (34, 78), (30, 105), (20, 105), (22, 74)], fill=fur_deep, outline=fur_outline)
        d.polygon([(78, 46 + body_dy), (96, 48 + body_dy), (102, 78), (108, 105), (97, 105), (88, 76)], fill=fur_deep, outline=fur_outline)

    # 4) FURRED NECK & SLEEK LONG-MUZZLED VULPINE FOX HEAD
    hx = 98 + head_dx
    hy = 28 + head_dy + torso_tilt // 2

    d.polygon([
        (84, 42 + body_dy + torso_tilt),
        (hx - 4, hy + 8),
        (hx + 14, hy + 16),
        (100, 58 + body_dy + torso_tilt // 2),
    ], fill=fur_black, outline=fur_outline)

    # Cheek fur ruff tufts
    d.polygon([(hx - 8, hy + 14), (hx - 18, hy + 19), (hx - 6, hy + 24), (hx + 4, hy + 21)], fill=fur_deep, outline=fur_outline)

    # Far Tall Pointed Fox Ear
    d.polygon([(hx + 6, hy + 5), (hx + 2, hy - 18), (hx + 17, hy + 2)], fill=fur_black, outline=fur_outline)
    d.polygon([(hx + 7, hy + 2), (hx + 4, hy - 11), (hx + 13, hy + 1)], fill=inner_ear)

    # Sleek tapered Fox Skull & Long Pointed Muzzle
    d.polygon([
        (hx - 10, hy + 9),
        (hx + 4, hy - 2),
        (hx + 24, hy),
        (hx + 56, hy + 10),
        (hx + 52, hy + 15),
        (hx + 18, hy + 16),
        (hx - 4, hy + 18),
    ], fill=fur_black, outline=fur_outline)

    d.line([(hx + 12, hy + 3), (hx + 50, hy + 10)], fill=fur_charcoal, width=2)
    d.polygon([(hx + 51, hy + 9), (hx + 57, hy + 11), (hx + 53, hy + 15)], fill=(26, 6, 14, 255))

    # Open Snarling Fox Jaws & Subtle Sharp Fangs
    jy = hy + 15 + jaw_open
    if jaw_open >= 4:
        d.polygon([(hx + 14, hy + 13), (hx + 48, hy + 13), (hx + 42, jy + 1), (hx + 12, jy)], fill=jaw_crimson)
        if pose == "mouth_charge":
            vx, vy = hx + 38, hy + 14 + jaw_open // 3
            d.ellipse([vx - 13, vy - 13, vx + 13, vy + 13], fill=(210, 18, 42, 145))
            d.ellipse([vx - 8, vy - 8, vx + 8, vy + 8], fill=maw_glow)
            d.ellipse([vx - 3, vy - 3, vx + 3, vy + 3], fill=(255, 232, 224, 255))

    d.polygon([
        (hx + 2, hy + 15),
        (hx + 47, jy),
        (hx + 40, jy + 4),
        (hx + 8, jy + 5),
        (hx - 4, hy + 19),
    ], fill=fur_black, outline=fur_outline)

    # Sharp Canine Fangs (longer front canines + smaller molars)
    for fx, fh in [(22, 4), (32, 4), (43, 6)]:
        d.polygon([(hx + fx - 2, hy + 14), (hx + fx + 2, hy + 14), (hx + fx, hy + 14 + fh)], fill=fang_white)
    if jaw_open >= 4:
        for fx, fh in [(21, 3), (31, 4), (40, 5)]:
            d.polygon([(hx + fx - 1, jy + 1), (hx + fx + 2, jy + 1), (hx + fx, jy - fh)], fill=fang_white)

    # Near Tall Pointed Fox Ear
    d.polygon([(hx - 6, hy + 7), (hx - 14, hy - 22), (hx + 8, hy)], fill=fur_deep, outline=fur_outline)
    d.polygon([(hx - 5, hy + 3), (hx - 10, hy - 14), (hx + 4, hy + 1)], fill=inner_ear)

    # Burning Crimson Fox Slit Eye
    d.polygon([
        (hx + 15, hy + 6),
        (hx + 29, hy + 3),
        (hx + 26, hy + 8),
        (hx + 14, hy + 8),
    ], fill=crimson_eye)
    d.polygon([(hx + 19, hy + 6), (hx + 25, hy + 5), (hx + 23, hy + 7)], fill=eye_core)

    if pose == "hurt":
        d.polygon(torso, fill=(255, 190, 190, 90))
    elif pose == "weakened":
        d.ellipse([hx + 16, hy + 2, hx + 30, hy + 10], fill=(255, 42, 68, 70))


def generate_kyuubi_fox_poses() -> None:
    poses = [
        "idle",
        "run1",
        "run2",
        "crouch",
        "mouth_charge",
        "paw_raise",
        "hurt",
        "weakened",
        "defeat",
    ]
    w, h = 168, 112
    for pose in poses:
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        _draw_quadruped_fox(d, pose=pose)
        img.save(SPRITES_DIR / f"nn_boss_kyuubi_{pose}.png")


def generate_bushy_fox_tail() -> None:
    """Natural thick, bushy black fox tail (124x44) with sinuous layered fur tufts & subtle crimson-tipped brush.
    Pivot sits cleanly near right (x=116, y=22) so offset (-52, 0) fans all 9 tails organically behind haunches."""
    w, h = 124, 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    outer_fur = [
        (120, 19), (100, 14), (76, 7), (48, 5), (22, 11), (6, 18), (1, 22),
        (14, 30), (36, 37), (62, 36), (88, 30), (106, 25), (120, 24),
    ]
    d.polygon(outer_fur, fill=(8, 6, 12, 255), outline=(72, 14, 30, 255))

    inner_fur = [
        (114, 21), (90, 17), (62, 13), (36, 15), (16, 22),
        (38, 28), (64, 29), (92, 24), (114, 22),
    ]
    d.polygon(inner_fur, fill=(22, 11, 24, 255))

    # Sweeping pointed fur tufts along upper/lower tail curves (natural fox tail fluff, zero spots!)
    for tx, ty, flip in [(78, 12, -1), (56, 10, -1), (36, 14, -1), (68, 32, 1), (46, 33, 1)]:
        d.polygon([(tx + 8, ty), (tx - 10, ty + 4 * flip), (tx - 2, ty - 2 * flip)], fill=(34, 14, 28, 235))

    # Glowing dark-crimson supernatural fur tip
    d.polygon([(28, 13), (10, 17), (1, 22), (12, 28), (28, 30), (20, 22)], fill=(192, 18, 40, 230))
    d.polygon([(18, 18), (7, 20), (2, 22), (9, 25), (18, 24)], fill=(255, 78, 86, 240))

    img.save(SPRITES_DIR / "nn_boss_kyuubi_tail.png")


def generate_crimson_energy_ball_and_fx() -> None:
    # 1. Small Crimson Energy Ball (24x24) — replaces laser completely
    ew, eh = 24, 24
    eimg = Image.new("RGBA", (ew, eh), (0, 0, 0, 0))
    ed = ImageDraw.Draw(eimg, "RGBA")
    cx, cy = 12, 12
    ed.ellipse([2, 2, 21, 21], fill=(160, 14, 34, 110))
    ed.ellipse([5, 5, 18, 18], fill=(236, 28, 54, 235), outline=(255, 96, 114, 255))
    ed.ellipse([8, 8, 15, 15], fill=(255, 198, 184, 255))
    eimg.save(SPRITES_DIR / "nn_kyuubi_energy_ball.png")

    # 2. Earthbreaker Shockwave (64x48) — dark stone/crimson ground fissure surge
    sw, sh = 64, 48
    simg = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    sd = ImageDraw.Draw(simg, "RGBA")
    sd.polygon([
        (2, sh - 2), (14, 20), (24, 30), (34, 5), (44, 24), (54, 14), (62, sh - 2),
    ], fill=(14, 9, 18, 255), outline=(235, 36, 56, 255))
    sd.polygon([(12, sh - 2), (24, 26), (34, 12), (44, 28), (54, sh - 2)], fill=(210, 26, 48, 210))
    sd.polygon([(24, sh - 2), (34, 20), (42, sh - 2)], fill=(255, 168, 142, 240))
    simg.save(SPRITES_DIR / "nn_kyuubi_shockwave.png")

    # 3. Earthbreaker Natural Stone Crack Decal (160x20) — natural ground cracks before impact (NOT an arrow!)
    cw, ch = 160, 20
    cimg = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cimg, "RGBA")
    pts = [(6, 14), (24, 8), (44, 15), (68, 6), (92, 14), (118, 7), (142, 14), (154, 10)]
    cd.line(pts, fill=(235, 32, 54, 240), width=3)
    cd.line(pts, fill=(255, 174, 148, 255), width=1)
    for bx in [28, 68, 112]:
        cd.line([(bx, 9), (bx - 8, 2)], fill=(255, 68, 78, 220), width=2)
        cd.line([(bx, 11), (bx + 9, 18)], fill=(220, 28, 46, 220), width=2)
    cimg.save(SPRITES_DIR / "nn_kyuubi_ground_crack.png")

    # 4. Giant Final Shuriken (48x48) — huge glowing supernatural ninja weapon for the 11th final strike
    gw, gh = 48, 48
    gimg = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gimg, "RGBA")
    gc = 24
    # Outer blazing aura ring
    gd.ellipse([3, 3, 44, 44], fill=(42, 215, 255, 64), outline=(120, 245, 255, 195))
    # 4 huge razor-edged steel + neon cyan-crimson spirit blades
    blades = [
        [(gc - 5, gc - 5), (gc, 1), (gc + 8, gc - 6), (gc + 4, gc)],
        [(gc + 5, gc - 5), (46, gc), (gc + 6, gc + 8), (gc, gc + 4)],
        [(gc + 5, gc + 5), (gc, 46), (gc - 8, gc + 6), (gc - 4, gc)],
        [(gc - 5, gc + 5), (1, gc), (gc - 6, gc - 8), (gc, gc - 4)],
    ]
    for b in blades:
        gd.polygon(b, fill=(24, 34, 52, 255), outline=(110, 245, 255, 255))
    gd.ellipse([gc - 8, gc - 8, gc + 8, gc + 8], fill=(16, 24, 40, 255), outline=(255, 76, 108, 255))
    gd.ellipse([gc - 4, gc - 4, gc + 4, gc + 4], fill=(195, 252, 255, 255))
    gimg.save(SPRITES_DIR / "nn_giant_shuriken.png")


def generate_arena_environment() -> None:
    # Preserve / refine clean dark Sanctuary sky, eclipse blood moon, ruined shrines, stone floor & ledges
    w, h = 960, 540
    sky = Image.new("RGBA", (w, h), (7, 2, 9, 255))
    px = sky.load()
    for y in range(h):
        t = y / (h - 1)
        r = int(9 + 72 * (t ** 1.48))
        g = int(3 + 8 * (t ** 2.1))
        b = int(12 + 20 * math.sin(t * math.pi))
        for x in range(w):
            px[x, y] = (min(255, r), min(255, g), min(255, b), 255)

    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov, "RGBA")

    for y in range(290, h):
        t = (y - 290) / float(h - 290)
        d.line([(0, y), (w, y)], fill=(164, 12, 30, int(108 * t)))

    mx, my = 480, 118
    for rad, col in [
        (134, (132, 8, 28, 34)),
        (106, (186, 14, 36, 62)),
        (82, (230, 24, 48, 120)),
        (64, (248, 38, 56, 242)),
    ]:
        d.ellipse([mx - rad, my - rad, mx + rad, my + rad], fill=col)
    d.ellipse([mx - 44, my - 44, mx + 44, my + 44], fill=(16, 4, 12, 232))
    d.arc([mx - 68, my - 68, mx + 68, my + 68], 0, 360, fill=(255, 110, 96, 180), width=2)

    for i in range(105):
        sx = (i * 199 + 41) % (w - 4) + 2
        sy = (i * 107 + 23) % (h - 14) + 6
        a = 80 + (i % 4) * 38
        d.rectangle([sx, sy, sx + (1 if i % 2 else 2), sy + 2], fill=(255, 68, 62, a))

    sky = Image.alpha_composite(sky, ov)
    sky.save(SPRITES_DIR / "nn_kyuubi_sky_bg.png")

    fw, fh = 960, 280
    far = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    fd = ImageDraw.Draw(far, "RGBA")
    fd.rectangle([0, 200, fw, fh], fill=(18, 5, 12, 235))
    towers = [(60, 110, 88), (220, 72, 110), (430, 56, 132), (650, 84, 108), (820, 102, 96)]
    for tx, ty, tw in towers:
        fd.rectangle([tx, ty + 32, tx + tw, 240], fill=(22, 6, 14, 245))
        fd.polygon([(tx - 18, ty + 34), (tx + tw // 2, ty), (tx + tw + 18, ty + 34)], fill=(28, 7, 16, 250), outline=(140, 16, 36, 150))
        fd.rectangle([tx + tw // 2 - 5, ty + 52, tx + tw // 2 + 5, ty + 84], fill=(215, 28, 48, 175))
    far.save(SPRITES_DIR / "nn_kyuubi_far.png")

    mw, mh = 960, 180
    mid = Image.new("RGBA", (mw, mh), (0, 0, 0, 0))
    md = ImageDraw.Draw(mid, "RGBA")
    for px_x in range(40, mw, 160):
        ph = 96 + (px_x % 48)
        md.rectangle([px_x, mh - ph, px_x + 28, mh], fill=(28, 10, 20, 240), outline=(110, 18, 34, 140))
        md.polygon([(px_x - 6, mh - ph), (px_x + 14, mh - ph - 14), (px_x + 34, mh - ph)], fill=(34, 12, 24, 245))
        md.line([(px_x + 14, mh - ph + 16), (px_x + 14, mh - 18)], fill=(210, 28, 48, 150), width=2)
    mid.save(SPRITES_DIR / "nn_kyuubi_mid.png")

    tw, th = 96, 32
    tile = Image.new("RGBA", (tw, th), (24, 14, 24, 255))
    td = ImageDraw.Draw(tile, "RGBA")
    td.rectangle([0, 0, tw - 1, 5], fill=(122, 34, 52, 255))
    td.line([(0, 0), (tw - 1, 0)], fill=(242, 86, 106, 255), width=1)
    for bx in range(0, tw, 32):
        td.rectangle([bx, 6, bx + 31, th - 1], fill=(26, 14, 26, 255), outline=(48, 22, 42, 255))
        td.line([(bx + 8, 9), (bx + 15, 19), (bx + 23, 27)], fill=(224, 28, 52, 215), width=1)
    tile.save(SPRITES_DIR / "nn_kyuubi_floor_tile.png")

    pw, ph = 96, 24
    plat = Image.new("RGBA", (pw, ph), (28, 14, 28, 255))
    pd = ImageDraw.Draw(plat, "RGBA")
    pd.rectangle([0, 0, pw - 1, 4], fill=(154, 42, 62, 255))
    pd.line([(0, 0), (pw - 1, 0)], fill=(255, 118, 128, 255), width=1)
    pd.rectangle([0, 5, pw - 1, ph - 1], fill=(24, 12, 24, 255), outline=(72, 24, 46, 255))
    for rx in [16, 48, 80]:
        pd.polygon([(rx, 9), (rx + 5, 14), (rx, 19), (rx - 5, 14)], fill=(232, 36, 58, 235))
    plat.save(SPRITES_DIR / "nn_kyuubi_plat.png")

    pi_w, pi_h = 32, 160
    pil = Image.new("RGBA", (pi_w, pi_h), (0, 0, 0, 0))
    pid = ImageDraw.Draw(pil, "RGBA")
    pid.rectangle([6, 8, 26, pi_h - 1], fill=(28, 12, 24, 255), outline=(92, 22, 42, 255))
    pid.rectangle([2, 0, 30, 12], fill=(42, 18, 34, 255), outline=(146, 30, 52, 255))
    pid.line([(16, 20), (16, pi_h - 12)], fill=(215, 32, 54, 195), width=2)
    pil.save(SPRITES_DIR / "nn_kyuubi_pillar.png")

    fa_w, fa_h = 192, 128
    fac = Image.new("RGBA", (fa_w, fa_h), (0, 0, 0, 0))
    fad = ImageDraw.Draw(fac, "RGBA")
    fad.rectangle([0, 12, fa_w - 1, fa_h - 1], fill=(22, 10, 20, 220), outline=(74, 20, 38, 230))
    fad.line([(0, 12), (fa_w - 1, 12)], fill=(176, 34, 56, 230), width=2)
    for vx in [32, 96, 160]:
        fad.line([(vx, 22), (vx + 8, 68), (vx - 4, 112)], fill=(195, 28, 48, 165), width=2)
    fac.save(SPRITES_DIR / "nn_kyuubi_facade.png")


def main() -> None:
    SPRITES_DIR.mkdir(parents=True, exist_ok=True)
    # Remove obsolete laser-beam sprite from old design cleanly if present
    for obsolete in ["nn_kyuubi_breath_beam.png", "nn_kyuubi_breath_beam.png.import", "nn_boss_kyuubi_roar.png", "nn_boss_kyuubi_roar.png.import", "nn_boss_kyuubi_charge.png", "nn_boss_kyuubi_charge.png.import", "nn_boss_kyuubi_earthbreaker.png", "nn_boss_kyuubi_earthbreaker.png.import"]:
        p = SPRITES_DIR / obsolete
        if p.exists():
            p.unlink()
    generate_kyuubi_fox_poses()
    generate_bushy_fox_tail()
    generate_crimson_energy_ball_and_fx()
    generate_arena_environment()
    print("Generated true quadrupedal Fox Kyuubi & Giant Shuriken assets cleanly.")


if __name__ == "__main__":
    main()
