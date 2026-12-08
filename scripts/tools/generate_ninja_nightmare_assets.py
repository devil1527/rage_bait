"""Asset generator for Ninja Nightmare - World 1: Moonlit Rooftops.
Generates crisp retro pixel-art sprites for the player shinobi (consistent across
all animation states), shuriken-only enemy clans, Japanese night rooftop architecture,
multi-depth skyline layers, warm lanterns & subtle crimson banner accents, checkpoints,
torii extraction gates, and touch controls.
"""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("assets/sprites")
SPRITES_DIR.mkdir(parents=True, exist_ok=True)


def create_touch_buttons() -> None:
	# 1. Shuriken Throw Button (64x64) - Silver/Cyan arcade ring
	for pressed in (False, True):
		img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
		d = ImageDraw.Draw(img)
		inset = 4 if pressed else 2
		ring_fill = (20, 62, 85, 250) if pressed else (12, 26, 44, 232)
		inner_fill = (30, 92, 124, 255) if pressed else (20, 44, 72, 240)
		ring_col = (145, 248, 255, 255) if pressed else (60, 215, 255, 255)
		d.ellipse([inset, inset, 63 - inset, 63 - inset], fill=ring_fill, outline=ring_col, width=3)
		d.ellipse([inset + 4, inset + 4, 59 - inset, 59 - inset], fill=inner_fill, outline=(120, 235, 255, 210), width=2)

		cx, cy = 32, 32
		star_col = (240, 252, 255, 255) if pressed else (205, 238, 255, 255)
		edge_col = (70, 195, 240, 255)
		pts = [
			(cx, cy - 16), (cx + 5, cy - 5),
			(cx + 16, cy), (cx + 5, cy + 5),
			(cx, cy + 16), (cx - 5, cy + 5),
			(cx - 16, cy), (cx - 5, cy - 5),
		]
		d.polygon(pts, fill=star_col, outline=edge_col)
		d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(16, 30, 48, 255), outline=(140, 240, 255, 255))
		suffix = "_pressed" if pressed else ""
		img.save(SPRITES_DIR / f"btn_nn_shuriken{suffix}.png")

	# 2. Shadow Burst Special Button (64x64) - Reserved for future dragon encounters
	for pressed in (False, True):
		img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
		d = ImageDraw.Draw(img)
		inset = 4 if pressed else 2
		ring_fill = (76, 30, 112, 252) if pressed else (34, 16, 58, 232)
		inner_fill = (108, 42, 152, 255) if pressed else (54, 24, 92, 240)
		ring_col = (225, 160, 255, 255) if pressed else (188, 96, 255, 255)
		d.ellipse([inset, inset, 63 - inset, 63 - inset], fill=ring_fill, outline=ring_col, width=3)
		d.ellipse([inset + 4, inset + 4, 59 - inset, 59 - inset], fill=inner_fill, outline=(120, 230, 255, 210), width=2)
		d.polygon([(18, 17), (35, 21), (45, 32), (35, 43), (18, 47), (30, 32)], fill=(196, 128, 255, 255), outline=(240, 248, 255, 255))
		d.polygon([(26, 21), (37, 26), (43, 32), (37, 38), (26, 43), (33, 32)], fill=(110, 242, 255, 255))
		d.line([(16, 32), (24, 32)], fill=(160, 245, 255, 255), width=2)
		suffix = "_pressed" if pressed else ""
		img.save(SPRITES_DIR / f"btn_nn_shadow_burst{suffix}.png")


