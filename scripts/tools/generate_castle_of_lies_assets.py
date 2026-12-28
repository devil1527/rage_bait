"""Generate bespoke pixel-art assets for Retro Rage Arcade — Castle of Lies (World 1: Castle of Shadows, Stage 1)."""

import os
from PIL import Image, ImageDraw

OUT_DIR = "assets/sprites"
os.makedirs(OUT_DIR, exist_ok=True)


def save_img(name: str, img: Image.Image) -> None:
    path = os.path.join(OUT_DIR, name)
    img.save(path)


def draw_iso_stone_tile(
    variant: int = 0,
    top_base=(56, 61, 78, 255),
    top_hi=(72, 79, 100, 255),
    top_lo=(43, 47, 61, 255),
    left_wall=(34, 37, 50, 255),
    right_wall=(25, 27, 37, 255),
    bevel_top=(86, 94, 118, 255),
    rune_trim: bool = False,
    rampart_trim: bool = False,
) -> Image.Image:
    """Create a 64x60 isometric stone slab tile (diamond top center at (32, 16))."""
    w, h = 64, 60
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()

    # Exact 2:1 isometric diamond top spanning x=[0..63], y=[0..31], extruded down by 24px
    depth = 24
    cx, cy = 32.0, 16.0
    for y in range(h):
        for x in range(w):
            # Inside top diamond: |x - 31.5|/32 + |y - 15.5|/16 <= 1.0
            nx = abs(x - 31.5) / 31.8
            ny = abs(y - 15.5) / 15.8
            if y < 32 and (nx + ny) <= 1.0:
                # Subtle organic medieval flagstone ashlar variation (deterministic & shared across trap/safe tiles)
                noise_hash = ((x * 73 + y * 139 + variant * 53) ^ (x * y + variant * 17)) & 31
                if rampart_trim and (nx + ny) > 0.80:
                    col = bevel_top
                elif (x + y * 2 + variant * 7) % 19 == 0 or (abs((x - 32) - (y - 16) * 2) % 21 == 0 and noise_hash < 10):
                    col = top_lo
                elif ny < 0.25 and x < 34:
                    col = top_hi
                elif noise_hash > 24:
                    col = top_hi
                elif noise_hash < 5:
                    col = top_lo
                else:
                    col = top_base

                # Rim catchlights along north-west & north-east diamond bevel
                if y < 16 and abs(nx + ny - 0.94) < 0.08:
                    col = bevel_top

                if rune_trim and 0.34 < (nx + ny) < 0.45:
                    col = (128, 118, 168, 255)
                px[x, y] = col

    # Extruded Left & Right vertical stone faces beneath bottom diamond edges
    for x in range(w):
        if x < 32:
            bottom_edge_y = int(round(16.0 + x * 0.5))
            face_col = left_wall
        else:
            bottom_edge_y = int(round(16.0 + (63 - x) * 0.5))
            face_col = right_wall

        for dy in range(depth):
            yy = bottom_edge_y + dy
            if 0 <= yy < h:
                # Horizontal stone course seams
                if dy == 0:
                    px[x, yy] = (bevel_top[0] - 18, bevel_top[1] - 18, bevel_top[2] - 16, 255)
                elif dy == depth // 2 or ((x + (dy // 12) * 16) % 22 == 0 and dy > 1):
                    px[x, yy] = (16, 17, 24, 255)
                elif ((x * 37 + yy * 91 + variant * 11) & 15) == 0:
                    px[x, yy] = (face_col[0] + 6, face_col[1] + 6, face_col[2] + 8, 255)
                else:
                    px[x, yy] = face_col

    return img


