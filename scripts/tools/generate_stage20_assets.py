"""Generate World 4 Stage 20 ('KYUUBI — THE NINE-TAILED FOX') pixel-art sprites:
- Directly modeled on Stage 16's Small Fox (nn_fox_small_*.png) pixel-art anatomy & silhouette,
  crafted at native 96x68 pixel-art resolution and cleanly 2x NEAREST-upscaled to 192x136.
- ZERO internal polygon plate seams, ZERO armor/metal edges, ZERO sharp origami diamonds.
- Unified perimeter rim pass produces an unmistakable living four-legged black nine-tailed fox
  with lush wavy bushy tails, digitigrade paws, cheek fur tufts, tall fox ears, and blazing crimson eyes.
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path(r"c:\AntiGravity\Games\rage_bait\assets\sprites")


def _apply_clean_outer_rim(img: Image.Image, rim_col: tuple[int, int, int, int]) -> Image.Image:
    """Apply a crisp 1px outer pixel-art outline strictly around the exterior silhouette (zero internal plate seams!)."""
    w, h = img.size
    src = img.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                dst[x, y] = src[x, y]
                continue
            has_neighbor = False
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 128:
                    has_neighbor = True
                    break
            if has_neighbor:
                dst[x, y] = rim_col
    return out


def _draw_thick_curve(
    d: ImageDraw.ImageDraw,
    pts: list[tuple[float, float]],
    radii: list[float],
    col: tuple[int, int, int, int],
) -> None:
    """Draw a smooth organic tapered limb/body stroke with zero straight-box corners."""
    steps = 22
    for idx in range(len(pts) - 1):
        x0, y0 = pts[idx]
        x1, y1 = pts[idx + 1]
        r0 = radii[idx]
        r1 = radii[idx + 1]
        for s in range(steps + 1):
            t = s / float(steps)
            cx = x0 + (x1 - x0) * t
            cy = y0 + (y1 - y0) * t
            r = r0 + (r1 - r0) * t
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)


def _draw_quadruped_fox_pixelart(pose: str = "idle") -> Image.Image:
    """Draw 96x68 pixel-art Kyuubi facing RIGHT (+X) referencing nn_fox_small_idle proportions,
    with ground paws on y=64, then upscale 2x NEAREST -> 192x136."""
    w, h = 96, 68
    base = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(base, "RGBA")

    # Palette matching small fox dark-crimson-fur identity shifted darker for final-boss black fur
    fur_far = (11, 6, 15, 255)
    fur_black = (17, 10, 23, 255)
    fur_mid = (31, 14, 32, 255)
    fur_ruff = (52, 20, 42, 255)
    fur_rim = (128, 28, 52, 255)
    ear_inner = (188, 26, 54, 255)
    eye_red = (255, 34, 60, 255)
    eye_core = (255, 228, 212, 255)
    mouth_red = (162, 16, 40, 255)
    fang_col = (242, 228, 228, 255)

    body_dy = 0
    head_dx = 0
    head_dy = 0
    jaw_open = 1

    if pose == "idle_breathe":
        body_dy = 1
        head_dy = 1
        jaw_open = 2
    elif pose == "mouth_charge":
        body_dy = 1
        head_dx = 3
        head_dy = 1
        jaw_open = 7
    elif pose == "mouth_fire":
        body_dy = 0
        head_dx = 4
        head_dy = 0
        jaw_open = 6
    elif pose == "paw_raise":
        # Reared back firmly onto hindquarters with headroom (y=64 ground, ears stay safely >= y=4!)
        body_dy = 2
        head_dx = -3
        head_dy = -4
        jaw_open = 4
    elif pose == "slam":
        body_dy = 5
        head_dx = 4
        head_dy = 5
        jaw_open = 4
    elif pose == "hurt":
        body_dy = -1
        head_dx = -3
        head_dy = -1
        jaw_open = 4
    elif pose == "weakened":
        body_dy = 7
        head_dx = 2
        head_dy = 8
        jaw_open = 3
    elif pose == "defeat":
        body_dy = 15
        head_dx = 5
        head_dy = 17
        jaw_open = 1

    gy = 63

    # 1) FAR LEGS (organic digitigrade curves distinctly spaced from near legs so all 4 legs clearly show!)
    if pose == "paw_raise":
        _draw_thick_curve(d, [(35, 43), (32, 53), (34, 58), (36, gy)], [4.0, 2.6, 2.1, 2.4], fur_far)
        # Far foreleg lifted forward clearly BELOW chest/jaw line
        _draw_thick_curve(d, [(59, 41), (70, 39), (80, 36)], [3.3, 2.4, 2.2], fur_far)
    elif pose == "defeat":
        _draw_thick_curve(d, [(32, 56), (20, gy)], [4.0, 2.6], fur_far)
        _draw_thick_curve(d, [(64, 56), (76, gy)], [3.8, 2.5], fur_far)
    elif pose == "weakened":
        _draw_thick_curve(d, [(34, 48), (31, 57), (33, gy)], [3.8, 2.5, 2.3], fur_far)
        _draw_thick_curve(d, [(62, 48), (66, 57), (68, gy)], [3.5, 2.3, 2.3], fur_far)
    else:
        _draw_thick_curve(d, [(35, 42 + body_dy), (32, 53 + body_dy // 2), (34, 58), (36, gy)], [4.0, 2.5, 2.0, 2.3], fur_far)
        _draw_thick_curve(d, [(62, 41 + body_dy), (65, 53 + body_dy // 2), (66, 59), (68, gy)], [3.4, 2.3, 2.0, 2.3], fur_far)

    # 2) UNIFIED QUADRUPEDAL FOX TORSO + REAR/SHOULDER CONTOURS (zero armor seams!)
    rear_y = 39 + body_dy + (4 if pose == "paw_raise" else 0)
    shld_y = 37 + body_dy + (-6 if pose == "paw_raise" else (2 if pose == "slam" else 0))
    _draw_thick_curve(
        d,
        [(26, rear_y + 2), (34, rear_y), (46, (rear_y + shld_y) * 0.5 + 1), (57, shld_y + 2), (62, shld_y + 4)],
        [7.0, 8.8, 8.5, 9.2, 7.6],
        fur_black,
    )
    # Soft layered dorsal back & muscular shoulder/chest ruff shading (no outlines!)
    _draw_thick_curve(
        d,
        [(29, rear_y - 2), (43, (rear_y + shld_y) * 0.5 - 2), (57, shld_y)],
        [4.2, 4.6, 5.2],
        fur_mid,
    )
    # Fluffy fox chest mane
    d.ellipse([52, shld_y - 2, 66, shld_y + 12], fill=fur_ruff)
    d.polygon([(56, shld_y + 9), (61, shld_y + 14), (63, shld_y + 8)], fill=fur_ruff)

    # 3) NEAR LEGS (natural curved thigh -> backward hock -> slender ankle -> rounded paw)
    if pose == "paw_raise":
        _draw_thick_curve(d, [(24, 43), (19, 53), (22, 58), (23, gy)], [4.5, 2.8, 2.3, 2.6], fur_black)
        # Near foreleg lifted clearly forward/outward in slam windup well below snout!
        _draw_thick_curve(d, [(53, 41), (63, 43), (75, 42)], [3.8, 2.8, 2.6], fur_black)
        d.ellipse([73, 39, 79, 45], fill=fur_ruff)
        d.point((78, 40), fill=eye_red)
        d.point((79, 42), fill=eye_red)
        d.point((78, 44), fill=eye_red)
    elif pose == "slam":
        _draw_thick_curve(d, [(24, 45), (18, 54), (20, 59), (21, gy)], [4.5, 2.8, 2.3, 2.6], fur_black)
        _draw_thick_curve(d, [(54, 44), (60, 54), (62, 59), (64, gy)], [4.0, 2.7, 2.3, 2.6], fur_black)
    elif pose == "defeat":
        _draw_thick_curve(d, [(24, 55), (12, 62), (9, gy)], [4.5, 2.8, 2.5], fur_black)
        _draw_thick_curve(d, [(55, 55), (67, 61), (72, gy)], [4.2, 2.7, 2.5], fur_black)
    elif pose == "weakened":
        _draw_thick_curve(d, [(25, 47), (21, 57), (22, gy)], [4.4, 2.6, 2.4], fur_black)
        _draw_thick_curve(d, [(53, 46), (55, 57), (57, gy)], [3.8, 2.4, 2.4], fur_black)
    else:
        _draw_thick_curve(d, [(24, 41 + body_dy), (20, 52 + body_dy // 2), (22, 58), (24, gy)], [4.5, 2.8, 2.3, 2.6], fur_black)
        _draw_thick_curve(d, [(53, 40 + body_dy), (53, 52 + body_dy // 2), (54, 59), (56, gy)], [4.0, 2.5, 2.2, 2.5], fur_black)

    # 4) SMALL-FOX-REFERENCED HEAD: BUSHY CHEEK RUFF, TALL EARS, SNUBBED NOSE & BIG CRIMSON EYE
    hx = 56 + head_dx
    hy = 23 + head_dy + (-4 if pose == "paw_raise" else (2 if pose == "slam" else 0))

    # Thick furred neck connecting shoulder & head naturally
    _draw_thick_curve(d, [(55, shld_y + 2), (hx + 4, hy + 11)], [6.8, 6.2], fur_black)

    # Rounded furry fox cheek tufts (matching nn_fox_small)
    d.ellipse([hx - 5, hy + 7, hx + 8, hy + 18], fill=fur_mid)
    d.polygon([(hx - 3, hy + 11), (hx - 9, hy + 14), (hx - 3, hy + 16)], fill=fur_ruff)

    # Far Pointed Fox Ear (tall triangle)
    d.polygon([(hx + 8, hy + 5), (hx + 9, max(2, hy - 11)), (hx + 16, hy + 4)], fill=fur_far)
    d.polygon([(hx + 9, hy + 4), (hx + 10, max(4, hy - 7)), (hx + 14, hy + 4)], fill=ear_inner)

    # Cranium & Upper Fox Muzzle
    d.polygon([
        (hx - 2, hy + 6),
        (hx + 6, hy + 1),
        (hx + 16, hy + 2),
        (hx + 29, hy + 8),
        (hx + 28, hy + 12),
        (hx + 9, hy + 12),
        (hx - 1, hy + 13),
    ], fill=fur_black)
    d.polygon([(hx + 4, hy + 2), (hx + 16, hy + 3), (hx + 25, hy + 8), (hx + 12, hy + 7)], fill=fur_ruff)
    # Dark wet fox nose tip
    d.ellipse([hx + 26, hy + 7, hx + 30, hy + 11], fill=(12, 4, 9, 255))

    # Open Snarling Maw & Articulated Lower Jaw
    jy = hy + 11 + jaw_open
    if jaw_open >= 3:
        d.polygon([(hx + 8, hy + 10), (hx + 25, hy + 10), (hx + 22, jy + 1), (hx + 7, jy)], fill=mouth_red)
    d.polygon([(hx + 3, hy + 11), (hx + 25, jy), (hx + 21, jy + 3), (hx + 4, jy + 4)], fill=fur_black)

    # Crisp small white canines
    d.point((hx + 14, hy + 11), fill=fang_col)
    d.point((hx + 19, hy + 11), fill=fang_col)
    d.point((hx + 23, hy + 11), fill=fang_col)
    d.point((hx + 23, hy + 12), fill=fang_col)
    if jaw_open >= 3:
        d.point((hx + 15, jy), fill=fang_col)
        d.point((hx + 21, jy), fill=fang_col)

    # Near Large Pointed Fox Ear (overlapping smoothly with glowing red inner fur)
    d.polygon([(hx - 1, hy + 6), (hx - 4, max(1, hy - 13)), (hx + 8, hy + 3)], fill=fur_black)
    d.polygon([(hx, hy + 4), (hx - 2, max(3, hy - 9)), (hx + 6, hy + 3)], fill=ear_inner)

    # Subtle crimson war-fur stripe beneath eye & cheek so vulnerable face pops sharply from dark body
    d.line([(hx + 6, hy + 10), (hx + 18, hy + 10)], fill=(158, 22, 46, 255))
    d.line([(hx + 9, hy + 3), (hx + 18, hy + 3)], fill=(158, 22, 46, 255))

    # Expressive Large Crimson Fox Eye + bright pupil glint (directly matching nn_fox_small!)
    d.polygon([
        (hx + 8, hy + 5),
        (hx + 17, hy + 4),
        (hx + 15, hy + 8),
        (hx + 9, hy + 8),
    ], fill=eye_red)
    d.rectangle([hx + 12, hy + 5, hx + 14, hy + 6], fill=eye_core)

    # Mouth Energy Charge/Fire VFX cleanly applied BEFORE rim so glow pops nicely outside jaw
    outlined = _apply_clean_outer_rim(base, fur_rim)
    od = ImageDraw.Draw(outlined, "RGBA")
    if pose == "mouth_charge":
        vx, vy = hx + 25, hy + 11 + jaw_open // 3
        od.ellipse([vx - 8, vy - 8, vx + 8, vy + 8], fill=(215, 22, 46, 150))
        od.ellipse([vx - 5, vy - 5, vx + 5, vy + 5], fill=(255, 58, 84, 235))
        od.ellipse([vx - 2, vy - 2, vx + 2, vy + 2], fill=(255, 230, 220, 255))
    elif pose == "mouth_fire":
        vx, vy = hx + 27, hy + 11 + jaw_open // 3
        od.ellipse([vx - 6, vy - 6, vx + 6, vy + 6], fill=(255, 68, 92, 225))
        od.ellipse([vx - 3, vy - 3, vx + 3, vy + 3], fill=(255, 238, 228, 255))
    elif pose == "hurt":
        d_h = Image.new("RGBA", (w, h), (255, 210, 210, 65))
        outlined = Image.alpha_composite(outlined, Image.composite(d_h, Image.new("RGBA", (w, h), (0, 0, 0, 0)), outlined.split()[3]))

    return outlined.resize((w * 2, h * 2), Image.Resampling.NEAREST)


def generate_kyuubi_fox_poses() -> None:
    poses = [
        "idle",
        "idle_breathe",
        "mouth_charge",
        "mouth_fire",
        "paw_raise",
        "slam",
        "hurt",
        "weakened",
        "defeat",
    ]
    for pose in poses:
        _draw_quadruped_fox_pixelart(pose=pose).save(SPRITES_DIR / f"nn_boss_kyuubi_{pose}.png")


def generate_bushy_fox_tail() -> None:
    """Organic wavy sinuous bushy black fox tail (68x28 pixel-art -> 136x56 NEAREST),
    matching small fox fluffy tapered fur tail scaled smoothly into a grand brush."""
    w, h = 68, 28
    base = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(base, "RGBA")

    fur_black = (17, 10, 23, 255)
    fur_mid = (36, 15, 36, 255)
    fur_ruff = (58, 21, 44, 255)
    fur_rim = (128, 28, 52, 255)

    # Graceful S-curved bushy tail (narrow root right (64, 15), full fluffy belly mid (32, 11), slender tip left (5, 13))
    tail_pts = [(64.0, 15.5), (51.0, 12.0), (35.0, 10.0), (20.0, 12.5), (7.0, 13.5)]
    tail_rad = [2.6, 5.2, 6.8, 5.4, 2.4]
    _draw_thick_curve(d, tail_pts, tail_rad, fur_black)

    # Smooth longitudinal fur streaks along S-curve (no spotted bumps!)
    _draw_thick_curve(d, [(58.0, 14.0), (42.0, 10.0), (25.0, 11.5)], [1.8, 3.0, 2.4], fur_mid)
    _draw_thick_curve(d, [(48.0, 13.5), (34.0, 12.5), (22.0, 14.0)], [1.5, 2.4, 2.0], fur_ruff)

    # Tapered crimson fox-brush flame tip
    _draw_thick_curve(d, [(18.0, 12.5), (10.5, 13.5), (5.0, 13.8)], [4.2, 2.8, 1.5], (202, 24, 48, 255))
    _draw_thick_curve(d, [(13.5, 13.0), (7.0, 13.8)], [2.2, 1.2], (255, 92, 112, 255))

    outlined = _apply_clean_outer_rim(base, fur_rim)
    outlined.resize((w * 2, h * 2), Image.Resampling.NEAREST).save(SPRITES_DIR / "nn_boss_kyuubi_tail.png")


def generate_projectiles_and_fx() -> None:
    # 1. Crimson Fireball (34x34) — primary fireball cleanly glowing with dark-crimson wake
    fw, fh = 34, 34
    fimg = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fimg, "RGBA")
    fd.ellipse([2, 2, 31, 31], fill=(165, 14, 36, 118))
    fd.ellipse([6, 6, 27, 27], fill=(238, 26, 54, 240), outline=(255, 102, 120, 255))
    fd.ellipse([11, 11, 22, 22], fill=(255, 210, 194, 255))
    fd.polygon([(25, 11), (33, 17), (25, 23), (27, 17)], fill=(255, 72, 92, 210))
    fimg.save(SPRITES_DIR / "nn_kyuubi_energy_ball.png")

    # 2. Earthbreaker Shockwave (68x52) — ground-level crimson wave
    sw, sh = 68, 52
    simg = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    sd = ImageDraw.Draw(simg, "RGBA")
    sd.polygon([
        (2, sh - 2), (14, 22), (25, 32), (35, 5), (46, 24), (56, 14), (66, sh - 2),
    ], fill=(16, 8, 20, 255), outline=(245, 38, 60, 255))
    sd.polygon([(12, sh - 2), (25, 28), (35, 12), (46, 30), (57, sh - 2)], fill=(215, 26, 48, 220))
    sd.polygon([(26, sh - 2), (35, 20), (44, sh - 2)], fill=(255, 180, 152, 245))
    simg.save(SPRITES_DIR / "nn_kyuubi_shockwave.png")

    # 3. Earthbreaker Ground Warning Fissure Strip (160x20)
    cw, ch = 160, 20
    cimg = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cimg, "RGBA")
    pts = [(6, 14), (26, 7), (46, 15), (70, 6), (94, 15), (120, 7), (144, 14), (154, 10)]
    cd.line(pts, fill=(240, 32, 54, 245), width=4)
    cd.line(pts, fill=(255, 184, 152, 255), width=1)
    for bx in [28, 70, 114]:
        cd.line([(bx, 9), (bx - 9, 2)], fill=(255, 68, 82, 230), width=2)
        cd.line([(bx, 11), (bx + 9, 18)], fill=(228, 28, 48, 230), width=2)
    cimg.save(SPRITES_DIR / "nn_kyuubi_ground_crack.png")

    # 4. Giant Final Shuriken (54x54)
    gw, gh = 54, 54
    gimg = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gimg, "RGBA")
    gc = 27
    gd.ellipse([3, 3, 50, 50], fill=(42, 215, 255, 68), outline=(128, 248, 255, 205))
    blades = [
        [(gc - 6, gc - 6), (gc, 1), (gc + 9, gc - 7), (gc + 5, gc)],
        [(gc + 6, gc - 6), (52, gc), (gc + 7, gc + 9), (gc, gc + 5)],
        [(gc + 6, gc + 6), (gc, 52), (gc - 9, gc + 7), (gc - 5, gc)],
        [(gc - 6, gc + 6), (1, gc), (gc - 7, gc - 9), (gc, gc - 5)],
    ]
    for b in blades:
        gd.polygon(b, fill=(24, 34, 56, 255), outline=(118, 248, 255, 255))
    gd.ellipse([gc - 9, gc - 9, gc + 9, gc + 9], fill=(16, 24, 42, 255), outline=(255, 76, 108, 255))
    gd.ellipse([gc - 4, gc - 4, gc + 4, gc + 4], fill=(208, 252, 255, 255))
    gimg.save(SPRITES_DIR / "nn_giant_shuriken.png")


def generate_arena_environment() -> None:
    w, h = 960, 540
    sky = Image.new("RGBA", (w, h), (7, 2, 10, 255))
    px = sky.load()
    for y in range(h):
        t = y / (h - 1)
        r = int(9 + 64 * (t ** 1.48))
        g = int(3 + 8 * (t ** 2.1))
        b = int(12 + 22 * math.sin(t * math.pi))
        for x in range(w):
            px[x, y] = (min(255, r), min(255, g), min(255, b), 255)

    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov, "RGBA")
    for y in range(300, h):
        t = (y - 300) / float(h - 300)
        d.line([(0, y), (w, y)], fill=(156, 12, 30, int(98 * t)))

    mx, my = 520, 118
    for rad, col in [
        (132, (132, 8, 28, 34)),
        (104, (186, 14, 36, 62)),
        (80, (230, 24, 48, 120)),
        (62, (248, 38, 56, 242)),
    ]:
        d.ellipse([mx - rad, my - rad, mx + rad, my + rad], fill=col)
    d.ellipse([mx - 42, my - 42, mx + 42, my + 42], fill=(16, 4, 12, 232))
    d.arc([mx - 66, my - 66, mx + 66, my + 66], 0, 360, fill=(255, 110, 96, 180), width=2)

    for i in range(95):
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
    for tx, ty, tw in [(60, 110, 88), (220, 72, 110), (430, 56, 132), (650, 84, 108), (820, 102, 96)]:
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
    for old_pose in ["nn_boss_kyuubi_run1", "nn_boss_kyuubi_run2", "nn_boss_kyuubi_crouch"]:
        for suffix in [".png", ".png.import"]:
            p = SPRITES_DIR / f"{old_pose}{suffix}"
            if p.exists():
                p.unlink()
    generate_kyuubi_fox_poses()
    generate_bushy_fox_tail()
    generate_projectiles_and_fx()
    generate_arena_environment()
    print("Generated pixel-art Small-Fox-referenced Kyuubi sprites cleanly.")


if __name__ == "__main__":
    main()