def _draw_ninja_base(
	scarf_dy: int = 0,
	stride: int = 0,
	pose: str = "idle",
) -> Image.Image:
	"""Consistent 28x34 midnight shinobi across idle, run, jump, double_jump, throw, and land."""
	img = Image.new("RGBA", (28, 34), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	body_dark = (22, 26, 44, 255)
	body_mid = (36, 44, 74, 255)
	outline = (10, 12, 22, 255)
	trim_cyan = (68, 224, 255, 255)
	scarf_col = (235, 48, 86, 255)
	scarf_hi = (255, 108, 134, 255)
	skin = (232, 186, 152, 255)

	# Vertical body shift for crouch/land/double-jump compactness
	by = 0
	if pose == "land":
		by = 3
	elif pose == "jump":
		by = -1

	# Decorative sheathed back scabbard (consistent costume identity)
	d.line([(6, 8 + by), (18, 22 + by)], fill=(28, 30, 38, 255), width=3)
	d.line([(5, 7 + by), (8, 10 + by)], fill=(224, 188, 84, 255), width=2)

	# Trailing crimson headband scarf (coherent silhouette & physics motion)
	if pose == "double_jump":
		# Tucked somersault spin aura & spiraling scarf arc
		d.arc([3, 3, 24, 28], start=130, end=330, fill=(92, 232, 255, 225), width=2)
		d.line([(9, 7), (2, 14)], fill=scarf_col, width=2)
		d.line([(8, 9), (1, 18)], fill=scarf_hi, width=2)
	elif pose == "throw":
		d.line([(10, 7 + by), (1, 6 + by)], fill=scarf_col, width=2)
		d.line([(9, 9 + by), (2, 9 + by)], fill=scarf_hi, width=2)
	else:
		d.line([(10, 7 + by), (4, 8 + scarf_dy + by)], fill=scarf_col, width=2)
		d.line([(9, 9 + by), (2, 11 + scarf_dy + by)], fill=scarf_hi, width=2)

	# Head + cowl (forward lean on run/throw)
	hx = 1 if (stride in (1, 2) or pose == "throw") else 0
	d.rectangle([10 + hx, 3 + by, 19 + hx, 12 + by], fill=body_dark, outline=outline)
	d.rectangle([10 + hx, 5 + by, 19 + hx, 7 + by], fill=scarf_col)
	# Crisp visor eye slit + cyan shinobi gleam
	d.rectangle([13 + hx, 8 + by, 18 + hx, 10 + by], fill=skin)
	d.point((16 + hx, 9 + by), fill=trim_cyan)
	d.point((17 + hx, 9 + by), fill=(220, 252, 255, 255))

	# Shinobi torso + diagonal trim + crimson waist obi
	tx = 1 if pose == "throw" else 0
	d.rectangle([10 + tx, 13 + by, 18 + tx, 22 + by], fill=body_mid, outline=outline)
	d.line([(11 + tx, 14 + by), (17 + tx, 20 + by)], fill=trim_cyan, width=1)
	d.rectangle([10 + tx, 20 + by, 18 + tx, 22 + by], fill=scarf_col)

	# Arm & throw pose
	if pose == "throw":
		# Distinct horizontal extended shuriken release pose + cyan release streak
		d.rectangle([6, 14 + by, 11, 17 + by], fill=body_dark)  # back balance arm
		d.rectangle([16, 13 + by, 25, 16 + by], fill=body_mid, outline=outline)
		d.rectangle([23, 13 + by, 26, 16 + by], fill=skin)
		d.line([(20, 12 + by), (27, 12 + by)], fill=(180, 248, 255, 255), width=1)
	elif pose == "double_jump":
		# Raised spinning guard arm
		d.rectangle([15, 12, 21, 15], fill=body_dark)
		d.rectangle([20, 11, 22, 13], fill=skin)
	elif pose == "land":
		# Low brace arms
		d.rectangle([15, 15 + by, 21, 18 + by], fill=body_dark)
		d.rectangle([19, 16 + by, 21, 18 + by], fill=skin)
	else:
		d.rectangle([15, 14 + by, 22, 17 + by], fill=body_dark)
		d.rectangle([20, 15 + by, 22, 17 + by], fill=skin)

	# Legs
	if pose == "double_jump":
		# Crisp mid-air tucked vault/kick pose distinct from standard jump
		d.rectangle([9, 21, 14, 26], fill=body_dark, outline=outline)
		d.rectangle([15, 19, 23, 24], fill=body_mid, outline=outline)
		d.rectangle([21, 20, 24, 23], fill=trim_cyan)
		d.line([(7, 25), (15, 29)], fill=(110, 240, 255, 220), width=2)
	elif pose == "jump":
		d.rectangle([9, 22, 13, 27], fill=body_dark)
		d.rectangle([15, 21, 20, 26], fill=body_mid)
		d.rectangle([8, 27, 13, 29], fill=trim_cyan)
		d.rectangle([16, 26, 21, 28], fill=trim_cyan)
	elif pose == "land":
		# Bent squat knees landing directly at footline y=33
		d.rectangle([8, 25, 13, 30], fill=body_dark)
		d.rectangle([15, 25, 20, 30], fill=body_mid)
		d.rectangle([7, 30, 13, 33], fill=(16, 18, 30, 255))
		d.rectangle([15, 30, 21, 33], fill=(16, 18, 30, 255))
		d.point((9, 31), fill=trim_cyan)
		d.point((18, 31), fill=trim_cyan)
	elif stride == 1:
		d.rectangle([7, 23, 11, 30], fill=body_dark)
		d.rectangle([16, 23, 20, 29], fill=body_mid)
		d.rectangle([6, 30, 11, 33], fill=(16, 18, 30, 255))
		d.rectangle([16, 29, 21, 32], fill=trim_cyan)
	elif stride == 2:
		d.rectangle([11, 23, 15, 30], fill=body_mid)
		d.rectangle([14, 23, 18, 31], fill=body_dark)
		d.rectangle([10, 30, 14, 33], fill=trim_cyan)
		d.rectangle([14, 31, 19, 33], fill=(16, 18, 30, 255))
	elif pose == "throw":
		# Grounded planted brace stance for throwing
		d.rectangle([8, 23, 12, 30], fill=body_dark)
		d.rectangle([16, 23, 20, 30], fill=body_mid)
		d.rectangle([7, 30, 12, 33], fill=(16, 18, 30, 255))
		d.rectangle([16, 30, 21, 33], fill=trim_cyan)
	else:
		d.rectangle([10, 23, 13, 30], fill=body_dark)
		d.rectangle([15, 23, 18, 30], fill=body_mid)
		d.rectangle([9, 30, 13, 33], fill=(16, 18, 30, 255))
		d.rectangle([15, 30, 20, 33], fill=(16, 18, 30, 255))
		d.point((10, 31), fill=trim_cyan)
		d.point((16, 31), fill=trim_cyan)

	return img


def create_ninja_player() -> None:
	_draw_ninja_base(scarf_dy=0, stride=0, pose="idle").save(SPRITES_DIR / "nn_ninja_idle.png")
	_draw_ninja_base(scarf_dy=-1, stride=1, pose="run").save(SPRITES_DIR / "nn_ninja_run_1.png")
	_draw_ninja_base(scarf_dy=1, stride=2, pose="run").save(SPRITES_DIR / "nn_ninja_run_2.png")
	_draw_ninja_base(scarf_dy=-2, stride=0, pose="jump").save(SPRITES_DIR / "nn_ninja_jump.png")
	_draw_ninja_base(scarf_dy=-2, stride=0, pose="double_jump").save(SPRITES_DIR / "nn_ninja_double_jump.png")
	_draw_ninja_base(scarf_dy=0, stride=0, pose="throw").save(SPRITES_DIR / "nn_ninja_throw.png")
	_draw_ninja_base(scarf_dy=1, stride=0, pose="land").save(SPRITES_DIR / "nn_ninja_land.png")


def create_projectiles() -> None:
	# 1. Player Shuriken (14x14)
	img = Image.new("RGBA", (14, 14), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	d.polygon([(7, 0), (9, 5), (13, 7), (9, 9), (7, 13), (5, 9), (0, 7), (5, 5)], fill=(210, 240, 255, 255), outline=(45, 165, 225, 255))
	d.rectangle([6, 6, 7, 7], fill=(20, 35, 56, 255))
	img.save(SPRITES_DIR / "nn_shuriken.png")

	# 2. Player Shadow Burst (36x24) - Reserved projectile asset
	sb = Image.new("RGBA", (36, 24), (0, 0, 0, 0))
	ds = ImageDraw.Draw(sb)
	ds.polygon([(2, 2), (24, 5), (35, 12), (24, 19), (2, 22), (14, 12)], fill=(158, 72, 255, 215), outline=(228, 178, 255, 255))
	ds.polygon([(12, 5), (26, 8), (33, 12), (26, 16), (12, 19), (20, 12)], fill=(96, 240, 255, 245))
	ds.polygon([(21, 9), (32, 12), (21, 15)], fill=(242, 252, 255, 255))
	sb.save(SPRITES_DIR / "nn_shadow_burst.png")

	# 3. Enemy Crimson Shuriken (14x14) - High-visibility glowing crimson-gold throwing star
	es = Image.new("RGBA", (14, 14), (0, 0, 0, 0))
	de = ImageDraw.Draw(es)
	de.polygon([(7, 0), (9, 4), (13, 7), (9, 9), (7, 13), (4, 9), (0, 7), (4, 4)], fill=(255, 84, 72, 255), outline=(48, 8, 16, 255))
	de.polygon([(7, 3), (8, 6), (10, 7), (8, 8), (7, 10), (5, 8), (3, 7), (5, 6)], fill=(255, 186, 98, 255))
	de.rectangle([6, 6, 7, 7], fill=(255, 246, 195, 255))
	es.save(SPRITES_DIR / "nn_enemy_shuriken.png")


def _draw_enemy_clan(
	main_col,
	trim_col,
	eye_col,
	stride: int = 0,
	windup: bool = False,
	jump_pose: bool = False,
	has_kasa_hat: bool = False,
) -> Image.Image:
	"""Shuriken-wielding enemy shinobi (ZERO swords or melee blades)."""
	img = Image.new("RGBA", (28, 34), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (14, 8, 14, 255)

	# Head / optional bamboo kasa hat for Gable Thrower archetype
	if has_kasa_hat:
		d.polygon([(4, 6), (14, 1), (24, 6), (22, 8), (6, 8)], fill=(48, 36, 70, 255), outline=outline)
		d.line([(6, 6), (22, 6)], fill=trim_col, width=1)
	d.rectangle([10, 5, 19, 12], fill=main_col, outline=outline)
	d.rectangle([10, 6, 19, 7], fill=trim_col)
	d.rectangle([14, 8, 18, 10], fill=(24, 16, 20, 255))
	d.point((16, 9), fill=eye_col)
	d.point((17, 9), fill=eye_col)

	# Flowing short clan scarf (zero katana/blade)
	d.line([(9, 7), (4, 9 if stride != 1 else 7)], fill=trim_col, width=2)

	# Armored shinobi torso
	d.rectangle([9, 13, 19, 22], fill=main_col, outline=outline)
	d.rectangle([9, 19, 19, 21], fill=trim_col)

	# Hands: ONLY shuriken / clenched throwing hand (never a sword blade)
	if windup:
		# Raised throwing hand holding glowing crimson star
		d.rectangle([15, 9, 21, 13], fill=main_col, outline=outline)
		d.ellipse([20, 6, 26, 12], fill=(255, 126, 78, 255), outline=(255, 224, 150, 255))
		d.point((23, 9), fill=(255, 250, 220, 255))
	else:
		# Guard hand poised near chest with small concealed shuriken glint (no extended bar/blade)
		d.rectangle([16, 14, 21, 17], fill=main_col, outline=outline)
		d.rectangle([19, 15, 21, 16], fill=trim_col)

	if jump_pose:
		d.rectangle([8, 23, 13, 28], fill=main_col, outline=outline)
		d.rectangle([15, 22, 20, 27], fill=main_col, outline=outline)
		d.rectangle([8, 27, 13, 29], fill=trim_col)
		d.rectangle([16, 26, 21, 28], fill=trim_col)
	elif stride == 1:
		d.rectangle([8, 23, 12, 31], fill=main_col, outline=outline)
		d.rectangle([16, 23, 20, 29], fill=main_col, outline=outline)
		d.rectangle([7, 30, 12, 33], fill=(16, 10, 18, 255))
	elif stride == 2:
		d.rectangle([11, 23, 15, 29], fill=main_col, outline=outline)
		d.rectangle([15, 23, 19, 31], fill=main_col, outline=outline)
		d.rectangle([15, 30, 20, 33], fill=(16, 10, 18, 255))
	else:
		d.rectangle([10, 23, 13, 31], fill=main_col, outline=outline)
		d.rectangle([15, 23, 18, 31], fill=main_col, outline=outline)
		d.rectangle([9, 31, 13, 33], fill=(16, 10, 18, 255))
		d.rectangle([15, 31, 19, 33], fill=(16, 10, 18, 255))

	return img


def create_enemies() -> None:
	# 1. Crimson Patrol/Runner Clan (shuriken-only skirmisher)
	p_m, p_t, p_e = (104, 26, 38, 255), (218, 56, 68, 255), (255, 96, 82, 255)
	_draw_enemy_clan(p_m, p_t, p_e, stride=0).save(SPRITES_DIR / "nn_enemy_patrol_idle.png")
	_draw_enemy_clan(p_m, p_t, p_e, stride=1).save(SPRITES_DIR / "nn_enemy_patrol_run_1.png")
	_draw_enemy_clan(p_m, p_t, p_e, stride=2).save(SPRITES_DIR / "nn_enemy_patrol_run_2.png")
	_draw_enemy_clan(p_m, p_t, p_e, jump_pose=True).save(SPRITES_DIR / "nn_enemy_patrol_jump.png")
	_draw_enemy_clan(p_m, p_t, p_e, windup=True).save(SPRITES_DIR / "nn_enemy_patrol_windup.png")

	# 2. Emerald-Amber Rooftop Acrobat / Leaper Clan (rooftop vaulting shuriken shinobi)
	l_m, l_t, l_e = (34, 76, 64, 255), (242, 172, 46, 255), (255, 224, 68, 255)
	_draw_enemy_clan(l_m, l_t, l_e, stride=0).save(SPRITES_DIR / "nn_enemy_leaper_idle.png")
	_draw_enemy_clan(l_m, l_t, l_e, stride=1).save(SPRITES_DIR / "nn_enemy_leaper_run_1.png")
	_draw_enemy_clan(l_m, l_t, l_e, stride=2).save(SPRITES_DIR / "nn_enemy_leaper_run_2.png")
	_draw_enemy_clan(l_m, l_t, l_e, jump_pose=True).save(SPRITES_DIR / "nn_enemy_leaper_jump.png")
	_draw_enemy_clan(l_m, l_t, l_e, windup=True).save(SPRITES_DIR / "nn_enemy_leaper_windup.png")

	# 3. Violet-Kasa Gable Marksman / Thrower Clan (distinct silhouette w/ kasa hat)
	t_m, t_t, t_e = (78, 36, 114, 255), (222, 86, 240, 255), (255, 134, 255, 255)
	_draw_enemy_clan(t_m, t_t, t_e, stride=0, has_kasa_hat=True).save(SPRITES_DIR / "nn_enemy_thrower_idle.png")
	_draw_enemy_clan(t_m, t_t, t_e, stride=1, has_kasa_hat=True).save(SPRITES_DIR / "nn_enemy_thrower_run_1.png")
	_draw_enemy_clan(t_m, t_t, t_e, jump_pose=True, has_kasa_hat=True).save(SPRITES_DIR / "nn_enemy_thrower_jump.png")
	_draw_enemy_clan(t_m, t_t, t_e, windup=True, has_kasa_hat=True).save(SPRITES_DIR / "nn_enemy_thrower_windup.png")


def create_environment_and_props() -> None:
	# 1. Traditional Japanese Kawara Rooftop Tile (64x28)
	# Walkable surface sits cleanly at y=0 (high-contrast silver-cyan moonlit edge)
	rt = Image.new("RGBA", (64, 28), (0, 0, 0, 0))
	dr = ImageDraw.Draw(rt)
	dr.rectangle([0, 3, 63, 21], fill=(28, 34, 56, 255), outline=(12, 14, 26, 255))
	dr.rectangle([0, 0, 63, 4], fill=(56, 72, 106, 255))
	dr.line([(0, 0), (63, 0)], fill=(154, 218, 248, 255))
	dr.line([(0, 1), (63, 1)], fill=(96, 146, 192, 255))
	# Overlapping scalloped eave end-tiles + deep timber rafter bracketry (tokyō) below
	for x in range(0, 64, 16):
		dr.arc([x, 2, x + 15, 11], start=0, end=180, fill=(16, 20, 34, 255), width=2)
		dr.line([(x + 8, 4), (x + 8, 19)], fill=(18, 22, 38, 255))
		dr.ellipse([x + 3, 14, x + 13, 22], fill=(44, 56, 86, 255), outline=(14, 18, 32, 255))
		dr.point((x + 8, 18), fill=(116, 152, 198, 255))  # moonlit circular eave boss
		dr.rectangle([x + 4, 22, x + 12, 27], fill=(74, 48, 38, 255), outline=(24, 16, 16, 255))
	dr.line([(0, 21), (63, 21)], fill=(104, 70, 54, 255))
	rt.save(SPRITES_DIR / "nn_rooftop_tile.png")

	# 2. Curved Japanese Corner Eave Cap (28x32) — flared upward corner + walkable top lip matching y=0
	cap = Image.new("RGBA", (28, 32), (0, 0, 0, 0))
	dc = ImageDraw.Draw(cap)
	# Flared upturned Japanese roof corner wing (flip_h for right side of roof)
	dc.polygon([(1, 3), (27, 0), (27, 22), (8, 22), (1, 10)], fill=(32, 40, 66, 255), outline=(12, 14, 26, 255))
	dc.line([(1, 3), (12, 2), (27, 0)], fill=(160, 222, 250, 255), width=2)
	dc.polygon([(0, 0), (8, 0), (7, 9), (1, 9)], fill=(176, 206, 232, 255), outline=(24, 30, 46, 255))  # ornate onigawara finial
	dc.rectangle([10, 22, 27, 28], fill=(76, 50, 38, 255), outline=(24, 16, 16, 255))
	dc.line([(11, 22), (27, 22)], fill=(108, 74, 56, 255))
	cap.save(SPRITES_DIR / "nn_roof_eave_cap.png")

	# 3. Sloping Decorative Pagoda Gable / Tiered Crown (128x44)
	gb = Image.new("RGBA", (128, 44), (0, 0, 0, 0))
	dg = ImageDraw.Draw(gb)
	dg.polygon([(2, 34), (24, 16), (64, 6), (104, 16), (126, 34), (118, 42), (10, 42)], fill=(28, 34, 56, 255), outline=(12, 14, 26, 255))
	dg.line([(2, 34), (24, 16), (64, 6), (104, 16), (126, 34)], fill=(138, 198, 238, 255), width=2)
	dg.rectangle([52, 2, 76, 8], fill=(48, 58, 86, 255), outline=(16, 20, 34, 255))
	dg.rectangle([61, 0, 67, 5], fill=(235, 192, 78, 255))
	for rx in range(18, 114, 12):
		top_y = int(6 + abs(rx - 64) * 0.42)
		dg.line([(rx, top_y), (rx, 38)], fill=(18, 22, 38, 255), width=2)
	dg.rectangle([12, 36, 116, 43], fill=(78, 52, 42, 255), outline=(26, 16, 16, 255))
	gb.save(SPRITES_DIR / "nn_roof_gable.png")

	# 4. Japanese Building Facades (128x160 tileable)
	# 4a: Dark Timber & Traditional Namako Plaster Facade (moody Edo silhouette)
	fd = Image.new("RGBA", (128, 160), (16, 19, 36, 255))
	dfd = ImageDraw.Draw(fd)
	for py in range(0, 160, 80):
		dfd.rectangle([4, py + 4, 123, py + 75], fill=(20, 24, 44, 255), outline=(12, 14, 24, 255))
		dfd.rectangle([0, py, 127, py + 5], fill=(58, 40, 34, 255))
		dfd.rectangle([0, py, 8, py + 79], fill=(52, 36, 32, 255))
		dfd.rectangle([119, py, 127, py + 79], fill=(52, 36, 32, 255))
		dfd.rectangle([60, py + 5, 67, py + 79], fill=(42, 30, 28, 255))
		# Vertical wooden siding planks & subtle dark lattice transom
		for sx in range(16, 116, 14):
			dfd.line([(sx, py + 6), (sx, py + 74)], fill=(15, 18, 34, 255), width=1)
		# Traditional white/slate namako diamond baseboard strip
		dfd.rectangle([8, py + 54, 119, py + 74], fill=(24, 29, 52, 255))
		for nx in range(18, 116, 24):
			dfd.polygon([(nx, py + 57), (nx + 8, py + 64), (nx, py + 71), (nx - 8, py + 64)], outline=(52, 64, 96, 175))
	fd.save(SPRITES_DIR / "nn_building_facade_dark.png")

	# 4b: Nocturnal Shoji Lattice Townhouse Facade (128x160 - restrained warm interior windows!)
	fs = Image.new("RGBA", (128, 160), (17, 20, 38, 255))
	dfs = ImageDraw.Draw(fs)
	for floor_idx, py in enumerate((0, 80)):
		dfs.rectangle([0, py, 127, py + 5], fill=(64, 44, 36, 255))
		dfs.rectangle([0, py, 8, py + 79], fill=(54, 36, 32, 255))
		dfs.rectangle([119, py, 127, py + 79], fill=(54, 36, 32, 255))
		dfs.rectangle([60, py + 5, 67, py + 79], fill=(44, 30, 28, 255))
		for sx in range(14, 116, 12):
			dfs.line([(sx, py + 6), (sx, py + 74)], fill=(13, 16, 30, 255), width=1)

		# Selective asymmetrical windows: only 1 warm glowing shoji per 2 storeys + 1 dark closed wooden shutter!
		lit_side = 0 if floor_idx == 0 else 1
		for w_idx, wx in enumerate((16, 74)):
			dfs.rectangle([wx - 2, py + 16, wx + 40, py + 58], fill=(44, 30, 26, 255), outline=(14, 12, 20, 255))
			if w_idx == lit_side:
				# Soft warm candlelit paper shoji (subdued nocturnal glow, never neon bright checkerboard)
				dfs.rectangle([wx, py + 18, wx + 38, py + 56], fill=(168, 114, 52, 235))
				dfs.rectangle([wx + 5, py + 22, wx + 33, py + 52], fill=(214, 152, 74, 240))
			else:
				# Dark night wooden slatted amado storm shutter
				dfs.rectangle([wx, py + 18, wx + 38, py + 56], fill=(24, 26, 44, 255))
			for gx in range(wx + 12, wx + 36, 13):
				dfs.line([(gx, py + 18), (gx, py + 56)], fill=(48, 32, 28, 255), width=2)
			for gy in (py + 30, py + 43):
				dfs.line([(wx, gy), (wx + 38, gy)], fill=(48, 32, 28, 255), width=2)

		# Balcony railing detail
		dfs.rectangle([4, py + 63, 123, py + 75], fill=(38, 28, 28, 255))
		dfs.line([(4, py + 63), (123, py + 63)], fill=(104, 68, 52, 255))
		for rx in range(12, 120, 14):
			dfs.line([(rx, py + 64), (rx, py + 74)], fill=(74, 48, 38, 255), width=2)
	fs.save(SPRITES_DIR / "nn_building_facade_shoji.png")

	# 5. Decorative Warm Hanging Chochin Lantern (24x32)
	wl = Image.new("RGBA", (24, 32), (0, 0, 0, 0))
	dwl = ImageDraw.Draw(wl)
	dwl.ellipse([2, 4, 21, 27], fill=(255, 178, 64, 48))  # subtle warm halo
	dwl.rectangle([11, 0, 12, 6], fill=(32, 24, 28, 255))
	dwl.rectangle([8, 6, 15, 8], fill=(28, 22, 26, 255))
	dwl.ellipse([6, 8, 17, 23], fill=(255, 176, 62, 255), outline=(142, 62, 24, 255))
	dwl.ellipse([8, 10, 15, 21], fill=(255, 228, 146, 255))
	for ry in (12, 16, 19):
		dwl.line([(7, ry), (16, ry)], fill=(184, 86, 32, 220), width=1)
	dwl.rectangle([8, 23, 15, 25], fill=(28, 22, 26, 255))
	dwl.line([(11, 25), (11, 30)], fill=(235, 72, 72, 230), width=2)
	wl.save(SPRITES_DIR / "nn_lantern_wall.png")

	# 6. Subtle Red Clan Banner / Nobori (24x48)
	bn = Image.new("RGBA", (24, 48), (0, 0, 0, 0))
	dbn = ImageDraw.Draw(bn)
	dbn.rectangle([3, 1, 20, 4], fill=(92, 62, 48, 255))  # crossbeam
	dbn.polygon([(5, 4), (18, 4), (18, 44), (12, 38), (5, 44)], fill=(154, 24, 42, 242), outline=(48, 10, 18, 255))
	dbn.ellipse([8, 14, 15, 21], fill=(242, 198, 86, 230))  # gold crest dot
	dbn.line([(6, 6), (17, 6)], fill=(235, 186, 84, 220), width=1)
	bn.save(SPRITES_DIR / "nn_crimson_banner.png")

	# 7. Checkpoint Shrine Lantern Unlit & Lit (24x36) - Crisp cyan interaction identity
	for lit in (False, True):
		ln = Image.new("RGBA", (24, 36), (0, 0, 0, 0))
		dl = ImageDraw.Draw(ln)
		dl.rectangle([10, 18, 13, 35], fill=(56, 38, 34, 255), outline=(22, 14, 16, 255))
		dl.rectangle([7, 32, 16, 35], fill=(42, 46, 62, 255))
		dl.polygon([(3, 8), (12, 1), (21, 8)], fill=(36, 42, 66, 255), outline=(16, 18, 30, 255))
		core_col = (110, 246, 255, 255) if lit else (42, 50, 72, 220)
		rim_col = (245, 212, 92, 255) if lit else (72, 82, 110, 255)
		dl.rectangle([6, 8, 17, 19], fill=core_col, outline=rim_col, width=2)
		if lit:
			dl.rectangle([9, 11, 14, 16], fill=(240, 254, 255, 255))
		ln.save(SPRITES_DIR / ("nn_lantern_on.png" if lit else "nn_lantern_off.png"))

	# 8. Torii Extraction Gate Locked & Open (48x58)
	for open_state in (False, True):
		tr = Image.new("RGBA", (48, 58), (0, 0, 0, 0))
		dt = ImageDraw.Draw(tr)
		pillar = (172, 34, 48, 255) if open_state else (84, 34, 52, 255)
		cap = (28, 32, 48, 255)
		dt.rectangle([9, 12, 14, 57], fill=pillar, outline=(24, 10, 14, 255))
		dt.rectangle([33, 12, 38, 57], fill=pillar, outline=(24, 10, 14, 255))
		dt.polygon([(1, 6), (24, 2), (46, 6), (44, 11), (3, 11)], fill=cap, outline=(130, 210, 245, 255) if open_state else (64, 52, 74, 255))
		dt.rectangle([6, 16, 41, 20], fill=pillar, outline=(24, 10, 14, 255))
		if open_state:
			dt.ellipse([16, 24, 31, 52], fill=(70, 232, 255, 195), outline=(220, 252, 255, 255), width=2)
			dt.ellipse([20, 29, 27, 47], fill=(220, 252, 255, 235))
		else:
			dt.line([(14, 24), (33, 52)], fill=(195, 58, 92, 255), width=2)
			dt.line([(33, 24), (14, 52)], fill=(195, 58, 92, 255), width=2)
		tr.save(SPRITES_DIR / ("nn_torii_open.png" if open_state else "nn_torii_locked.png"))

	# 9. Rooftop Spikes (32x16)
	sp = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
	dsp = ImageDraw.Draw(sp)
	for x in range(0, 32, 8):
		dsp.polygon([(x + 1, 15), (x + 4, 2), (x + 7, 15)], fill=(175, 195, 215, 255), outline=(28, 34, 48, 255))
		dsp.point((x + 4, 3), fill=(255, 92, 104, 255))
	sp.save(SPRITES_DIR / "nn_rooftop_spikes.png")

	# 10. Preserved Moonlit Sky Backdrop (960x540) — Large luminous moon & deep blue night sky
	bg = Image.new("RGBA", (960, 540), (10, 12, 28, 255))
	dbg = ImageDraw.Draw(bg)
	for y in range(540):
		t = y / 539.0
		r = int(10 + 18 * t)
		g = int(14 + 26 * t)
		b = int(34 + 44 * t)
		dbg.line([(0, y), (959, y)], fill=(r, g, b, 255))
	dbg.ellipse([690, 44, 830, 184], fill=(168, 208, 248, 34))
	dbg.ellipse([712, 66, 808, 162], fill=(224, 240, 255, 235))
	dbg.ellipse([728, 82, 748, 102], fill=(198, 222, 245, 150))
	for sx, sy in [(85, 58), (160, 112), (245, 42), (340, 90), (420, 54), (530, 76), (620, 38), (890, 96), (920, 48)]:
		dbg.rectangle([sx, sy, sx + 1, sy + 1], fill=(225, 242, 255, 210))
	bg.save(SPRITES_DIR / "nn_moon_bg.png")

	# 11. Distant Japanese Castle & Mountain Ridge Skyline (960x300)
	far = Image.new("RGBA", (960, 300), (0, 0, 0, 0))
	df = ImageDraw.Draw(far)
	mist_col = (15, 22, 48, 225)
	castle_col = (19, 28, 60, 240)
	roof_col = (26, 38, 76, 245)
	# Rolling mountain silhouettes
	df.polygon([(0, 300), (0, 210), (110, 175), (235, 215), (360, 162), (490, 204), (620, 155), (760, 198), (880, 170), (960, 196), (960, 300)], fill=mist_col)
	# Distant feudal tenshukaku castle keep at x=540 + 5-tier pagoda at x=210
	cx = 540
	for lvl, w in enumerate([104, 82, 62, 44]):
		ry = 188 - lvl * 34
		df.rectangle([cx - w // 2 + 10, ry + 10, cx + w // 2 - 10, ry + 34], fill=castle_col)
		df.polygon([(cx - w // 2, ry + 10), (cx, ry), (cx + w // 2, ry + 10), (cx + w // 2 - 6, ry + 15), (cx - w // 2 + 6, ry + 15)], fill=roof_col)
		# Tiny faint amber watchtower slit windows
		df.rectangle([cx - 5, ry + 18, cx - 2, ry + 24], fill=(238, 172, 82, 165))
		df.rectangle([cx + 2, ry + 18, cx + 5, ry + 24], fill=(238, 172, 82, 165))
	df.line([(cx, 74), (cx, 88)], fill=(120, 168, 225, 190), width=2)
	# Distant pagoda spire at x=210
	px = 210
	for tier, w in enumerate([64, 52, 42, 32, 22]):
		ry = 200 - tier * 24
		df.rectangle([px - w // 3, ry + 8, px + w // 3, ry + 24], fill=castle_col)
		df.polygon([(px - w // 2, ry + 8), (px, ry), (px + w // 2, ry + 8), (px + w // 2 - 4, ry + 12), (px - w // 2 + 4, ry + 12)], fill=roof_col)
	df.line([(px, 78), (px, 104)], fill=(120, 168, 225, 190), width=2)
	far.save(SPRITES_DIR / "nn_skyline_far.png")

	# 12. Midground Japanese City Rooftops & Lit Machiya Townhouses (480x260)
	pg = Image.new("RGBA", (480, 260), (0, 0, 0, 0))
	dpg = ImageDraw.Draw(pg)
	bldg_dark = (14, 18, 40, 242)
	bldg_mid = (20, 26, 54, 245)
	roof_edge = (34, 48, 86, 250)
	# Packed background neighborhood houses at varying heights with gables & warm windows
	houses = [
		(8, 130, 88),
		(88, 92, 98),
		(178, 146, 82),
		(254, 72, 112),
		(358, 122, 116),
	]
	for hx, hy, hw in houses:
		# Body
		dpg.rectangle([hx + 6, hy + 14, hx + hw - 6, 259], fill=bldg_dark)
		# Gable roof
		dpg.polygon([(hx, hy + 14), (hx + hw // 2, hy), (hx + hw, hy + 14), (hx + hw - 4, hy + 20), (hx + 4, hy + 20)], fill=bldg_mid, outline=roof_edge)
		# Dim warm glowing windows & subtle red lantern dots
		for wy in range(hy + 32, 225, 32):
			for wx in range(hx + 18, hx + hw - 22, 26):
				dpg.rectangle([wx, wy, wx + 10, wy + 14], fill=(224, 152, 68, 135))
		dpg.ellipse([hx + 10, hy + 22, hx + 15, hy + 28], fill=(215, 64, 74, 175))
	pg.save(SPRITES_DIR / "nn_pagoda_mid.png")


def _draw_ambusher_frame(mode: str) -> Image.Image:
	"""28x40 Shadow Ambusher facing RIGHT (mirrors cleanly via flip_h = facing < 0).
	Cover parapet top sits cleanly at PNG y=16 (when Sprite2D is at (0, -3) and node at roof_y-17).
	In 'peek' and 'attack', the exposed head/face box spans x=8..19, y=2..13 matching 10x10 FaceHurtbox.
	In 'hidden' and 'duck', body/head crouch safely below cover at y=20..39.
	"""
	img = Image.new("RGBA", (28, 40), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	outline = (10, 10, 18, 255)
	cowl = (28, 22, 48, 255)
	armor = (44, 34, 72, 255)
	trim = (214, 46, 98, 255)
	trim_hi = (255, 110, 152, 255)
	skin = (224, 178, 148, 255)
	eye_glow = (255, 72, 134, 255) if mode != "attack" else (255, 220, 96, 255)

	if mode == "hidden":
		# Crouched deep behind 24px cover wall (y=20..39), plus faint headband tail whisper at y=15..19
		d.line([(6, 15), (10, 19)], fill=(190, 42, 82, 210), width=2)
		d.line([(4, 17), (8, 20)], fill=(138, 28, 62, 190), width=1)
		d.rectangle([8, 21, 19, 31], fill=cowl, outline=outline)
		d.rectangle([8, 23, 19, 25], fill=trim)
		d.rectangle([7, 30, 20, 39], fill=armor, outline=outline)
		return img

	if mode == "duck":
		# Dropping quickly down into cover with trailing scarf blur
		d.line([(9, 10), (4, 16)], fill=trim_hi, width=2)
		d.line([(12, 12), (8, 18)], fill=trim, width=2)
		d.rectangle([8, 18, 19, 28], fill=cowl, outline=outline)
		d.rectangle([8, 20, 19, 22], fill=trim)
		d.rectangle([13, 23, 18, 25], fill=(24, 14, 24, 255))
		d.point((16, 24), fill=eye_glow)
		d.rectangle([7, 28, 20, 39], fill=armor, outline=outline)
		return img

	# PEEK & ATTACK poses: head & exposed face cleanly risen above cover (x=8..19, y=2..13)
	d.line([(8, 6), (3, 9 if mode == "peek" else 7)], fill=trim, width=2)
	d.line([(7, 8), (2, 12 if mode == "peek" else 9)], fill=trim_hi, width=1)

	d.rectangle([8, 2, 19, 13], fill=cowl, outline=outline)
	d.rectangle([8, 4, 19, 6], fill=trim)
	d.rectangle([11, 7, 18, 11], fill=skin if mode == "attack" else (196, 152, 128, 255))
	d.rectangle([12, 8, 18, 10], fill=(28, 18, 34, 255))
	d.point((15, 9), fill=eye_glow)
	d.point((16, 9), fill=eye_glow)
	d.point((17, 9), fill=(255, 244, 210, 255) if mode == "attack" else eye_glow)
	d.rectangle([9, 11, 19, 13], fill=armor)

	# Protected armored torso & crouched lower legs behind parapet cover (y=14..39)
	d.rectangle([8, 14, 19, 28], fill=armor, outline=outline)
	d.rectangle([8, 24, 19, 26], fill=trim)
	d.rectangle([9, 28, 13, 39], fill=cowl, outline=outline)
	d.rectangle([15, 28, 19, 39], fill=cowl, outline=outline)

	if mode == "attack":
		d.rectangle([17, 9, 22, 14], fill=armor, outline=outline)
		d.ellipse([20, 4, 26, 10], fill=(255, 92, 82, 255), outline=(255, 228, 148, 255))
		d.point((23, 7), fill=(255, 252, 220, 255))
	else:
		d.rectangle([16, 15, 21, 18], fill=cowl, outline=outline)
		d.rectangle([19, 15, 21, 17], fill=trim_hi)

	return img


def create_stage2_broken_rooftops_assets() -> None:
	# 1. Shadow Ambusher 4-state sprites (28x40)
	_draw_ambusher_frame("hidden").save(SPRITES_DIR / "nn_enemy_ambusher_hidden.png")
	_draw_ambusher_frame("peek").save(SPRITES_DIR / "nn_enemy_ambusher_peek.png")
	_draw_ambusher_frame("attack").save(SPRITES_DIR / "nn_enemy_ambusher_attack.png")
	_draw_ambusher_frame("duck").save(SPRITES_DIR / "nn_enemy_ambusher_duck.png")

	# 2. Broken / Cracked Kawara Rooftop Tile (64x28)
	bt = Image.new("RGBA", (64, 28), (0, 0, 0, 0))
	dbt = ImageDraw.Draw(bt)
	dbt.rectangle([0, 3, 63, 21], fill=(26, 31, 52, 255), outline=(11, 13, 24, 255))
	dbt.rectangle([0, 0, 63, 4], fill=(54, 68, 100, 255))
	dbt.line([(0, 0), (63, 0)], fill=(148, 208, 242, 255))
	dbt.line([(0, 1), (22, 1)], fill=(92, 140, 186, 255))
	dbt.rectangle([23, 0, 27, 4], fill=(20, 24, 42, 255))
	dbt.line([(28, 1), (63, 1)], fill=(92, 140, 186, 255))
	for x in range(0, 64, 16):
		dbt.arc([x, 2, x + 15, 11], start=0, end=180, fill=(14, 18, 32, 255), width=2)
		dbt.line([(x + 8, 4), (x + 8, 19)], fill=(16, 20, 34, 255))
		if x != 32:
			dbt.ellipse([x + 3, 14, x + 13, 22], fill=(42, 52, 80, 255), outline=(14, 18, 30, 255))
			dbt.rectangle([x + 4, 22, x + 12, 27], fill=(78, 50, 38, 255), outline=(22, 14, 14, 255))
		else:
			dbt.rectangle([x + 3, 10, x + 13, 21], fill=(64, 40, 30, 255), outline=(18, 12, 14, 255))
			dbt.polygon([(x + 4, 22), (x + 12, 22), (x + 9, 27), (x + 5, 25)], fill=(88, 58, 44, 255))
	dbt.line([(18, 4), (24, 11), (21, 18)], fill=(12, 14, 24, 255), width=1)
	dbt.line([(46, 5), (42, 13), (48, 20)], fill=(12, 14, 24, 255), width=1)
	dbt.line([(0, 21), (63, 21)], fill=(98, 64, 48, 255))
	bt.save(SPRITES_DIR / "nn_rooftop_broken_tile.png")

	# 3. Shattered Roof Snap End Cap (24x32)
	be = Image.new("RGBA", (24, 32), (0, 0, 0, 0))
	dbe = ImageDraw.Draw(be)
	dbe.polygon([(6, 2), (23, 0), (23, 21), (10, 21), (8, 12), (4, 12)], fill=(28, 35, 58, 255), outline=(11, 13, 24, 255))
	dbe.line([(7, 2), (23, 0)], fill=(150, 210, 244, 255), width=2)
	dbe.polygon([(1, 14), (12, 14), (12, 19), (3, 19)], fill=(92, 60, 44, 255), outline=(22, 14, 14, 255))
	dbe.polygon([(3, 21), (23, 21), (23, 27), (6, 27)], fill=(76, 48, 36, 255), outline=(22, 14, 14, 255))
	dbe.line([(5, 16), (11, 16)], fill=(126, 86, 64, 255))
	be.save(SPRITES_DIR / "nn_rooftop_broken_end.png")

	# 4. Tall Feudal Ishigaki Masonry Wall (32x64 tileable)
	sw = Image.new("RGBA", (32, 64), (24, 28, 44, 255))
	dsw = ImageDraw.Draw(sw)
	mortar = (13, 15, 26, 255)
	hi_edge = (96, 124, 162, 255)
	stone_a = (42, 49, 74, 255)
	stone_b = (34, 40, 62, 255)
	for row_idx, y0 in enumerate(range(0, 64, 16)):
		col_a = stone_a if row_idx % 2 == 0 else stone_b
		col_b = stone_b if row_idx % 2 == 0 else stone_a
		offset = 0 if row_idx % 2 == 0 else 8
		dsw.rectangle([0, y0, 31, y0 + 15], fill=mortar)
		dsw.rectangle([1, y0 + 1, 14 + offset // 2, y0 + 14], fill=col_a)
		dsw.rectangle([16 + offset // 2, y0 + 1, 30, y0 + 14], fill=col_b)
		dsw.line([(1, y0 + 1), (30, y0 + 1)], fill=hi_edge, width=1)
	dsw.line([(0, 0), (0, 63)], fill=hi_edge, width=1)
	dsw.line([(31, 0), (31, 63)], fill=mortar, width=1)
	sw.save(SPRITES_DIR / "nn_wall_stone.png")

	# 5. Parapet Cover Wall (24x24)
	pw = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
	dpw = ImageDraw.Draw(pw)
	dpw.rectangle([1, 5, 22, 23], fill=(38, 45, 70, 255), outline=(12, 14, 24, 255))
	dpw.line([(1, 14), (22, 14)], fill=(14, 16, 28, 255))
	dpw.line([(12, 6), (12, 14)], fill=(14, 16, 28, 255))
	dpw.line([(7, 14), (7, 23)], fill=(14, 16, 28, 255))
	dpw.line([(17, 14), (17, 23)], fill=(14, 16, 28, 255))
	dpw.rectangle([0, 1, 23, 6], fill=(64, 78, 114, 255), outline=(12, 14, 24, 255))
	dpw.line([(1, 1), (22, 1)], fill=(154, 212, 244, 255))
	dpw.rectangle([9, 8, 14, 12], fill=(164, 34, 64, 230), outline=(44, 10, 22, 255))
	pw.save(SPRITES_DIR / "nn_wall_parapet.png")


def create_stage3_lantern_district_assets() -> None:
	# 1. Large Hanging Chochin Paper Lantern (26x48) — warm glowing amber district signature
	lh = Image.new("RGBA", (26, 48), (0, 0, 0, 0))
	dlh = ImageDraw.Draw(lh)
	# Subtle outer warm aura
	dlh.ellipse([0, 9, 25, 42], fill=(255, 164, 58, 42))
	# Suspension rope & iron top ring
	dlh.line([(13, 0), (13, 8)], fill=(42, 46, 68, 255), width=2)
	dlh.rectangle([7, 7, 19, 11], fill=(24, 28, 44, 255), outline=(10, 12, 20, 255))
	# Ribbed paper body (warm gold -> deep orange rim)
	dlh.ellipse([3, 10, 23, 36], fill=(248, 136, 44, 255), outline=(62, 24, 16, 255))
	dlh.ellipse([5, 12, 21, 34], fill=(255, 196, 86, 255))
	dlh.ellipse([8, 15, 18, 30], fill=(255, 240, 178, 255))
	for ry in (15, 20, 25, 30):
		dlh.line([(5, ry), (21, ry)], fill=(120, 44, 24, 185), width=1)
	# Bottom iron cap & crimson silk tassel
	dlh.rectangle([8, 34, 18, 38], fill=(24, 28, 44, 255), outline=(10, 12, 20, 255))
	dlh.line([(13, 38), (13, 46)], fill=(214, 44, 64, 255), width=2)
	dlh.line([(11, 40), (11, 45)], fill=(168, 28, 48, 255), width=1)
	dlh.line([(15, 40), (15, 45)], fill=(168, 28, 48, 255), width=1)
	lh.save(SPRITES_DIR / "nn_lantern_hanging_large.png")

	# 2. Supernatural Crimson Shrine Lantern (22x42) — marks ambusher zones & dangerous alleys
	lc = Image.new("RGBA", (22, 42), (0, 0, 0, 0))
	dlc = ImageDraw.Draw(lc)
	dlc.ellipse([0, 8, 21, 36], fill=(255, 56, 84, 44))
	dlc.line([(11, 0), (11, 7)], fill=(42, 46, 68, 255), width=2)
	dlc.rectangle([6, 6, 16, 9], fill=(22, 24, 38, 255), outline=(10, 10, 18, 255))
	dlc.ellipse([3, 9, 19, 32], fill=(210, 38, 68, 255), outline=(48, 10, 20, 255))
	dlc.ellipse([5, 11, 17, 29], fill=(255, 86, 112, 255))
	dlc.ellipse([8, 14, 14, 25], fill=(255, 194, 204, 255))
	for ry in (14, 19, 24):
		dlc.line([(4, ry), (18, ry)], fill=(90, 14, 32, 190), width=1)
	dlc.rectangle([7, 30, 15, 34], fill=(22, 24, 38, 255), outline=(10, 10, 18, 255))
	dlc.line([(11, 34), (11, 41)], fill=(255, 78, 104, 255), width=2)
	lc.save(SPRITES_DIR / "nn_lantern_crimson.png")

	# 3. Suspended Wooden Festival Bridge Deck (64x24 tileable)
	bd = Image.new("RGBA", (64, 24), (0, 0, 0, 0))
	dbd = ImageDraw.Draw(bd)
	# Top lacquer handrail trim + dark plank deck (collision top cleanly at y=0..4)
	dbd.rectangle([0, 0, 63, 4], fill=(158, 42, 48, 255), outline=(28, 10, 16, 255))
	dbd.line([(0, 0), (63, 0)], fill=(255, 198, 128, 255))
	dbd.rectangle([0, 4, 63, 14], fill=(78, 46, 36, 255), outline=(18, 12, 16, 255))
	for px in range(0, 64, 16):
		dbd.line([(px, 5), (px, 13)], fill=(38, 22, 18, 255), width=1)
		dbd.rectangle([px + 2, 14, px + 13, 21], fill=(56, 34, 28, 255), outline=(20, 12, 14, 255))
		dbd.rectangle([px + 5, 5, px + 10, 8], fill=(182, 54, 58, 255))
	dbd.line([(0, 14), (63, 14)], fill=(196, 134, 68, 255))
	bd.save(SPRITES_DIR / "nn_bridge_deck.png")

	# 4. Lantern District Machiya / Teahouse Facade (64x64 tileable)
	sf = Image.new("RGBA", (64, 64), (24, 22, 38, 255))
	dsf = ImageDraw.Draw(sf)
	# Cedar lattice & warm amber shoji glow windows
	for rx in (0, 32):
		dsf.rectangle([rx + 4, 8, rx + 27, 29], fill=(228, 152, 62, 235), outline=(18, 14, 22, 255))
		dsf.rectangle([rx + 6, 10, rx + 25, 27], fill=(252, 198, 108, 215))
		for gx in range(rx + 10, rx + 25, 6):
			dsf.line([(gx, 9), (gx, 28)], fill=(54, 34, 24, 255), width=1)
		dsf.line([(rx + 5, 18), (rx + 26, 18)], fill=(54, 34, 24, 255), width=1)
		# Lower floor slatted dark shutters + glowing crimson banner strip
		dsf.rectangle([rx + 5, 36, rx + 26, 57], fill=(38, 30, 44, 255), outline=(14, 12, 20, 255))
		for bx in range(rx + 8, rx + 25, 4):
			dsf.line([(bx, 37), (bx, 56)], fill=(62, 46, 48, 255), width=1)
		dsf.rectangle([rx + 12, 41, rx + 19, 51], fill=(196, 48, 64, 235))
	# Vertical & horizontal heavy dark timber columns
	for tx in (0, 31, 63):
		dsf.line([(tx, 0), (tx, 63)], fill=(12, 10, 18, 255), width=2)
	dsf.rectangle([0, 0, 63, 4], fill=(42, 32, 38, 255))
	dsf.rectangle([0, 31, 63, 35], fill=(48, 34, 38, 255))
	sf.save(SPRITES_DIR / "nn_lantern_shop_facade.png")

	# 5. Lantern-Lit Lacquered Ornate Kawara Roof (64x28 tileable)
	lr = Image.new("RGBA", (64, 28), (0, 0, 0, 0))
	dlr = ImageDraw.Draw(lr)
	dlr.rectangle([0, 3, 63, 21], fill=(26, 26, 48, 255), outline=(10, 10, 20, 255))
	dlr.rectangle([0, 0, 63, 4], fill=(72, 68, 104, 255))
	dlr.line([(0, 0), (63, 0)], fill=(255, 208, 138, 255))
	dlr.line([(0, 1), (63, 1)], fill=(176, 132, 92, 255))
	for x in range(0, 64, 16):
		dlr.arc([x, 2, x + 15, 11], start=0, end=180, fill=(14, 14, 26, 255), width=2)
		dlr.line([(x + 8, 4), (x + 8, 19)], fill=(16, 16, 28, 255))
		dlr.ellipse([x + 3, 14, x + 13, 22], fill=(138, 42, 48, 255), outline=(22, 10, 16, 255))
		dlr.point((x + 8, 18), fill=(255, 214, 120, 255))
		dlr.rectangle([x + 4, 22, x + 12, 27], fill=(82, 52, 40, 255), outline=(20, 12, 14, 255))
	dlr.line([(0, 21), (63, 21)], fill=(122, 74, 52, 255))
	lr.save(SPRITES_DIR / "nn_lantern_rooftop_tile.png")

	# 6. Lantern District Layered Midground Silhouette + Strung Lantern Alleys (480x260 tileable)
	am = Image.new("RGBA", (480, 260), (0, 0, 0, 0))
	dam = ImageDraw.Draw(am)
	d_wall = (16, 18, 42, 240)
	m_wall = (24, 26, 56, 244)
	r_trim = (44, 54, 92, 248)
	shops = [
		(4, 108, 96),
		(102, 72, 104),
		(210, 124, 88),
		(302, 64, 108),
		(404, 102, 74),
	]
	for hx, hy, hw in shops:
		dam.rectangle([hx + 6, hy + 14, hx + hw - 6, 259], fill=d_wall)
		dam.polygon([(hx, hy + 14), (hx + hw // 2, hy), (hx + hw, hy + 14), (hx + hw - 4, hy + 20), (hx + 4, hy + 20)], fill=m_wall, outline=r_trim)
		# Warm glowing lattice shop windows
		for wy in range(hy + 32, 232, 34):
			for wx in range(hx + 16, hx + hw - 24, 26):
				dam.rectangle([wx, wy, wx + 12, wy + 16], fill=(238, 162, 68, 148))
				dam.line([(wx + 6, wy), (wx + 6, wy + 16)], fill=d_wall, width=1)
	# Overhead lantern strings connecting district buildings across dark alleyways
	strings = [(60, 132, 136, 114), (186, 126, 248, 144), (274, 144, 340, 108), (388, 112, 438, 130)]
	for x1, y1, x2, y2 in strings:
		dam.line([(x1, y1), (x2, y2)], fill=(18, 22, 44, 220), width=1)
		for idx, t in enumerate([0.25, 0.5, 0.75]):
			lx = int(x1 + (x2 - x1) * t)
			ly = int(y1 + (y2 - y1) * t + (4 if idx == 1 else 2))
			col = (255, 186, 72, 215) if idx != 1 else (238, 74, 88, 210)
			dam.ellipse([lx - 4, ly, lx + 4, ly + 10], fill=col)
			dam.ellipse([lx - 2, ly + 2, lx + 2, ly + 8], fill=(255, 240, 188, 225) if idx != 1 else (255, 168, 178, 225))
	am.save(SPRITES_DIR / "nn_lantern_alley_mid.png")


def _draw_flying_ninja_frame(mode: str) -> Image.Image:
	"""32x34 Sky Assassin Flying Ninja facing RIGHT (mirrors cleanly via flip_h = facing < 0).
	Distinct kite-winged shinobi silhouette in dark midnight steel with glowing violet-crimson
	kite cloak & headband tails, wielding shurikens only (zero swords).
	"""
	img = Image.new("RGBA", (32, 34), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (10, 10, 18, 255)
	wing_dark = (22, 24, 48, 255)
	wing_mid = (42, 46, 86, 255)
	wing_rib = (168, 44, 92, 255)
	armor = (32, 36, 64, 255)
	trim = (212, 46, 98, 255)
	trim_hi = (255, 118, 158, 255)
	eye_glow = (255, 76, 134, 255) if mode != "windup" else (255, 224, 98, 255)

	wing_dy = 0 if mode == "idle" else (-2 if mode == "glide1" else (2 if mode == "glide2" else -1))

	# Twin aerial glider / shinobi kite wings swept back from shoulders (readable winged silhouette!)
	d.polygon(
		[(13, 12), (2, 4 + wing_dy), (4, 15 + wing_dy), (12, 18)],
		fill=wing_dark, outline=outline
	)
	d.line([(12, 13), (3, 6 + wing_dy)], fill=wing_rib, width=1)
	d.polygon(
		[(17, 12), (29, 5 + wing_dy), (26, 16 + wing_dy), (19, 18)],
		fill=wing_mid, outline=outline
	)
	d.line([(18, 13), (28, 7 + wing_dy)], fill=wing_rib, width=1)

	# Hooded mask & glowing eye slit
	d.rectangle([11, 5, 20, 13], fill=armor, outline=outline)
	d.rectangle([11, 7, 20, 9], fill=trim)
	d.rectangle([15, 9, 19, 11], fill=(20, 14, 26, 255))
	d.point((17, 10), fill=eye_glow)
	d.point((18, 10), fill=eye_glow)

	# Wind-swept twin crimson headband ribbons
	d.line([(10, 7), (4, 9 + wing_dy)], fill=trim, width=2)
	d.line([(10, 9), (5, 12 + wing_dy)], fill=trim_hi, width=1)

	# Sleek floating armored torso & tucked aerial greaves
	d.rectangle([12, 14, 19, 23], fill=wing_mid, outline=outline)
	d.rectangle([12, 19, 19, 21], fill=trim)
	d.rectangle([11, 23, 14, 30], fill=armor, outline=outline)
	d.rectangle([16, 23, 20, 29], fill=wing_dark, outline=outline)
	d.point((13, 29), fill=trim_hi)
	d.point((18, 28), fill=trim_hi)

	# Throwing arm (strictly shuriken/empty hand, never swords)
	if mode == "windup":
		d.rectangle([19, 12, 24, 16], fill=armor, outline=outline)
		d.ellipse([23, 8, 29, 14], fill=(255, 96, 84, 255), outline=(255, 234, 152, 255))
		d.point((26, 11), fill=(255, 252, 224, 255))
	else:
		d.rectangle([18, 15, 22, 19], fill=armor, outline=outline)

	return img


def create_stage4_sky_assassins_assets() -> None:
	# 1. Flying Ninja sprites (32x34)
	_draw_flying_ninja_frame("idle").save(SPRITES_DIR / "nn_enemy_flying_idle.png")
	_draw_flying_ninja_frame("glide1").save(SPRITES_DIR / "nn_enemy_flying_glide1.png")
	_draw_flying_ninja_frame("glide2").save(SPRITES_DIR / "nn_enemy_flying_glide2.png")
	_draw_flying_ninja_frame("windup").save(SPRITES_DIR / "nn_enemy_flying_windup.png")

	# 2. High-Altitude Steel-Slate Kawara Sky Roof (64x28 tileable)
	sr = Image.new("RGBA", (64, 28), (0, 0, 0, 0))
	dsr = ImageDraw.Draw(sr)
	dsr.rectangle([0, 3, 63, 21], fill=(22, 28, 52, 255), outline=(9, 11, 22, 255))
	dsr.rectangle([0, 0, 63, 4], fill=(70, 92, 134, 255))
	dsr.line([(0, 0), (63, 0)], fill=(196, 236, 255, 255))
	dsr.line([(0, 1), (63, 1)], fill=(116, 174, 224, 255))
	for x in range(0, 64, 16):
		dsr.arc([x, 2, x + 15, 11], start=0, end=180, fill=(12, 16, 30, 255), width=2)
		dsr.line([(x + 8, 4), (x + 8, 19)], fill=(14, 18, 34, 255))
		dsr.ellipse([x + 3, 14, x + 13, 22], fill=(64, 78, 116, 255), outline=(12, 14, 26, 255))
		dsr.point((x + 8, 18), fill=(182, 58, 92, 255))
		dsr.rectangle([x + 4, 22, x + 12, 27], fill=(56, 42, 48, 255), outline=(16, 12, 20, 255))
	dsr.line([(0, 21), (63, 21)], fill=(158, 48, 76, 255))
	sr.save(SPRITES_DIR / "nn_sky_rooftop_tile.png")

	# 3. High-Altitude Rope & Ironwood Catwalk Deck (64x22 tileable)
	sb = Image.new("RGBA", (64, 22), (0, 0, 0, 0))
	dsb = ImageDraw.Draw(sb)
	dsb.rectangle([0, 0, 63, 4], fill=(92, 112, 148, 255), outline=(14, 18, 30, 255))
	dsb.line([(0, 0), (63, 0)], fill=(186, 232, 255, 255))
	dsb.rectangle([0, 4, 63, 13], fill=(62, 42, 38, 255), outline=(16, 12, 18, 255))
	for px in range(0, 64, 16):
		dsb.line([(px, 5), (px, 12)], fill=(28, 18, 20, 255), width=1)
		dsb.rectangle([px + 5, 5, px + 10, 9], fill=(176, 46, 78, 255))
		dsb.rectangle([px + 3, 14, px + 12, 20], fill=(42, 34, 48, 255), outline=(14, 12, 20, 255))
	dsb.line([(0, 13), (63, 13)], fill=(124, 168, 214, 255))
	sb.save(SPRITES_DIR / "nn_sky_bridge_deck.png")

	# 4. Fortified Sky Spire Facade (64x64 tileable)
	sf = Image.new("RGBA", (64, 64), (20, 24, 44, 255))
	dsf = ImageDraw.Draw(sf)
	for rx in (0, 32):
		dsf.rectangle([rx + 2, 4, rx + 29, 28], fill=(28, 34, 60, 255), outline=(12, 14, 24, 255))
		dsf.rectangle([rx + 10, 9, rx + 21, 23], fill=(240, 176, 76, 225), outline=(14, 12, 22, 255))
		dsf.line([(rx + 15, 9), (rx + 15, 23)], fill=(38, 28, 34, 255), width=1)
		dsf.rectangle([rx + 2, 34, rx + 29, 59], fill=(24, 28, 52, 255), outline=(12, 14, 24, 255))
		dsf.rectangle([rx + 11, 39, rx + 20, 53], fill=(176, 44, 78, 225), outline=(18, 10, 18, 255))
	for tx in (0, 31, 63):
		dsf.line([(tx, 0), (tx, 63)], fill=(10, 12, 20, 255), width=2)
	dsf.rectangle([0, 0, 63, 4], fill=(44, 52, 82, 255))
	dsf.rectangle([0, 30, 63, 34], fill=(40, 48, 76, 255))
	sf.save(SPRITES_DIR / "nn_sky_tower_facade.png")


def _draw_swinging_ninja_frame(mode: str) -> Image.Image:
	"""30x36 Swinging Ninja hanging beneath an overhead rope anchored at top center (x=15, y=1).
	Facing RIGHT cleanly (flip_h mirrors). Wields shuriken only (never swords).
	"""
	img = Image.new("RGBA", (30, 36), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (10, 10, 18, 255)
	cowl = (28, 22, 52, 255)
	armor = (44, 34, 78, 255)
	trim = (218, 48, 102, 255)
	trim_hi = (255, 126, 168, 255)
	eye_glow = (255, 82, 138, 255) if mode != "windup" else (255, 228, 102, 255)

	# Rope grip hand raised to top center (connects visually with Line2D rope end!)
	d.rectangle([13, 0, 17, 6], fill=armor, outline=outline)
	d.rectangle([13, 4, 17, 9], fill=trim)

	# Hooded ninja head + twin fluttering headband ribbons
	d.rectangle([10, 8, 19, 16], fill=cowl, outline=outline)
	d.rectangle([10, 10, 19, 12], fill=trim)
	d.rectangle([14, 12, 18, 14], fill=(22, 14, 24, 255))
	d.point((16, 13), fill=eye_glow)
	d.point((17, 13), fill=eye_glow)
	d.line([(9, 11), (3, 13 if mode != "swing" else 10)], fill=trim, width=2)
	d.line([(9, 13), (4, 16 if mode != "swing" else 13)], fill=trim_hi, width=1)

	# Armored torso + sash
	d.rectangle([10, 17, 19, 26], fill=armor, outline=outline)
	d.rectangle([10, 22, 19, 24], fill=trim)

	# Agile bent ninja legs tucked dynamically in mid-air
	if mode == "swing":
		d.rectangle([9, 26, 13, 33], fill=cowl, outline=outline)
		d.rectangle([15, 25, 20, 31], fill=armor, outline=outline)
	else:
		d.rectangle([10, 26, 14, 34], fill=cowl, outline=outline)
		d.rectangle([16, 26, 19, 34], fill=cowl, outline=outline)
	d.point((11, 32 if mode == "swing" else 33), fill=trim_hi)
	d.point((17, 30 if mode == "swing" else 33), fill=trim_hi)

	# Free throwing arm (shuriken star during windup telegraph!)
	if mode == "windup":
		d.rectangle([19, 16, 24, 20], fill=cowl, outline=outline)
		d.ellipse([23, 11, 29, 17], fill=(255, 92, 82, 255), outline=(255, 238, 156, 255))
		d.point((26, 14), fill=(255, 252, 226, 255))
	else:
		d.rectangle([18, 18, 22, 22], fill=cowl, outline=outline)

	return img


def create_stage5_shadow_gauntlet_assets() -> None:
	# 1. Swinging Ninja sprites (30x36)
	_draw_swinging_ninja_frame("idle").save(SPRITES_DIR / "nn_enemy_swinging_idle.png")
	_draw_swinging_ninja_frame("swing").save(SPRITES_DIR / "nn_enemy_swinging_swing.png")
	_draw_swinging_ninja_frame("windup").save(SPRITES_DIR / "nn_enemy_swinging_windup.png")

	# 2. Swinging Blade Trap anchor bracket (20x16) & heavy crescent blade (36x18)
	ab = Image.new("RGBA", (20, 16), (0, 0, 0, 0))
	dab = ImageDraw.Draw(ab)
	dab.rectangle([2, 0, 17, 8], fill=(38, 44, 62, 255), outline=(12, 14, 22, 255))
	dab.ellipse([6, 6, 13, 14], fill=(76, 86, 112, 255), outline=(12, 14, 22, 255))
	dab.rectangle([8, 8, 11, 11], fill=(218, 52, 74, 255))
	ab.save(SPRITES_DIR / "nn_trap_anchor.png")

	bl = Image.new("RGBA", (36, 18), (0, 0, 0, 0))
	dbl = ImageDraw.Draw(bl)
	dbl.polygon([(1, 4), (11, 12), (24, 12), (34, 4), (31, 14), (18, 17), (4, 14)], fill=(142, 162, 190, 255), outline=(16, 18, 28, 255))
	dbl.polygon([(4, 13), (18, 16), (31, 13), (24, 12), (11, 12)], fill=(232, 62, 86, 255))
	dbl.rectangle([14, 1, 21, 9], fill=(56, 62, 82, 255), outline=(14, 16, 24, 255))
	dbl.ellipse([16, 3, 19, 6], fill=(255, 196, 88, 255))
	bl.save(SPRITES_DIR / "nn_trap_blade.png")

	# 3. Fire Vent Nozzle Base (idle & warning) + Flame Pillar Frames (24x54)
	for v_mode in ("idle", "warn"):
		vn = Image.new("RGBA", (28, 16), (0, 0, 0, 0))
		dvn = ImageDraw.Draw(vn)
		rim_col = (255, 152, 54, 255) if v_mode == "warn" else (78, 86, 108, 255)
		core_col = (255, 224, 116, 255) if v_mode == "warn" else (32, 24, 34, 255)
		dvn.polygon([(2, 15), (5, 4), (22, 4), (25, 15)], fill=(38, 40, 56, 255), outline=(12, 12, 20, 255))
		dvn.rectangle([5, 2, 22, 6], fill=rim_col, outline=(14, 12, 20, 255))
		dvn.rectangle([8, 4, 19, 8], fill=core_col)
		if v_mode == "warn":
			dvn.ellipse([6, 0, 10, 3], fill=(255, 208, 92, 240))
			dvn.ellipse([16, 0, 21, 3], fill=(255, 110, 62, 240))
		vn.save(SPRITES_DIR / f"nn_trap_vent_{v_mode}.png")

	for idx in (1, 2):
		fl = Image.new("RGBA", (24, 54), (0, 0, 0, 0))
		dfl = ImageDraw.Draw(fl)
		wob = 0 if idx == 1 else 2
		dfl.polygon(
			[(4, 53), (2 + wob, 32), (6, 12), (12, 1), (18, 14), (22 - wob, 34), (19, 53)],
			fill=(238, 64, 48, 245), outline=(112, 22, 26, 255)
		)
		dfl.polygon(
			[(7, 53), (6 + wob, 34), (12, 10), (17 - wob, 34), (16, 53)],
			fill=(255, 168, 54, 255)
		)
		dfl.polygon([(9, 53), (12, 22), (14, 53)], fill=(255, 244, 178, 255))
		fl.save(SPRITES_DIR / f"nn_trap_fire_{idx}.png")

	# 4. Collapsing Platform Deck (86x20 — intact cracked cedar vs warning glowing fault)
	for c_mode in ("intact", "warn"):
		cp = Image.new("RGBA", (86, 20), (0, 0, 0, 0))
		dcp = ImageDraw.Draw(cp)
		crack = (255, 166, 62, 255) if c_mode == "warn" else (188, 72, 66, 225)
		rim = (255, 204, 112, 255) if c_mode == "warn" else (196, 148, 104, 255)
		dcp.rectangle([0, 2, 85, 14], fill=(86, 52, 38, 255), outline=(18, 12, 14, 255))
		dcp.rectangle([0, 0, 85, 3], fill=(116, 72, 48, 255))
		dcp.line([(0, 0), (85, 0)], fill=rim)
		for sx in range(14, 85, 18):
			dcp.line([(sx, 1), (sx - 2, 13)], fill=(24, 14, 16, 255), width=2)
		# Jagged fault cracks clearly marking unstable beam
		dcp.line([(20, 2), (24, 8), (21, 14)], fill=crack, width=2)
		dcp.line([(44, 1), (41, 7), (46, 13)], fill=crack, width=2)
		dcp.line([(66, 2), (69, 8), (64, 14)], fill=crack, width=2)
		dcp.rectangle([6, 14, 18, 19], fill=(56, 34, 26, 255), outline=(16, 10, 12, 255))
		dcp.rectangle([67, 14, 79, 19], fill=(56, 34, 26, 255), outline=(16, 10, 12, 255))
		cp.save(SPRITES_DIR / f"nn_collapsing_{c_mode}.png")


if __name__ == "__main__":
	import sys
	if "--stage2-only" in sys.argv:
		create_stage2_broken_rooftops_assets()
		print("Ninja Nightmare Stage 2 assets generated cleanly.")
	elif "--stage3-only" in sys.argv:
		create_stage3_lantern_district_assets()
		print("Ninja Nightmare Stage 3 Lantern District assets generated cleanly.")
	elif "--stage4-only" in sys.argv:
		create_stage4_sky_assassins_assets()
		print("Ninja Nightmare Stage 4 Sky Assassins assets generated cleanly.")
	elif "--stage5-only" in sys.argv:
		create_stage5_shadow_gauntlet_assets()
		print("Ninja Nightmare Stage 5 Shadow Gauntlet assets generated cleanly.")
	else:
		create_touch_buttons()
		create_ninja_player()
		create_projectiles()
		create_enemies()
		create_environment_and_props()
		create_stage2_broken_rooftops_assets()
		create_stage3_lantern_district_assets()
		create_stage4_sky_assassins_assets()
		create_stage5_shadow_gauntlet_assets()
		print("Ninja Nightmare Stage 1–5 assets generated cleanly.")