def generate_tiles_and_architecture() -> None:
    # 1. Ordinary castle floor variants (shared invisibly between safe floor, collapsing slabs, and hidden spike pads!)
    save_img("col_tile_stone_0.png", draw_iso_stone_tile(0))
    save_img("col_tile_stone_1.png", draw_iso_stone_tile(1))

    # 2. Raised castle rampart / terrace stone (noticeably carved rim + darker weathered top so elevation pops)
    save_img(
        "col_tile_rampart.png",
        draw_iso_stone_tile(
            2,
            top_base=(66, 70, 92, 255),
            top_hi=(86, 92, 118, 255),
            top_lo=(49, 52, 70, 255),
            left_wall=(40, 42, 58, 255),
            right_wall=(28, 30, 42, 255),
            bevel_top=(112, 120, 148, 255),
            rampart_trim=True,
        ),
    )

    # 3. Inner Sanctum exit floor slab (subtle silver-violet carved stone near exit threshold)
    save_img(
        "col_tile_sanctum.png",
        draw_iso_stone_tile(
            3,
            top_base=(62, 60, 86, 255),
            top_hi=(84, 82, 114, 255),
            top_lo=(46, 44, 66, 255),
            bevel_top=(132, 124, 174, 255),
            rune_trim=True,
        ),
    )

    # 4. Solid Castle Wall Block (64x104, diamond cap at top + tall masonry courses below)
    wall = Image.new("RGBA", (64, 104), (0, 0, 0, 0))
    wpx = wall.load()
    cap_top = (68, 73, 94, 255)
    cap_hi = (92, 99, 126, 255)
    w_left = (42, 46, 62, 255)
    w_right = (29, 32, 44, 255)
    mortar = (18, 20, 28, 255)
    for y in range(32):
        for x in range(64):
            nx = abs(x - 31.5) / 31.8
            ny = abs(y - 15.5) / 15.8
            if nx + ny <= 1.0:
                if ny < 0.35 or abs(nx + ny - 0.94) < 0.08:
                    wpx[x, y] = cap_hi
                else:
                    wpx[x, y] = cap_top
    for x in range(64):
        top_y = int(round(16.0 + x * 0.5)) if x < 32 else int(round(16.0 + (63 - x) * 0.5))
        base_col = w_left if x < 32 else w_right
        for dy in range(68):
            yy = top_y + dy
            if yy >= 104:
                continue
            row = dy // 14
            if dy < 3:
                wpx[x, yy] = (96, 103, 130, 255) if x < 32 else (72, 78, 100, 255)
            elif dy % 14 == 0 or ((x + row * 11) % 18 == 0):
                wpx[x, yy] = mortar
            elif ((x * 29 + yy * 47) & 31) < 3:
                wpx[x, yy] = (base_col[0] - 5, base_col[1] - 5, base_col[2] - 6, 255)
            else:
                wpx[x, yy] = base_col
    save_img("col_wall_block.png", wall)

    # 5. Gothic Fluted Stone Pillar (56x116, foot at (28, 98))
    pillar = Image.new("RGBA", (56, 116), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pillar)
    # Base plinth
    pd.polygon([(12, 94), (28, 86), (44, 94), (28, 102)], fill=(78, 84, 108, 255))
    pd.polygon([(12, 94), (28, 102), (28, 111), (12, 103)], fill=(44, 48, 64, 255))
    pd.polygon([(28, 102), (44, 94), (44, 103), (28, 111)], fill=(28, 31, 44, 255))
    # Fluted octagonal shaft
    pd.rectangle([18, 24, 27, 94], fill=(64, 70, 90, 255))
    pd.rectangle([28, 24, 37, 94], fill=(42, 46, 62, 255))
    for fx in [21, 25, 31, 35]:
        pd.line([(fx, 26), (fx, 92)], fill=(24, 26, 36, 255), width=1)
    for ry in [42, 62, 82]:
        pd.line([(18, ry), (37, ry)], fill=(24, 26, 36, 255), width=1)
    # Capital crown
    pd.polygon([(10, 18), (28, 10), (46, 18), (28, 26)], fill=(96, 104, 132, 255))
    pd.polygon([(10, 18), (28, 26), (28, 32), (10, 24)], fill=(54, 59, 80, 255))
    pd.polygon([(28, 26), (46, 18), (46, 24), (28, 32)], fill=(34, 37, 52, 255))
    save_img("col_pillar.png", pillar)

    # 6. Entrance Gatehouse Archway (144x154)
    arch = Image.new("RGBA", (144, 154), (0, 0, 0, 0))
    ad = ImageDraw.Draw(arch)
    # Stone spandrel masonry framing pointed gothic arch (zero hollow gaps)
    ad.rectangle([16, 18, 128, 144], fill=(40, 44, 60, 255))
    ad.polygon([(44, 144), (44, 66), (72, 34), (100, 66), (100, 144)], fill=(0, 0, 0, 0))
    # Stone facade brick details + left catchlight
    ad.rectangle([16, 20, 42, 144], fill=(56, 61, 82, 255))
    ad.rectangle([102, 20, 128, 144], fill=(32, 35, 50, 255))
    ad.rectangle([12, 14, 132, 44], fill=(48, 52, 70, 255))
    for sy in range(28, 144, 16):
        ad.line([(16, sy), (42, sy)], fill=(20, 22, 32, 255), width=1)
        ad.line([(102, sy), (128, sy)], fill=(20, 22, 32, 255), width=1)
    for bx in [14, 38, 62, 86, 110]:
        ad.rectangle([bx, 4, bx + 16, 16], fill=(64, 70, 94, 255))
    # Pointed voussoir arch stones
    ad.line([(44, 66), (72, 34), (100, 66)], fill=(92, 98, 126, 255), width=3)
    # Raised rusted iron portcullis bars inside top opening
    for gx in range(50, 96, 9):
        ad.line([(gx, 52), (gx, 76)], fill=(34, 30, 38, 255), width=2)
        ad.polygon([(gx - 2, 76), (gx + 2, 76), (gx, 82)], fill=(70, 66, 78, 255))
    ad.line([(44, 60), (100, 60)], fill=(46, 42, 52, 255), width=2)
    ad.line([(44, 70), (100, 70)], fill=(46, 42, 52, 255), width=2)
    save_img("col_gatehouse_arch.png", arch)

    # 7. Forgotten Sanctum Stage Exit Gate (136x152) - warm golden/violet beacon beyond heavy open gothic arch
    exit_img = Image.new("RGBA", (136, 152), (0, 0, 0, 0))
    ed = ImageDraw.Draw(exit_img)
    # Solid gothic stone gatehouse surround (zero transparent cutouts between lintel and arch!)
    ed.rectangle([16, 16, 120, 142], fill=(44, 48, 66, 255))
    ed.rectangle([16, 20, 42, 142], fill=(64, 69, 94, 255))
    ed.rectangle([94, 20, 120, 142], fill=(36, 39, 56, 255))
    ed.rectangle([12, 14, 124, 36], fill=(58, 63, 86, 255))
    for bx in [16, 40, 62, 84, 106]:
        ed.rectangle([bx, 5, bx + 14, 15], fill=(78, 84, 112, 255))
    for sy in range(36, 140, 16):
        ed.line([(16, sy), (42, sy)], fill=(22, 24, 34, 255), width=1)
        ad_x = 94
        ed.line([(ad_x, sy), (120, sy)], fill=(22, 24, 34, 255), width=1)
    # Carved pointed arch trim & warm golden-amber sanctum doorway glow inside arch
    ed.polygon([(44, 140), (44, 56), (68, 34), (92, 56), (92, 140)], fill=(54, 36, 62, 245))
    ed.polygon([(48, 140), (48, 59), (68, 40), (88, 59), (88, 140)], fill=(196, 142, 64, 225))
    ed.polygon([(54, 140), (54, 66), (68, 48), (82, 66), (82, 140)], fill=(250, 214, 126, 240))
    ed.line([(42, 56), (68, 32), (94, 56)], fill=(104, 112, 144, 255), width=3)
    # Open heavy oak & iron-studded door leaves pinned back cleanly along arch jambs
    ed.rectangle([37, 56, 45, 140], fill=(64, 42, 28, 255))
    ed.rectangle([91, 56, 99, 140], fill=(52, 34, 22, 255))
    for iy in [72, 98, 124]:
        ed.rectangle([38, iy, 44, iy + 3], fill=(120, 126, 146, 255))
        ed.rectangle([92, iy, 98, iy + 3], fill=(120, 126, 146, 255))
    # Threshold isometric stone step
    ed.polygon([(34, 140), (68, 127), (102, 140), (68, 151)], fill=(224, 178, 96, 240))
    save_img("col_sanctum_exit_gate.png", exit_img)

    # 8. Wrought-iron Torch Sconce (24x44)
    torch = Image.new("RGBA", (24, 44), (0, 0, 0, 0))
    td = ImageDraw.Draw(torch)
    td.rectangle([10, 20, 14, 38], fill=(38, 34, 44, 255))
    td.rectangle([7, 16, 17, 22], fill=(58, 52, 66, 255))
    td.polygon([(12, 3), (7, 14), (17, 14)], fill=(238, 118, 38, 255))
    td.polygon([(12, 6), (9, 15), (15, 15)], fill=(255, 204, 88, 255))
    save_img("col_torch_sconce.png", torch)

    # 9. Tattered Gothic Castle Banner (32x68)
    banner = Image.new("RGBA", (32, 68), (0, 0, 0, 0))
    bd = ImageDraw.Draw(banner)
    bd.rectangle([3, 4, 29, 8], fill=(92, 80, 62, 255))
    bd.polygon([(6, 8), (26, 8), (26, 58), (20, 48), (16, 64), (11, 50), (6, 60)], fill=(64, 24, 46, 255))
    bd.line([(16, 14), (16, 46)], fill=(154, 134, 96, 220), width=2)
    bd.line([(11, 22), (21, 22)], fill=(154, 134, 96, 220), width=2)
    save_img("col_banner_tattered.png", banner)

    # 10. Emerged Sudden Steel Spikes (64x54, diamond base aligned cleanly onto (32, 34))
    spikes = Image.new("RGBA", (64, 54), (0, 0, 0, 0))
    sd = ImageDraw.Draw(spikes)
    # Dark fracture shadow right beneath emerging blades
    sd.polygon([(14, 34), (32, 25), (50, 34), (32, 43)], fill=(12, 12, 18, 240))
    spike_tips = [(22, 32, 10), (32, 28, 4), (42, 32, 10), (27, 38, 14), (37, 38, 14)]
    for sx, base_y, top_y in spike_tips:
        sd.polygon([(sx - 4, base_y), (sx, top_y), (sx + 1, base_y)], fill=(176, 188, 212, 255))
        sd.polygon([(sx, top_y), (sx + 4, base_y), (sx + 1, base_y)], fill=(94, 102, 124, 255))
        sd.point((sx, top_y), fill=(242, 248, 255, 255))
        # Dark crimson glaze only on sharp tip once emerged
        sd.point((sx, top_y + 1), fill=(184, 52, 68, 235))
    save_img("col_spikes_emerged.png", spikes)


