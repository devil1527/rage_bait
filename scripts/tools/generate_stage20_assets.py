"""Generate original World 4 Stage 20 ('KYUUBI, THE NINE-TAILED TERROR') final boss
character sprites, articulated nine-tail segment, Crimson Breath beam, Earthbreaker
shockwave, and Shadow-Crimson Sanctuary Arena environment textures.

Design notes:
- Original obsidian-armored eastern dragon-fox hybrid (NOT related to Naruto's Kurama).
- VisualRoot facing convention: default +X (facing right), VisualRoot.scale.x flips cleanly.
- Clean alpha cutouts, bold high-contrast silhouettes, dark midnight-violet/obsidian plates
  laced with jagged crimson magma veins, glowing white-crimson slit eyes, ivory fangs,
  and 9 razor-edged obsidian-and-flame articulated tail blades.
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path(r"c:\AntiGravity\Games\rage_bait\assets\sprites")


def _draw_kyuubi_base(
    d: ImageDraw.ImageDraw,
    w: int,
    h: int,
    pose: str = "idle",
) -> None:
    """Draw Kyuubi facing RIGHT (+X) inside a 128x112 canvas. Anchor floor center ~ (62, 108)."""
    obsidian_dark = (14, 10, 20, 255)
    obsidian_mid = (28, 17, 34, 255)
    obsidian_rim = (54, 30, 58, 255)
    scale_highlight = (78, 44, 72, 255)
    crimson_deep = (158, 16, 36, 255)
    crimson_bright = (238, 34, 58, 255)
    crimson_core = (255, 118, 96, 255)
    crimson_white = (255, 224, 208, 255)
    ivory_horn = (234, 222, 214, 255)
    horn_shadow = (142, 126, 128, 255)
    aura_glow = (225, 20, 44, 52)

    dy = 0
    dx = 0
    jaw_open = 0
    forearm_lift = 0
    head_tilt = 0

    if pose == "roar":
        dy = -5
        jaw_open = 14
        forearm_lift = -16
        head_tilt = -6
    elif pose == "charge":
        dy = 5
        dx = -3
        jaw_open = 12
        forearm_lift = 4
        head_tilt = 3
    elif pose == "earthbreaker":
        dy = -8
        dx = 2
        jaw_open = 9
        forearm_lift = -22
        head_tilt = -2
    elif pose == "hurt":
        dx = -5
        dy = -2
        jaw_open = 8
        head_tilt = -5
    elif pose == "defeat":
        dy = 12
        dx = -2
        jaw_open = 5
        forearm_lift = 10
        head_tilt = 8

    # Subtle dark-violet rim outline & wispy crimson energy flamelets instead of flat oval
    for fx_x, fx_y, fx_h in [(24 + dx, 54 + dy, 16), (48 + dx, 36 + dy, 14), (82 + dx, 20 + dy, 12)]:
        d.polygon([
            (fx_x - 3, fx_y),
            (fx_x - 7, fx_y - fx_h),
            (fx_x + 2, fx_y - 4),
        ], fill=(215, 22, 44, 118))

    # Back dorsal dragon-spine ridge blades arcing along upper spine
    spine_pts = [
        (26 + dx, 68 + dy),
        (36 + dx, 46 + dy),
        (50 + dx, 36 + dy),
        (65 + dx, 34 + dy),
    ]
    for sx, sy in spine_pts:
        spike = [(sx - 6, sy + 7), (sx - 12, sy - 11), (sx + 4, sy + 2)]
        d.polygon(spike, fill=obsidian_dark, outline=crimson_bright)
        d.line([(sx - 9, sy - 7), (sx - 1, sy + 3)], fill=crimson_core, width=1)

    # Far rear hind leg & dragon-talon claw
    d.polygon([
        (22 + dx, 72 + dy),
        (40 + dx, 66 + dy),
        (42 + dx, 94 + dy),
        (28 + dx, 106 + dy),
        (16 + dx, 106 + dy),
        (20 + dx, 90 + dy),
    ], fill=obsidian_dark, outline=obsidian_rim)
    # Armored crimson thigh plate
    d.polygon([
        (24 + dx, 76 + dy),
        (36 + dx, 72 + dy),
        (34 + dx, 88 + dy),
        (24 + dx, 90 + dy),
    ], fill=obsidian_mid, outline=crimson_deep)

    # Muscular serpentine dragon-fox main torso
    torso_poly = [
        (22 + dx, 84 + dy),
        (28 + dx, 58 + dy),
        (50 + dx, 42 + dy),
        (76 + dx, 42 + dy),
        (88 + dx, 64 + dy),
        (72 + dx, 84 + dy),
        (44 + dx, 92 + dy),
    ]
    d.polygon(torso_poly, fill=obsidian_mid, outline=obsidian_rim)

    # Layered chest & rib obsidian scale plates + pulsing crimson fissures
    for i, rib_x in enumerate([44, 55, 66]):
        rx = rib_x + dx
        ry = 56 + i * 3 + dy
        d.polygon([
            (rx - 5, ry),
            (rx + 6, ry - 4),
            (rx + 4, ry + 17),
            (rx - 6, ry + 15),
        ], fill=obsidian_dark, outline=crimson_deep)
        d.line([(rx, ry + 1), (rx - 2, ry + 14)], fill=crimson_bright, width=1)

    # Chest crimson reactor crest (fractured fox-dragon seal)
    cx, cy = 78 + dx, 60 + dy
    d.polygon([(cx, cy - 11), (cx + 9, cy), (cx, cy + 12), (cx - 8, cy)], fill=crimson_deep, outline=crimson_bright)
    d.polygon([(cx, cy - 6), (cx + 5, cy), (cx, cy + 6), (cx - 4, cy)], fill=crimson_core)

    # Far fore-claw arm
    fy = 56 + dy + forearm_lift // 2
    d.polygon([
        (74 + dx, fy),
        (92 + dx, fy + 10),
        (96 + dx, fy + 24),
        (82 + dx, fy + 26),
        (72 + dx, fy + 12),
    ], fill=obsidian_dark, outline=obsidian_rim)

    # Near heavy armored fore-claw gauntlet
    ay = 56 + dy + forearm_lift
    ax = 66 + dx
    if pose == "earthbreaker":
        # Raised twin slam gauntlet high & menacing
        d.polygon([
            (ax, ay + 12),
            (ax + 12, ay - 6),
            (ax + 32, ay - 2),
            (ax + 38, ay + 16),
            (ax + 24, ay + 24),
            (ax + 12, ay + 16),
        ], fill=obsidian_mid, outline=crimson_bright)
        # Glowing crimson talons pointing downward ready to smash
        for tx_off in [24, 31, 37]:
            d.polygon([
                (ax + tx_off - 2, ay + 20),
                (ax + tx_off + 2, ay + 20),
                (ax + tx_off + 4, ay + 35),
            ], fill=crimson_core, outline=ivory_horn)
    else:
        d.polygon([
            (ax, ay + 6),
            (ax + 16, ay + 2),
            (ax + 22, ay + 28),
            (ax + 28, ay + 44),
            (ax + 14, ay + 46),
            (ax + 8, ay + 26),
        ], fill=obsidian_mid, outline=crimson_deep)
        # Shoulder crimson guard plate
        d.polygon([
            (ax - 4, ay + 4),
            (ax + 12, ay - 4),
            (ax + 20, ay + 8),
            (ax + 4, ay + 14),
        ], fill=obsidian_dark, outline=crimson_bright)
        # Razor claws
        for c_idx in range(3):
            cx_tip = ax + 26 + c_idx * 4
            cy_base = ay + 40 + c_idx * 2
            d.polygon([(cx_tip - 4, cy_base), (cx_tip + 6, cy_base + 5), (cx_tip - 1, cy_base + 6)], fill=ivory_horn)

    # Thick arched dragon-fox neck leading up into massive horned fox skull
    nx = 72 + dx
    ny = 44 + dy + head_tilt // 2
    d.polygon([
        (nx - 12, ny + 14),
        (nx - 4, ny - 14),
        (nx + 16, ny - 12),
        (nx + 18, ny + 16),
    ], fill=obsidian_mid, outline=obsidian_rim)

    # Massive armored Fox-Dragon Head + swept-back twin dragon horns & sharp fox ears
    hx = 74 + dx
    hy = 28 + dy + head_tilt

    # Far swept-back tall fox ear + bone horn
    d.polygon([(hx + 4, hy + 2), (hx - 14, hy - 22), (hx + 10, hy - 8)], fill=obsidian_dark, outline=crimson_deep)
    d.polygon([(hx - 2, hy - 4), (hx - 20, hy - 14), (hx + 2, hy - 10)], fill=horn_shadow)

    # Main armored cranium & cheek ruff
    d.polygon([
        (hx - 14, hy + 4),
        (hx - 4, hy - 10),
        (hx + 20, hy - 10),
        (hx + 34, hy + 2),
        (hx + 14, hy + 12),
        (hx - 8, hy + 14),
    ], fill=obsidian_mid, outline=scale_highlight)

    # Upper snout extending fiercely right (+X)
    d.polygon([
        (hx + 12, hy - 8),
        (hx + 44, hy - 1),
        (hx + 46, hy + 6),
        (hx + 12, hy + 9),
    ], fill=obsidian_dark, outline=crimson_bright)

    # Lower jaw hinged downward depending on jaw_open
    jy = hy + 10 + jaw_open
    # Inner mouth supernatural crimson energy glow when jaw opens
    if jaw_open >= 6:
        d.polygon([
            (hx + 10, hy + 6),
            (hx + 40, hy + 4),
            (hx + 36, jy + 2),
            (hx + 8, jy),
        ], fill=(120, 10, 26, 255))
        d.ellipse([hx + 14, hy + 5, hx + 30, hy + 14 + jaw_open // 2], fill=crimson_bright)

    d.polygon([
        (hx + 4, hy + 11),
        (hx + 40, jy + 2),
        (hx + 34, jy + 8),
        (hx + 2, hy + 18),
    ], fill=obsidian_dark, outline=crimson_deep)

    # Ivory fangs upper + lower
    for fx in [22, 31, 39]:
        d.polygon([(hx + fx - 2, hy + 6), (hx + fx + 2, hy + 6), (hx + fx, hy + 12)], fill=ivory_horn)
    if jaw_open >= 4:
        for fx in [20, 30, 37]:
            d.polygon([(hx + fx - 2, jy + 2), (hx + fx + 2, jy + 2), (hx + fx, jy - 4)], fill=ivory_horn)

    # Near swept-back towering jagged Fox-Ear & glowing inner crimson slit
    d.polygon([
        (hx - 6, hy - 2),
        (hx - 24, hy - 26),
        (hx + 4, hy - 12),
    ], fill=obsidian_mid, outline=crimson_bright)
    d.polygon([
        (hx - 7, hy - 5),
        (hx - 18, hy - 20),
        (hx - 1, hy - 11),
    ], fill=crimson_bright)

    # Swept-back curved dragon obsidian-ivory horn emerging past ear
    d.polygon([
        (hx + 4, hy - 7),
        (hx - 12, hy - 17),
        (hx - 28, hy - 10),
        (hx - 10, hy - 11),
        (hx + 8, hy - 3),
    ], fill=ivory_horn, outline=horn_shadow)

    # Forehead crimson third-seal diamond + blazing slit eye
    d.polygon([(hx + 14, hy - 7), (hx + 18, hy - 3), (hx + 14, hy + 1), (hx + 10, hy - 3)], fill=crimson_core)
    # Slit eye with blazing crimson glow
    d.polygon([
        (hx + 14, hy + 1),
        (hx + 27, hy - 2),
        (hx + 23, hy + 5),
        (hx + 12, hy + 5),
    ], fill=crimson_bright)
    d.polygon([(hx + 17, hy + 2), (hx + 23, hy), (hx + 21, hy + 4)], fill=crimson_white)

    # Pose-specific accents
    if pose == "charge":
        # Swirl of concentrated crimson beam energy building inside jaw vortex
        vx, vy = hx + 42, hy + 8 + jaw_open // 3
        d.ellipse([vx - 15, vy - 15, vx + 15, vy + 15], fill=(235, 22, 48, 128))
        d.ellipse([vx - 9, vy - 9, vx + 9, vy + 9], fill=(255, 84, 92, 215))
        d.ellipse([vx - 4, vy - 4, vx + 4, vy + 4], fill=(255, 240, 228, 255))
        for ang_deg in [0, 45, 90, 135]:
            ar = math.radians(ang_deg)
            d.line([
                (vx - math.cos(ar) * 16, vy - math.sin(ar) * 16),
                (vx + math.cos(ar) * 16, vy + math.sin(ar) * 16),
            ], fill=crimson_white, width=1)
    elif pose == "hurt":
        # Bright impact shock overlay & jagged fracture flash
        d.polygon(torso_poly, fill=(255, 210, 200, 115))
        d.line([(46, 48), (64, 72), (56, 86)], fill=crimson_white, width=2)
    elif pose == "defeat":
        # Splitting magma fissures across breaking armor
        for x1, y1, x2, y2 in [(34, 62, 58, 86), (62, 44, 76, 82), (82, 24, 94, 52)]:
            d.line([(x1, y1), (x2, y2)], fill=crimson_white, width=2)


def generate_kyuubi_sprites() -> None:
    poses = ["idle", "roar", "charge", "earthbreaker", "hurt", "defeat"]
    w, h = 128, 112
    for pose in poses:
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        _draw_kyuubi_base(d, w, h, pose=pose)
        img.save(SPRITES_DIR / f"nn_boss_kyuubi_{pose}.png")


def generate_kyuubi_tail_sprite() -> None:
    """Single articulated curved dragon-fox tail blade segment (104x34).
    Root attachment sits at RIGHT (x=98, y=18) sweeping gracefully LEFT (-X) into a blazing flame blade."""
    w, h = 104, 34
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    # Sinuous dragon-fox tail tapering to a fierce scythe-tip flare
    outer_pts = [
        (100, 14), (80, 11), (56, 7), (32, 9), (12, 15), (2, 17),
        (14, 24), (34, 26), (58, 22), (80, 21), (100, 21),
    ]
    d.polygon(outer_pts, fill=(14, 9, 20, 255), outline=(218, 26, 48, 255))

    inner_pts = [
        (96, 16), (74, 14), (48, 11), (24, 13), (8, 17),
        (24, 21), (50, 20), (76, 19), (96, 19),
    ]
    d.polygon(inner_pts, fill=(46, 14, 34, 255))

    # Swept-back crimson spine ridges along top curve
    for px_x in [82, 64, 46, 29]:
        d.polygon([
            (px_x, 10), (px_x - 8, 3), (px_x - 10, 11),
        ], fill=(172, 18, 40, 255), outline=(255, 76, 76, 255))

    # Razor flame tip at left end
    d.polygon([(30, 11), (12, 12), (1, 17), (12, 24), (30, 23)], fill=(234, 30, 54, 255))
    d.polygon([(22, 14), (10, 15), (4, 17), (12, 20)], fill=(255, 172, 132, 255))

    img.save(SPRITES_DIR / "nn_boss_kyuubi_tail.png")


def generate_kyuubi_attack_fx() -> None:
    # 1. Crimson Breath Beam (128x28) horizontally stretched beam core
    bw, bh = 128, 28
    bimg = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bimg, "RGBA")
    bd.rounded_rectangle([2, 2, bw - 3, bh - 3], radius=12, fill=(180, 14, 38, 175))
    bd.rounded_rectangle([4, 6, bw - 5, bh - 7], radius=8, fill=(248, 36, 62, 235))
    bd.rounded_rectangle([6, 10, bw - 7, bh - 11], radius=4, fill=(255, 226, 210, 255))
    # Jagged plasma teeth along beam edge
    for x in range(12, bw - 12, 18):
        bd.polygon([(x, 6), (x + 7, 1), (x + 12, 6)], fill=(255, 84, 88, 235))
        bd.polygon([(x + 4, bh - 6), (x + 10, bh - 1), (x + 15, bh - 6)], fill=(255, 84, 88, 235))
    bimg.save(SPRITES_DIR / "nn_kyuubi_breath_beam.png")

    # 2. Earthbreaker Shockwave Crest (64x48) surging obsidian/crimson spike wave
    sw, sh = 64, 48
    simg = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    sd = ImageDraw.Draw(simg, "RGBA")
    sd.polygon([
        (2, sh - 2), (14, 18), (24, 30), (34, 4), (44, 24), (54, 12), (62, sh - 2),
    ], fill=(22, 12, 26, 255), outline=(255, 58, 68, 255))
    sd.polygon([
        (10, sh - 2), (22, 24), (34, 11), (44, 28), (56, sh - 2),
    ], fill=(232, 34, 54, 220))
    sd.polygon([
        (22, sh - 2), (34, 18), (44, sh - 2),
    ], fill=(255, 198, 162, 245))
    simg.save(SPRITES_DIR / "nn_kyuubi_shockwave.png")


def generate_arena_environment() -> None:
    # 1. Sky BG (960x540): Shattered Eclipse Moon & Nine-Tailed Abyss Sky
    w, h = 960, 540
    sky = Image.new("RGBA", (w, h), (8, 3, 10, 255))
    px = sky.load()
    for y in range(h):
        t = y / (h - 1)
        r = int(10 + 78 * (t ** 1.45))
        g = int(4 + 10 * (t ** 2.1))
        b = int(14 + 22 * math.sin(t * math.pi))
        for x in range(w):
            px[x, y] = (min(255, r), min(255, g), min(255, b), 255)

    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov, "RGBA")

    # Crimson horizon storm haze
    for y in range(290, h):
        t = (y - 290) / float(h - 290)
        d.line([(0, y), (w, y)], fill=(182, 14, 34, int(118 * t)))

    # Enormous Shattered Blood Moon centered high in sky (480, 122)
    mx, my = 480, 118
    for rad, col in [
        (134, (132, 8, 28, 34)),
        (106, (186, 14, 36, 62)),
        (82, (230, 24, 48, 120)),
        (64, (248, 38, 56, 242)),
    ]:
        d.ellipse([mx - rad, my - rad, mx + rad, my + rad], fill=col)
    # Dark eclipse core + glowing fractured crimson ring cracks
    d.ellipse([mx - 44, my - 44, mx + 44, my + 44], fill=(16, 4, 12, 232))
    for seg in range(9):
        ang = math.radians(-165 + seg * 20)
        r1, r2 = 46, 98
        d.line([
            (mx + math.cos(ang) * r1, my + math.sin(ang) * r1),
            (mx + math.cos(ang + 0.06) * r2, my + math.sin(ang + 0.06) * r2),
        ], fill=(255, 76, 86, 132), width=2)
    d.arc([mx - 68, my - 68, mx + 68, my + 68], 0, 360, fill=(255, 110, 96, 180), width=2)

    # Floating drifting embers across the sanctum sky
    for i in range(110):
        sx = (i * 199 + 41) % (w - 4) + 2
        sy = (i * 107 + 23) % (h - 14) + 6
        a = 80 + (i % 4) * 38
        d.rectangle([sx, sy, sx + (1 if i % 2 else 2), sy + 2], fill=(255, 68, 62, a))

    sky = Image.alpha_composite(sky, ov)
    sky.save(SPRITES_DIR / "nn_kyuubi_sky_bg.png")

    # 2. Far Sanctuary Ruins (960x280)
    fw, fh = 960, 280
    far = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    fd = ImageDraw.Draw(far, "RGBA")
    fd.rectangle([0, 200, fw, fh], fill=(18, 5, 12, 235))
    # Colossal ruined shrine towers & broken curved pagoda roofs
    towers = [(60, 110, 88), (220, 72, 110), (430, 56, 132), (650, 84, 108), (820, 102, 96)]
    for tx, ty, tw in towers:
        fd.rectangle([tx, ty + 32, tx + tw, 240], fill=(22, 6, 14, 245))
        fd.polygon([
            (tx - 18, ty + 34), (tx + tw // 2, ty), (tx + tw + 18, ty + 34),
        ], fill=(28, 7, 16, 250), outline=(140, 16, 36, 150))
        # Crimson sanctuary window slits
        fd.rectangle([tx + tw // 2 - 5, ty + 52, tx + tw // 2 + 5, ty + 84], fill=(215, 28, 48, 175))
    far.save(SPRITES_DIR / "nn_kyuubi_far.png")

    # 3. Mid Broken Sanctuary Colonnades & Fox Crest Obelisks (960x180)
    mw, mh = 960, 180
    mid = Image.new("RGBA", (mw, mh), (0, 0, 0, 0))
    md = ImageDraw.Draw(mid, "RGBA")
    for px_x in range(40, mw, 160):
        ph = 96 + (px_x % 48)
        md.rectangle([px_x, mh - ph, px_x + 28, mh], fill=(28, 10, 20, 240), outline=(110, 18, 34, 140))
        md.polygon([(px_x - 6, mh - ph), (px_x + 14, mh - ph - 14), (px_x + 34, mh - ph)], fill=(34, 12, 24, 245))
        md.line([(px_x + 14, mh - ph + 16), (px_x + 14, mh - 18)], fill=(210, 28, 48, 150), width=2)
    mid.save(SPRITES_DIR / "nn_kyuubi_mid.png")

    # 4. Floor Obsidian Sanctuary Tile (96x32) with clear bevelled collision surface
    tw, th = 96, 32
    tile = Image.new("RGBA", (tw, th), (24, 14, 24, 255))
    td = ImageDraw.Draw(tile, "RGBA")
    # Bright legible crimson-stone walking rim at top
    td.rectangle([0, 0, tw - 1, 5], fill=(122, 34, 52, 255))
    td.line([(0, 0), (tw - 1, 0)], fill=(242, 86, 106, 255), width=1)
    # Stone blocks + glowing crimson magma cracks
    for bx in range(0, tw, 32):
        td.rectangle([bx, 6, bx + 31, th - 1], fill=(26, 14, 26, 255), outline=(48, 22, 42, 255))
        td.line([(bx + 8, 9), (bx + 15, 19), (bx + 23, 27)], fill=(224, 28, 52, 215), width=1)
    tile.save(SPRITES_DIR / "nn_kyuubi_floor_tile.png")

    # 5. Elevated Sanctuary Ledge (96x24)
    pw, ph = 96, 24
    plat = Image.new("RGBA", (pw, ph), (28, 14, 28, 255))
    pd = ImageDraw.Draw(plat, "RGBA")
    pd.rectangle([0, 0, pw - 1, 4], fill=(154, 42, 62, 255))
    pd.line([(0, 0), (pw - 1, 0)], fill=(255, 118, 128, 255), width=1)
    pd.rectangle([0, 5, pw - 1, ph - 1], fill=(24, 12, 24, 255), outline=(72, 24, 46, 255))
    for rx in [16, 48, 80]:
        pd.polygon([(rx, 9), (rx + 5, 14), (rx, 19), (rx - 5, 14)], fill=(232, 36, 58, 235))
    plat.save(SPRITES_DIR / "nn_kyuubi_plat.png")

    # 6. Sanctuary Pillar Prop (32x160) & Backdrop Facade (192x128)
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
    generate_kyuubi_sprites()
    generate_kyuubi_tail_sprite()
    generate_kyuubi_attack_fx()
    generate_arena_environment()
    print("Generated Stage 20 Kyuubi & Sanctuary sprites cleanly in:", SPRITES_DIR)


if __name__ == "__main__":
    main()