def _draw_shadow_base(pose: str) -> Image.Image:
    """Draw a distinct 48x64 hooded cloaked survivor silhouette ('The Shadow') — NO ninja motifs."""
    img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    cloak_dark = (22, 23, 36, 255)
    cloak_mid = (36, 39, 58, 255)
    rim_light = (138, 152, 198, 255)
    violet_glow = (144, 124, 224, 245)
    eye_col = (222, 234, 255, 255)
    clasp_col = (192, 206, 236, 255)
    boot_col = (44, 48, 68, 255)

    bob_y = 0
    stride_l = 0
    stride_r = 0
    cape_flare = 0
    lean_x = 0

    if pose == "idle":
        bob_y = 0
    elif pose == "run_1":
        bob_y = -1
        stride_l, stride_r = -4, 5
        cape_flare = -4
        lean_x = 2
    elif pose == "run_2":
        bob_y = 1
        stride_l, stride_r = 2, -2
        cape_flare = -3
        lean_x = 2
    elif pose == "run_3":
        bob_y = -1
        stride_l, stride_r = 5, -4
        cape_flare = -5
        lean_x = 2
    elif pose == "run_4":
        bob_y = 1
        stride_l, stride_r = -2, 2
        cape_flare = -3
        lean_x = 2
    elif pose == "jump":
        bob_y = -4
        stride_l, stride_r = -2, 3
        cape_flare = -2
        lean_x = 1
    elif pose == "double_jump":
        bob_y = -5
        cape_flare = 6
        lean_x = 0
    elif pose == "fall":
        bob_y = -2
        stride_l, stride_r = -3, 3
        cape_flare = 8
    elif pose == "death":
        # Collapsing hollow shroud with rising smoke wisps
        d.polygon([(12, 46), (22, 40), (35, 45), (38, 54), (10, 54)], fill=cloak_dark)
        d.line([(13, 45), (22, 40), (35, 45)], fill=rim_light, width=1)
        for wx, wy, r in [(18, 30, 3), (26, 22, 4), (31, 32, 3), (22, 13, 2)]:
            d.ellipse([wx - r, wy - r, wx + r, wy + r], fill=(104, 96, 152, 170))
        return img

    # Feet / Boots / Greaves connected continuously up under cloak hem (zero detached leg gap)
    if pose not in ("jump", "double_jump", "fall"):
        d.rectangle([18 + stride_l, 38 + bob_y, 22 + stride_l, 54], fill=boot_col)
        d.rectangle([25 + stride_r, 38 + bob_y, 29 + stride_r, 54], fill=boot_col)
        d.line([(18 + stride_l, 54), (23 + stride_l, 54)], fill=rim_light, width=1)
        d.line([(25 + stride_r, 54), (30 + stride_r, 54)], fill=rim_light, width=1)
    elif pose == "jump":
        d.polygon([(19, 38 + bob_y), (23, 38 + bob_y), (20, 51 + bob_y), (17, 50 + bob_y)], fill=boot_col)
        d.polygon([(25, 38 + bob_y), (29, 38 + bob_y), (30, 49 + bob_y), (26, 49 + bob_y)], fill=boot_col)
    elif pose == "fall":
        d.line([(20, 39), (18, 52)], fill=boot_col, width=3)
        d.line([(27, 39), (30, 52)], fill=boot_col, width=3)

    # Flowing tattered Shadow Cloak body
    y_top = 18 + bob_y
    if pose == "double_jump":
        # Distinct Double Jump: spectral arcane cloak wings + glowing silver-violet vortex ring
        d.arc([8, 40, 40, 54], 0, 360, fill=violet_glow, width=2)
        d.arc([12, 43, 36, 51], 0, 360, fill=rim_light, width=1)
        d.polygon(
            [
                (23, y_top),
                (38, y_top + 6),
                (42, y_top + 22),
                (33, y_top + 19),
                (26, y_top + 26),
                (22, y_top + 20),
                (14, y_top + 26),
                (12, y_top + 18),
                (6, y_top + 20),
                (11, y_top + 6),
            ],
            fill=cloak_dark,
        )
        d.line([(6, y_top + 20), (11, y_top + 6), (23, y_top), (38, y_top + 6), (42, y_top + 22)], fill=violet_glow, width=1)
    elif pose == "fall":
        d.polygon(
            [(22, y_top), (34, y_top + 4), (40, y_top + 17), (32, y_top + 26), (24, y_top + 22), (16, y_top + 26), (8, y_top + 16), (13, y_top + 4)],
            fill=cloak_dark,
        )
        d.line([(8, y_top + 16), (13, y_top + 4), (22, y_top), (34, y_top + 4), (40, y_top + 17)], fill=rim_light, width=1)
    else:
        tail_dx = -4 if cape_flare < 0 else -1
        d.polygon(
            [
                (22 + lean_x, y_top),
                (30 + lean_x, y_top + 4),
                (32 + lean_x, y_top + 23),
                (27 + lean_x, y_top + 26),
                (21, y_top + 23),
                (14 + tail_dx, y_top + 27),
                (11 + tail_dx, y_top + 18),
                (16 + lean_x, y_top + 4),
            ],
            fill=cloak_dark,
        )
        d.polygon([(21 + lean_x, y_top + 2), (29 + lean_x, y_top + 5), (29 + lean_x, y_top + 18), (20, y_top + 17)], fill=cloak_mid)
        # Rim highlights separating dark cloak from medieval stone background
        d.line([(16 + lean_x, y_top + 4), (11 + tail_dx, y_top + 18)], fill=rim_light, width=1)
        d.line([(29 + lean_x, y_top + 5), (32 + lean_x, y_top + 23)], fill=(96, 108, 148, 255), width=1)

    # Silver cloak clasp near collar
    d.rectangle([22 + lean_x, y_top + 3, 25 + lean_x, y_top + 6], fill=clasp_col)

    # Tall pointed Medieval Cowl Hood (unmistakably NOT a ninja head)
    hx = 23 + lean_x
    hy = 8 + bob_y
    hood_poly = [(hx - 7, hy + 11), (hx - 4, hy + 1), (hx + 2, hy - 3), (hx + 7, hy + 4), (hx + 6, hy + 11)]
    d.polygon(hood_poly, fill=cloak_dark)
    d.polygon([(hx - 3, hy + 2), (hx + 1, hy - 2), (hx + 5, hy + 4), (hx + 4, hy + 10), (hx - 2, hy + 10)], fill=cloak_mid)
    # Spectral moonlight rim along hood silhouette + subtle glowing eyes under cowl
    d.line([(hx - 7, hy + 11), (hx - 4, hy + 1), (hx + 2, hy - 3), (hx + 7, hy + 4)], fill=rim_light, width=1)
    d.rectangle([hx - 2, hy + 5, hx + 4, hy + 9], fill=(8, 8, 14, 255))
    d.point((hx, hy + 7), fill=eye_col)
    d.point((hx + 3, hy + 7), fill=eye_col)

    return img


def generate_shadow_and_hud_assets() -> None:
    for p in ["idle", "run_1", "run_2", "run_3", "run_4", "jump", "double_jump", "fall", "death"]:
        save_img(f"col_shadow_{p}.png", _draw_shadow_base(p))

    # Crisp ground contact shadow ellipse for isometric height awareness
    blob = Image.new("RGBA", (36, 18), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blob)
    bd.ellipse([4, 3, 32, 15], fill=(8, 8, 14, 150))
    bd.ellipse([8, 5, 28, 13], fill=(4, 4, 9, 195))
    save_img("col_shadow_ground_blob.png", blob)

    # Touch UI: Shield button (normal & pressed)
    for pressed in [False, True]:
        btn = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(btn)
        ring = (176, 158, 255, 255) if pressed else (126, 114, 196, 235)
        fill_bg = (58, 48, 96, 230) if pressed else (26, 24, 44, 200)
        d.ellipse([4, 4, 60, 60], fill=fill_bg, outline=ring, width=3)
        # Heater shield crest
        s_col = (224, 232, 255, 255) if pressed else (188, 198, 236, 245)
        d.polygon([(20, 18), (44, 18), (44, 34), (32, 49), (20, 34)], fill=(54, 52, 88, 255), outline=s_col, width=2)
        d.line([(32, 21), (32, 45)], fill=s_col, width=2)
        d.line([(23, 29), (41, 29)], fill=s_col, width=2)
        save_img("col_btn_shield_pressed.png" if pressed else "col_btn_shield.png", btn)

    # Touch UI: Jump button (normal & pressed)
    for pressed in [False, True]:
        btn = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(btn)
        ring = (242, 212, 134, 255) if pressed else (186, 162, 108, 235)
        fill_bg = (74, 58, 36, 230) if pressed else (32, 28, 34, 200)
        d.ellipse([4, 4, 60, 60], fill=fill_bg, outline=ring, width=3)
        chev = (255, 236, 172, 255) if pressed else (228, 204, 144, 245)
        d.polygon([(32, 16), (46, 30), (40, 30), (40, 44), (24, 44), (24, 30), (18, 30)], fill=chev)
        save_img("col_btn_jump_pressed.png" if pressed else "col_btn_jump.png", btn)

    # Gothic 8-way compass D-Pad base (136x136)
    dpad = Image.new("RGBA", (136, 136), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dpad)
    dd.ellipse([4, 4, 132, 132], fill=(18, 18, 30, 175), outline=(104, 108, 148, 215), width=2)
    dd.ellipse([46, 46, 90, 90], fill=(32, 34, 52, 210), outline=(136, 140, 182, 190), width=1)
    # Cardinal arrow triangles (N, S, W, E)
    dd.polygon([(68, 12), (56, 30), (80, 30)], fill=(176, 184, 224, 225))
    dd.polygon([(68, 124), (56, 106), (80, 106)], fill=(176, 184, 224, 225))
    dd.polygon([(12, 68), (30, 56), (30, 80)], fill=(176, 184, 224, 225))
    dd.polygon([(124, 68), (106, 56), (106, 80)], fill=(176, 184, 224, 225))
    # Diagonal isometric direction pips
    for dx, dy in [(-1, -1), (1, -1), (-1, 1), (1, 1)]:
        cx, cy = 68 + int(dx * 34), 68 + int(dy * 34)
        dd.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=(134, 138, 178, 180))
    save_img("col_dpad_base.png", dpad)


if __name__ == "__main__":
    generate_tiles_and_architecture()
    generate_shadow_and_hud_assets()
    print("Generated all Castle of Lies Stage 1 assets successfully.")
