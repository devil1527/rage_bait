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


def _draw_swift_ninja_frame(mode: str) -> Image.Image:
	"""28x34 World 2 Swift Ninja (Emerald-Jade fast ground shinobi, zero swords)."""
	img = Image.new("RGBA", (28, 34), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (8, 14, 14, 255)
	cloak = (22, 68, 56, 255)
	armor = (30, 98, 76, 255)
	trim = (56, 224, 138, 255)
	trim_hi = (158, 255, 206, 255)
	eye_glow = (128, 255, 192, 255) if mode != "windup" else (255, 224, 96, 255)

	lean_x = 2 if mode in ("run_1", "run_2", "dash") else 0
	lean_y = 1 if mode in ("run_1", "dash") else 0

	# Swept windswept double jade headband tails
	tail_dy = -1 if mode == "run_1" else (1 if mode == "run_2" else 0)
	d.line([(10 + lean_x, 7 + lean_y), (2, 5 + tail_dy)], fill=trim, width=2)
	d.line([(9 + lean_x, 9 + lean_y), (1, 10 + tail_dy)], fill=trim_hi, width=1)
	if mode == "dash":
		d.line([(7, 15), (0, 15)], fill=(56, 224, 138, 165), width=2)
		d.line([(8, 20), (1, 20)], fill=(158, 255, 206, 150), width=1)

	# Agile hooded head
	d.rectangle([10 + lean_x, 5 + lean_y, 20 + lean_x, 12 + lean_y], fill=cloak, outline=outline)
	d.rectangle([10 + lean_x, 6 + lean_y, 20 + lean_x, 7 + lean_y], fill=trim)
	d.rectangle([15 + lean_x, 8 + lean_y, 19 + lean_x, 10 + lean_y], fill=(16, 20, 22, 255))
	d.point((17 + lean_x, 9 + lean_y), fill=eye_glow)
	d.point((18 + lean_x, 9 + lean_y), fill=eye_glow)

	# Lean sprinter torso & jade sash
	d.rectangle([9 + lean_x, 13 + lean_y, 19 + lean_x, 22 + lean_y], fill=armor, outline=outline)
	d.rectangle([9 + lean_x, 19 + lean_y, 19 + lean_x, 21 + lean_y], fill=trim)

	# Throwing arm (extended golden star windup or poised low sprint arm)
	if mode == "windup":
		d.rectangle([16, 9, 22, 13], fill=cloak, outline=outline)
		d.ellipse([21, 6, 27, 12], fill=(255, 114, 72, 255), outline=(255, 232, 146, 255))
		d.point((24, 9), fill=(255, 252, 220, 255))
	else:
		d.rectangle([17 + lean_x, 14 + lean_y, 21 + lean_x, 17 + lean_y], fill=cloak, outline=outline)
		d.rectangle([19 + lean_x, 15 + lean_y, 21 + lean_x, 16 + lean_y], fill=trim_hi)

	# Fast stride legs
	if mode == "run_1":
		d.rectangle([7 + lean_x, 23, 12 + lean_x, 31], fill=cloak, outline=outline)
		d.rectangle([16 + lean_x, 22, 21 + lean_x, 28], fill=armor, outline=outline)
		d.rectangle([6 + lean_x, 30, 11 + lean_x, 33], fill=trim)
	elif mode == "run_2":
		d.rectangle([10 + lean_x, 22, 15 + lean_x, 28], fill=armor, outline=outline)
		d.rectangle([15 + lean_x, 23, 20 + lean_x, 32], fill=cloak, outline=outline)
		d.rectangle([16 + lean_x, 30, 21 + lean_x, 33], fill=trim)
	elif mode == "dash":
		d.rectangle([6 + lean_x, 24, 13 + lean_x, 30], fill=cloak, outline=outline)
		d.rectangle([15 + lean_x, 22, 22 + lean_x, 28], fill=armor, outline=outline)
		d.rectangle([17 + lean_x, 27, 22 + lean_x, 30], fill=trim_hi)
	else:
		d.rectangle([9, 23, 13, 31], fill=cloak, outline=outline)
		d.rectangle([15, 23, 19, 31], fill=cloak, outline=outline)
		d.rectangle([8, 31, 13, 33], fill=trim)
		d.rectangle([15, 31, 19, 33], fill=trim)

	return img


def create_stage6_bamboo_crossing_assets() -> None:
	# 1. Swift Ninja sprites (28x34)
	for mode in ("idle", "run_1", "run_2", "dash", "windup"):
		_draw_swift_ninja_frame(mode).save(SPRITES_DIR / f"nn_enemy_swift_{mode}.png")

	# 2. World 2 Bamboo Forest Night Sky Backdrop (960x540) — deep teal-indigo canopy night + filtered moonbeams
	bg = Image.new("RGBA", (960, 540), (7, 16, 26, 255))
	dbg = ImageDraw.Draw(bg)
	for y in range(540):
		t = y / 539.0
		r = int(8 + 10 * t)
		g = int(18 + 30 * t)
		b = int(30 + 24 * t)
		dbg.line([(0, y), (959, y)], fill=(r, g, b, 255))
	# Alpha-composited glow halo, diagonal bamboo moonbeams & horizon mist
	ov = Image.new("RGBA", (960, 540), (0, 0, 0, 0))
	dov = ImageDraw.Draw(ov)
	dov.ellipse([660, 42, 816, 198], fill=(154, 226, 216, 32))
	for bx in (120, 320, 520, 740):
		dov.polygon([(bx, 0), (bx + 42, 0), (bx - 90, 539), (bx - 138, 539)], fill=(120, 214, 196, 18))
	for my in range(360, 540):
		mt = (my - 360) / 179.0
		alpha = int(52 * mt)
		dov.line([(0, my), (959, my)], fill=(64, 146, 128, alpha))
	bg = Image.alpha_composite(bg, ov)
	dbg = ImageDraw.Draw(bg)
	dbg.ellipse([688, 70, 788, 170], fill=(218, 248, 240, 255))
	dbg.ellipse([706, 86, 728, 108], fill=(182, 224, 216, 255))
	for sx, sy in [(72, 62), (188, 94), (276, 48), (412, 78), (546, 44), (866, 98), (924, 52)]:
		dbg.rectangle([sx, sy, sx + 1, sy + 1], fill=(216, 250, 240, 255))
	bg.save(SPRITES_DIR / "nn_bamboo_sky_bg.png")

	# 3. Far Bamboo Mountain Ridge & Ancient Mountain Shrine Silhouette (960x300)
	far = Image.new("RGBA", (960, 300), (0, 0, 0, 0))
	df = ImageDraw.Draw(far)
	df.polygon(
		[(0, 300), (0, 208), (120, 166), (255, 206), (390, 152), (520, 198), (660, 146), (795, 194), (915, 164), (960, 186), (960, 300)],
		fill=(11, 28, 36, 232),
	)
	# Distant Japanese shrine roof gable at x=255 and pagoda spire at x=660
	sx = 255
	df.rectangle([sx - 34, 174, sx + 34, 214], fill=(14, 34, 42, 242))
	df.polygon([(sx - 48, 174), (sx, 146), (sx + 48, 174), (sx + 40, 180), (sx - 40, 180)], fill=(20, 46, 54, 245))
	df.rectangle([sx - 4, 186, sx + 4, 198], fill=(240, 176, 82, 160))
	px = 660
	for tier, w in enumerate([58, 46, 34]):
		ry = 166 - tier * 24
		df.rectangle([px - w // 3, ry + 8, px + w // 3, ry + 24], fill=(14, 34, 42, 242))
		df.polygon([(px - w // 2, ry + 8), (px, ry), (px + w // 2, ry + 8)], fill=(20, 46, 54, 245))
	# Clustered organic misty bamboo grove silhouettes (clear around distant shrine roofs)
	far_clusters = [
		(22, 92, 4), (30, 74, 5), (54, 110, 4), (92, 86, 5), (104, 102, 3),
		(164, 96, 4), (176, 82, 5), (344, 78, 5), (356, 98, 4), (410, 88, 5),
		(472, 102, 4), (484, 76, 5), (538, 92, 4), (582, 84, 5), (728, 94, 4),
		(740, 74, 5), (792, 104, 4), (846, 84, 5), (860, 98, 4), (912, 88, 5),
	]
	for bx, h_top, bw in far_clusters:
		df.rectangle([bx, h_top, bx + bw, 299], fill=(14, 38, 44, 178))
		for ny in range(h_top + 16, 292, 26):
			df.line([(bx, ny), (bx + bw, ny)], fill=(26, 64, 62, 185))
			if (ny + bx) % 52 < 24:
				df.polygon([(bx + bw, ny), (bx + bw + 10, ny - 4), (bx + bw + 6, ny + 2)], fill=(18, 46, 50, 165))
	far.save(SPRITES_DIR / "nn_bamboo_far.png")

	# 4. Midground Layered Tall Bamboo Forest & Shrine Spirit Mist (480x280)
	mid = Image.new("RGBA", (480, 280), (0, 0, 0, 0))
	dm = ImageDraw.Draw(mid)
	stalks = [
		(18, 10, 8, (16, 48, 44, 232), (28, 76, 66, 235)),
		(46, 0, 11, (20, 62, 52, 240), (38, 102, 82, 240)),
		(96, 18, 7, (14, 42, 40, 225), (26, 70, 62, 230)),
		(146, 0, 10, (18, 56, 48, 238), (34, 94, 76, 238)),
		(198, 26, 8, (15, 45, 42, 228), (28, 76, 66, 232)),
		(254, 0, 12, (22, 68, 56, 242), (42, 112, 88, 242)),
		(308, 14, 8, (16, 48, 44, 230), (28, 80, 68, 232)),
		(356, 0, 10, (19, 58, 50, 238), (36, 98, 78, 238)),
		(404, 22, 8, (15, 45, 42, 226), (26, 74, 64, 230)),
		(446, 0, 11, (21, 64, 54, 240), (38, 104, 82, 240)),
	]
	for sx, sy, w, body_c, hi_c in stalks:
		dm.rectangle([sx, sy, sx + w, 279], fill=body_c)
		dm.rectangle([sx + 1, sy, sx + max(2, w // 3), 279], fill=hi_c)
		for ny in range(sy + 18, 276, 26):
			dm.rectangle([sx - 1, ny, sx + w + 1, ny + 2], fill=(10, 28, 28, 240))
			dm.line([(sx, ny - 1), (sx + w, ny - 1)], fill=(72, 152, 116, 195))
			# Crisp bamboo leaf fronds branching smoothly
			if (ny + sx) % 52 < 26:
				dm.polygon([(sx + w, ny), (sx + w + 18, ny - 6), (sx + w + 12, ny + 2)], fill=hi_c)
				dm.polygon([(sx + w, ny + 2), (sx + w + 14, ny + 8), (sx + w + 8, ny + 10)], fill=body_c)
			else:
				dm.polygon([(sx, ny), (sx - 18, ny - 5), (sx - 11, ny + 3)], fill=hi_c)
	# Distant glowing torii accent & warm paper spirit dots in the bamboo grove
	dm.rectangle([216, 212, 220, 279], fill=(118, 30, 44, 175))
	dm.rectangle([240, 212, 244, 279], fill=(118, 30, 44, 175))
	dm.rectangle([210, 210, 250, 214], fill=(138, 34, 48, 185))
	for fx, fy in [(72, 198), (176, 148), (332, 172), (424, 126)]:
		dm.ellipse([fx, fy, fx + 3, fy + 3], fill=(154, 255, 192, 165))
	mid.save(SPRITES_DIR / "nn_bamboo_mid.png")

	# 5. Walkable Bamboo Bundled Platform Tile (64x28 — top surface at y=0)
	bp = Image.new("RGBA", (64, 28), (0, 0, 0, 0))
	dbp = ImageDraw.Draw(bp)
	dbp.rectangle([0, 2, 63, 21], fill=(24, 62, 48, 255), outline=(10, 20, 18, 255))
	dbp.rectangle([0, 0, 63, 4], fill=(58, 154, 102, 255))
	dbp.line([(0, 0), (63, 0)], fill=(152, 248, 192, 255))
	dbp.line([(0, 1), (63, 1)], fill=(92, 204, 140, 255))
	# Horizontal split bamboo poles + rope bindings + underside cedar girder
	for pole_y in (6, 12, 17):
		dbp.rectangle([0, pole_y, 63, pole_y + 4], fill=(38, 102, 72, 255), outline=(14, 30, 24, 255))
		dbp.line([(0, pole_y), (63, pole_y)], fill=(74, 164, 114, 240))
	for rx in (12, 32, 52):
		dbp.rectangle([rx - 2, 1, rx + 2, 22], fill=(64, 44, 34, 255), outline=(18, 12, 12, 255))
		dbp.line([(rx - 1, 2), (rx - 1, 20)], fill=(156, 114, 78, 220))
	dbp.rectangle([0, 22, 63, 27], fill=(56, 38, 30, 255), outline=(18, 12, 12, 255))
	bp.save(SPRITES_DIR / "nn_bamboo_platform_tile.png")

	# 6. Suspended Bamboo & Cedar Shrine Walkway Bridge (64x22 — top at y=0)
	bb = Image.new("RGBA", (64, 22), (0, 0, 0, 0))
	dbb = ImageDraw.Draw(bb)
	dbb.rectangle([0, 2, 63, 15], fill=(68, 46, 34, 255), outline=(16, 12, 14, 255))
	dbb.rectangle([0, 0, 63, 3], fill=(92, 178, 122, 255))
	dbb.line([(0, 0), (63, 0)], fill=(166, 250, 202, 255))
	for px in range(0, 64, 16):
		dbb.rectangle([px + 1, 3, px + 14, 14], fill=(44, 112, 78, 255), outline=(16, 28, 24, 255))
		dbb.rectangle([px + 6, 15, px + 10, 21], fill=(54, 34, 26, 255))
	dbb.line([(0, 15), (63, 15)], fill=(134, 92, 64, 255))
	bb.save(SPRITES_DIR / "nn_bamboo_bridge.png")

	# 7. Shrine Dark Cedar & Moss Stone Building Facade (128x160 tileable)
	sf = Image.new("RGBA", (128, 160), (14, 22, 28, 255))
	dsf = ImageDraw.Draw(sf)
	for py in range(0, 160, 80):
		dsf.rectangle([0, py, 127, py + 6], fill=(66, 40, 34, 255))
		dsf.rectangle([0, py, 8, py + 79], fill=(58, 34, 30, 255))
		dsf.rectangle([119, py, 127, py + 79], fill=(58, 34, 30, 255))
		# Recessed vertical bamboo lattice + warm amber shrine paper panel in center
		dsf.rectangle([12, py + 12, 115, py + 72], fill=(18, 34, 36, 255), outline=(10, 16, 18, 255))
		for vx in range(18, 114, 10):
			dsf.line([(vx, py + 14), (vx, py + 70)], fill=(28, 60, 52, 235), width=2)
		# Single subtle warm shrine lantern alcove on each section
		ax = 46 if py == 0 else 52
		dsf.rectangle([ax, py + 22, ax + 34, py + 56], fill=(154, 104, 48, 215), outline=(42, 28, 24, 255))
		dsf.rectangle([ax + 6, py + 28, ax + 28, py + 50], fill=(208, 148, 72, 225))
		dsf.line([(ax + 17, py + 22), (ax + 17, py + 56)], fill=(48, 30, 26, 255), width=2)
		dsf.rectangle([10, py + 64, 117, py + 76], fill=(32, 46, 48, 255))  # mossy stone trim base
	sf.save(SPRITES_DIR / "nn_shrine_timber_facade.png")

	# 8. Shrine Vermilion-Lacquered Eave Corner Cap (28x32)
	sec = Image.new("RGBA", (28, 32), (0, 0, 0, 0))
	dsec = ImageDraw.Draw(sec)
	dsec.polygon([(1, 4), (27, 0), (27, 22), (9, 22), (1, 10)], fill=(38, 68, 58, 255), outline=(10, 20, 18, 255))
	dsec.line([(1, 4), (13, 2), (27, 0)], fill=(156, 248, 198, 255), width=2)
	dsec.polygon([(0, 0), (9, 0), (8, 10), (1, 10)], fill=(188, 44, 58, 255), outline=(36, 12, 16, 255))
	dsec.rectangle([10, 22, 27, 28], fill=(66, 40, 32, 255), outline=(22, 12, 12, 255))
	sec.save(SPRITES_DIR / "nn_shrine_eave_cap.png")

	# 9. Ancient Mossy Stone & Banded Bamboo Vertical Retaining Wall (32x64 tileable)
	bpw = Image.new("RGBA", (32, 64), (16, 30, 32, 255))
	dbpw = ImageDraw.Draw(bpw)
	for sy in range(0, 64, 16):
		dbpw.rectangle([1, sy + 1, 30, sy + 14], fill=(30, 54, 54, 255), outline=(12, 18, 22, 255))
		dbpw.line([(2, sy + 2), (29, sy + 2)], fill=(76, 146, 116, 215))
		dbpw.rectangle([4, sy + 11, 16, sy + 14], fill=(42, 92, 68, 195))  # moss strip
	dbpw.line([(0, 0), (0, 63)], fill=(130, 224, 176, 200))
	dbpw.line([(31, 0), (31, 63)], fill=(130, 224, 176, 200))
	bpw.save(SPRITES_DIR / "nn_bamboo_pillar_tall.png")

	# 10. Bamboo Cover Barricade for Shadow Ambushers (26x26)
	bc = Image.new("RGBA", (26, 26), (0, 0, 0, 0))
	dbc = ImageDraw.Draw(bc)
	for bx in (2, 8, 14, 20):
		dbc.rectangle([bx, 1, bx + 5, 25], fill=(42, 120, 82, 255), outline=(10, 22, 18, 255))
		dbc.line([(bx + 1, 2), (bx + 1, 24)], fill=(104, 208, 142, 255))
		dbc.line([(bx, 10), (bx + 5, 10)], fill=(16, 40, 32, 255))
		dbc.line([(bx, 19), (bx + 5, 19)], fill=(16, 40, 32, 255))
	# Diagonal rope & crimson shrine talisman band
	dbc.rectangle([1, 6, 24, 9], fill=(166, 122, 74, 255), outline=(36, 22, 14, 255))
	dbc.rectangle([1, 17, 24, 20], fill=(166, 122, 74, 255), outline=(36, 22, 14, 255))
	dbc.rectangle([10, 10, 15, 16], fill=(214, 48, 72, 255), outline=(32, 12, 18, 255))
	bc.save(SPRITES_DIR / "nn_bamboo_cover_wall.png")

	# 11. Decorative Bamboo Grove Background Stalk Prop (28x160 tileable vertically)
	bs = Image.new("RGBA", (28, 160), (0, 0, 0, 0))
	dbs = ImageDraw.Draw(bs)
	dbs.rectangle([10, 0, 17, 159], fill=(28, 86, 62, 255), outline=(10, 26, 22, 255))
	dbs.rectangle([11, 0, 13, 159], fill=(64, 158, 112, 240))
	for ny in range(18, 158, 32):
		dbs.rectangle([9, ny, 18, ny + 2], fill=(14, 38, 32, 255))
		dbs.line([(10, ny - 1), (17, ny - 1)], fill=(116, 214, 156, 235))
		if (ny // 32) % 2 == 0:
			dbs.polygon([(18, ny), (27, ny - 8), (24, ny + 2)], fill=(48, 136, 94, 235))
			dbs.polygon([(18, ny + 2), (26, ny + 6), (22, ny + 10)], fill=(34, 98, 70, 225))
		else:
			dbs.polygon([(10, ny), (1, ny - 7), (4, ny + 3)], fill=(48, 136, 94, 235))
	bs.save(SPRITES_DIR / "nn_bamboo_stalk_prop.png")

	# 12. Traditional Carved Stone Toro Shrine Lantern (28x44)
	sl = Image.new("RGBA", (28, 44), (0, 0, 0, 0))
	dsl = ImageDraw.Draw(sl)
	dsl.rectangle([6, 38, 21, 43], fill=(48, 62, 66, 255), outline=(14, 20, 24, 255))
	dsl.rectangle([10, 25, 17, 38], fill=(56, 72, 76, 255), outline=(14, 20, 24, 255))
	dsl.rectangle([6, 22, 21, 25], fill=(68, 88, 90, 255), outline=(14, 20, 24, 255))
	dsl.rectangle([8, 11, 19, 22], fill=(44, 58, 62, 255), outline=(14, 20, 24, 255))
	dsl.rectangle([10, 13, 17, 20], fill=(255, 198, 82, 255))
	dsl.rectangle([12, 15, 15, 18], fill=(255, 246, 188, 255))
	dsl.polygon([(2, 11), (14, 2), (25, 11)], fill=(66, 86, 88, 255), outline=(14, 20, 24, 255))
	dsl.rectangle([12, 0, 15, 3], fill=(92, 128, 122, 255))
	# Subtle moss accent on stone cap
	dsl.line([(5, 9), (11, 4)], fill=(66, 146, 98, 235), width=2)
	sl.save(SPRITES_DIR / "nn_stone_lantern.png")

	# 13. Ornamental Shrine Torii Gate Background Prop (96x84)
	tb = Image.new("RGBA", (96, 84), (0, 0, 0, 0))
	dtb = ImageDraw.Draw(tb)
	shrine_red = (156, 34, 48, 232)
	shrine_hi = (212, 58, 72, 240)
	dtb.rectangle([18, 18, 26, 83], fill=shrine_red, outline=(28, 10, 14, 255))
	dtb.rectangle([70, 18, 78, 83], fill=shrine_red, outline=(28, 10, 14, 255))
	dtb.rectangle([14, 74, 30, 83], fill=(28, 32, 42, 255))
	dtb.rectangle([66, 74, 82, 83], fill=(28, 32, 42, 255))
	dtb.rectangle([12, 28, 84, 34], fill=shrine_red, outline=(28, 10, 14, 255))
	dtb.rectangle([44, 16, 52, 29], fill=(224, 182, 76, 255), outline=(28, 16, 12, 255))
	dtb.polygon([(2, 8), (48, 2), (94, 8), (88, 16), (8, 16)], fill=(28, 34, 48, 255), outline=(136, 224, 186, 230))
	dtb.rectangle([10, 15, 86, 19], fill=shrine_hi)
	tb.save(SPRITES_DIR / "nn_shrine_torii_bg.png")


def _draw_teleporter_frame(mode: str) -> Image.Image:
	"""28x36 Supernatural Shadow Teleporter shinobi (obsidian shadow + crimson/violet aura)."""
	img = Image.new("RGBA", (28, 36), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (10, 6, 16, 255)
	shadow = (22, 14, 34, 245 if mode != "appear" else 195)
	mantle = (42, 20, 64, 255)
	crimson = (242, 46, 98, 255)
	violet = (188, 92, 255, 255)
	eye_col = (255, 228, 110, 255) if mode == "windup" else ((220, 128, 255, 255) if mode == "prepare" else (255, 68, 126, 255))

	# Outer supernatural vortex aura in prepare/appear modes
	if mode == "prepare":
		d.ellipse([2, 2, 25, 33], outline=violet, width=2)
		d.ellipse([4, 6, 23, 29], outline=crimson, width=1)
	elif mode == "appear":
		d.arc([3, 3, 24, 32], start=20, end=200, fill=violet, width=2)
		d.arc([5, 6, 22, 29], start=190, end=350, fill=crimson, width=1)

	# Trailing spectral scarf & jagged shadow hem
	d.line([(10, 8), (3, 5 if mode != "prepare" else 10)], fill=crimson, width=2)
	d.line([(9, 10), (2, 11)], fill=violet, width=1)

	# Masked horned/peaked supernatural shadow hood
	d.polygon([(8, 13), (10, 4), (18, 4), (20, 13)], fill=shadow, outline=outline)
	d.rectangle([10, 6, 18, 8], fill=crimson)
	d.rectangle([14, 9, 19, 11], fill=(14, 8, 20, 255))
	d.point((16, 10), fill=eye_col)
	d.point((18, 10), fill=eye_col)

	# Shadow cloak torso + glowing mystic sigil core
	d.rectangle([8, 14, 19, 25], fill=shadow, outline=outline)
	d.rectangle([9, 15, 18, 23], fill=mantle)
	d.rectangle([12, 16, 15, 20], fill=violet if mode == "prepare" else crimson)
	d.point((13, 18), fill=(255, 212, 245, 255))

	# Throwing arm or channeling pose
	if mode == "windup":
		d.rectangle([17, 10, 22, 14], fill=shadow, outline=outline)
		d.ellipse([21, 7, 27, 13], fill=crimson, outline=(255, 236, 178, 255))
		d.point((24, 10), fill=(255, 250, 230, 255))
	elif mode == "prepare":
		d.rectangle([6, 13, 10, 19], fill=mantle, outline=violet)
		d.rectangle([18, 13, 22, 19], fill=mantle, outline=violet)
	else:
		d.rectangle([17, 15, 21, 18], fill=mantle, outline=outline)
		d.point((20, 16), fill=violet)

	# Wispy floating shadow robe tails (clear separation from floor & platforms)
	d.polygon([(8, 25), (11, 34), (13, 27), (16, 35), (19, 25)], fill=shadow, outline=outline)
	d.line([(10, 28), (11, 33)], fill=violet, width=1)
	d.line([(16, 28), (16, 34)], fill=crimson, width=1)
	return img


def create_stage6_redesign_assets() -> None:
	# 1. Shadow Teleporter states (28x36)
	for mode in ("appear", "exposed", "windup", "prepare"):
		_draw_teleporter_frame(mode).save(SPRITES_DIR / f"nn_enemy_teleporter_{mode}.png")

	# 2. Shadow Smoke Burst puff (34x34)
	sm = Image.new("RGBA", (34, 34), (0, 0, 0, 0))
	dsm = ImageDraw.Draw(sm)
	dsm.ellipse([4, 4, 29, 29], fill=(48, 22, 74, 210), outline=(188, 92, 255, 235), width=2)
	dsm.ellipse([8, 8, 25, 25], fill=(92, 26, 98, 225), outline=(242, 46, 98, 230), width=1)
	dsm.ellipse([13, 13, 20, 20], fill=(255, 168, 232, 240))
	sm.save(SPRITES_DIR / "nn_enemy_teleporter_smoke.png")

	# 3. Teleport Destination Clue Marker (32x32 glowing crimson-violet ripple glyph)
	cl = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
	dcl = ImageDraw.Draw(cl)
	dcl.ellipse([2, 6, 29, 29], outline=(188, 92, 255, 235), width=2)
	dcl.ellipse([6, 10, 25, 25], outline=(242, 46, 98, 245), width=2)
	dcl.polygon([(16, 1), (19, 10), (16, 19), (13, 10)], fill=(242, 62, 128, 210), outline=(255, 214, 248, 235))
	dcl.ellipse([13, 15, 18, 20], fill=(255, 220, 252, 245))
	cl.save(SPRITES_DIR / "nn_teleporter_clue.png")

	# 4. Rolling Bamboo Log (32x32 end-grain cut bamboo log with clear rotation spokes & jade trim)
	lg = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
	dlg = ImageDraw.Draw(lg)
	dlg.ellipse([1, 1, 30, 30], fill=(32, 102, 68, 255), outline=(10, 20, 18, 255), width=2)
	dlg.ellipse([3, 3, 28, 28], outline=(112, 228, 156, 255), width=2)
	dlg.ellipse([6, 6, 25, 25], fill=(164, 126, 74, 255), outline=(42, 28, 18, 255), width=2)
	dlg.ellipse([11, 11, 20, 20], fill=(78, 52, 32, 255), outline=(228, 192, 120, 245), width=1)
	dlg.line([(16, 2), (16, 29)], fill=(38, 24, 16, 220), width=2)
	dlg.line([(2, 16), (29, 16)], fill=(38, 24, 16, 220), width=2)
	dlg.rectangle([14, 2, 17, 6], fill=(238, 66, 86, 255))
	dlg.rectangle([14, 25, 17, 29], fill=(255, 214, 96, 255))
	lg.save(SPRITES_DIR / "nn_rolling_log.png")

	# 5. Rolling Log Entry Warning Icon (24x24 amber-crimson hazard cue)
	lw = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
	dlw = ImageDraw.Draw(lw)
	dlw.polygon([(12, 1), (23, 21), (1, 21)], fill=(224, 48, 68, 245), outline=(255, 214, 112, 255))
	dlw.rectangle([11, 7, 13, 14], fill=(255, 246, 198, 255))
	dlw.rectangle([11, 16, 13, 18], fill=(255, 246, 198, 255))
	lw.save(SPRITES_DIR / "nn_log_warning.png")


def _draw_archer_frame(mode: str) -> Image.Image:
	"""28x36 Bamboo Archer with braided bamboo hat (kasa), dark emerald kimono & Yumi bow."""
	img = Image.new("RGBA", (28, 36), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (10, 14, 18, 255)
	cloak = (24, 58, 44, 255)
	cloak_hi = (52, 118, 84, 255)
	crimson = (218, 48, 72, 255)
	hat_body = (164, 132, 74, 255)
	hat_hi = (218, 186, 116, 255)
	mask = (18, 26, 32, 255)
	eye_col = (255, 218, 92, 255) if mode in ("aim", "detect") else (246, 98, 124, 255)

	# Trailing crimson archer sash
	d.line([(8, 14), (2, 11 if mode != "aim" else 13)], fill=crimson, width=2)

	# Legs (clear patrol stride vs planted aim stance)
	if mode == "patrol_1":
		d.rectangle([8, 26, 11, 34], fill=mask, outline=outline)
		d.rectangle([14, 26, 17, 33], fill=mask, outline=outline)
		d.rectangle([15, 32, 19, 34], fill=crimson)
	elif mode == "patrol_2":
		d.rectangle([7, 26, 10, 33], fill=mask, outline=outline)
		d.rectangle([15, 26, 18, 34], fill=mask, outline=outline)
		d.rectangle([7, 32, 11, 34], fill=crimson)
	else:
		d.rectangle([8, 26, 11, 34], fill=mask, outline=outline)
		d.rectangle([15, 26, 18, 34], fill=mask, outline=outline)

	# Quiver slung at back with feathered arrow fletchings
	d.rectangle([5, 13, 8, 23], fill=(92, 54, 34, 255), outline=outline)
	d.point((5, 11), fill=(246, 252, 232, 255))
	d.point((7, 10), fill=crimson)

	# Body tunic & crimson belt sash
	d.rectangle([8, 14, 18, 26], fill=cloak, outline=outline)
	d.rectangle([10, 15, 15, 22], fill=cloak_hi)
	d.rectangle([8, 22, 18, 24], fill=crimson)

	# Masked head + glowing eye beneath distinct conical bamboo war hat (kasa)
	d.rectangle([10, 8, 17, 14], fill=mask, outline=outline)
	d.point((15, 11), fill=eye_col)
	d.point((17, 11), fill=eye_col)
	d.polygon([(3, 9), (13, 1), (24, 9), (21, 10), (6, 10)], fill=hat_body, outline=outline)
	d.line([(6, 7), (13, 2), (20, 7)], fill=hat_hi, width=1)
	d.rectangle([9, 8, 18, 9], fill=crimson)

	# Japanese Yumi bow + draw animation
	bow_wood = (176, 116, 54, 255)
	bow_hi = (232, 174, 98, 255)
	if mode == "aim":
		# Extended curved bow in front (x=21..25) + taut bowstring & glowing crimson-tipped arrow
		d.arc([16, 4, 26, 30], start=-72, end=72, fill=bow_wood, width=2)
		d.arc([17, 5, 25, 29], start=-55, end=55, fill=bow_hi, width=1)
		d.line([(20, 6), (13, 17), (20, 28)], fill=(238, 232, 198, 240), width=1)
		d.line([(13, 17), (26, 17)], fill=(242, 234, 178, 255), width=1)
		d.polygon([(24, 15), (27, 17), (24, 19)], fill=(255, 76, 108, 255))
		d.rectangle([17, 16, 19, 18], fill=cloak_hi)
	elif mode == "detect":
		# Bow raised ready, alert stance
		d.arc([14, 5, 24, 29], start=-70, end=70, fill=bow_wood, width=2)
		d.line([(18, 7), (18, 27)], fill=(224, 218, 186, 220), width=1)
		d.rectangle([16, 15, 21, 18], fill=cloak_hi, outline=outline)
	elif mode == "recover":
		# Post-release extended arm, relaxing bow
		d.arc([15, 8, 24, 30], start=-65, end=65, fill=bow_wood, width=2)
		d.line([(18, 10), (19, 28)], fill=(210, 206, 176, 195), width=1)
		d.rectangle([16, 16, 22, 19], fill=cloak, outline=outline)
	else:
		# Patrol: angled lowered bow across body
		d.arc([11, 10, 21, 31], start=-65, end=65, fill=bow_wood, width=2)
		d.line([(16, 11), (16, 29)], fill=(208, 202, 174, 185), width=1)
		d.rectangle([14, 16, 18, 20], fill=cloak_hi, outline=outline)

	return img


def create_stage7_bamboo_archer_assets() -> None:
	for mode in ("patrol_1", "patrol_2", "detect", "aim", "recover"):
		_draw_archer_frame(mode).save(SPRITES_DIR / f"nn_enemy_archer_{mode}.png")

	# Curved bamboo arrow projectile (22x10, right-facing for tangent rotation)
	ar = Image.new("RGBA", (22, 10), (0, 0, 0, 0))
	dar = ImageDraw.Draw(ar)
	# Crisp dark shadow halo for high contrast against sky and wood
	dar.line([(2, 5), (19, 5)], fill=(14, 10, 18, 240), width=4)
	# Bamboo/feather fletching
	dar.polygon([(1, 1), (7, 4), (1, 4)], fill=(126, 238, 168, 255))
	dar.polygon([(1, 8), (7, 5), (1, 5)], fill=(126, 238, 168, 255))
	dar.line([(2, 2), (5, 4)], fill=(238, 255, 242, 255), width=1)
	# Shaft
	dar.line([(3, 4), (16, 4)], fill=(224, 186, 112, 255), width=1)
	dar.line([(3, 5), (16, 5)], fill=(172, 128, 68, 255), width=1)
	# Crimson-gold broadhead spear tip
	dar.polygon([(15, 1), (21, 4), (21, 5), (15, 8)], fill=(248, 56, 88, 255), outline=(255, 224, 132, 255))
	dar.point((19, 4), fill=(255, 248, 210, 255))
	ar.save(SPRITES_DIR / "nn_enemy_arrow.png")


def _draw_mimic_frame(mode: str) -> Image.Image:
	"""28x38 Bamboo Mimic disguised as a lashed bamboo shrine cluster, bursting open into a supernatural spirit."""
	img = Image.new("RGBA", (28, 38), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (10, 16, 14, 255)
	bamboo = (38, 112, 76, 255)
	bamboo_hi = (98, 198, 136, 255)
	bamboo_dark = (22, 62, 46, 255)
	rope = (164, 122, 72, 255)
	crimson = (242, 44, 86, 255)
	glow_core = (255, 92, 136, 255)
	amber = (255, 224, 102, 255)
	spirit = (28, 14, 32, 255)

	if mode == "disguised":
		# Natural-looking 3-stalk lashed bamboo shrine bundle with subtle crimson seam & tiny eyes clue
		for bx in (5, 11, 17):
			d.rectangle([bx, 5 if bx == 11 else 8, bx + 5, 36], fill=bamboo, outline=outline)
			d.line([(bx + 1, 6 if bx == 11 else 9), (bx + 1, 35)], fill=bamboo_hi, width=1)
			d.line([(bx, 16), (bx + 5, 16)], fill=bamboo_dark, width=1)
			d.line([(bx, 27), (bx + 5, 27)], fill=bamboo_dark, width=1)
		# Small natural leaves at top edge
		d.polygon([(5, 9), (1, 5), (6, 4)], fill=bamboo_hi)
		d.polygon([(22, 10), (26, 5), (21, 5)], fill=bamboo)
		# Cedar/rope bands
		d.rectangle([4, 12, 23, 14], fill=rope, outline=(36, 24, 16, 255))
		d.rectangle([4, 28, 23, 30], fill=rope, outline=(36, 24, 16, 255))
		# Subtle observation clue: faint crimson talisman seam + tiny glowing amber-red eyes in the center split
		d.line([(13, 16), (13, 25)], fill=(192, 34, 62, 215), width=1)
		d.point((12, 19), fill=(255, 86, 112, 220))
		d.point((15, 19), fill=(255, 86, 112, 220))
	elif mode == "detect":
		# Stalks shudder slightly outward, bright crimson crack & awakened eyes glowing
		for bx, top_y in ((4, 8), (11, 4), (18, 8)):
			d.rectangle([bx, top_y, bx + 5, 36], fill=bamboo, outline=outline)
			d.line([(bx + 1, top_y + 1), (bx + 1, 35)], fill=bamboo_hi, width=1)
		d.rectangle([9, 14, 18, 26], fill=spirit, outline=crimson)
		d.line([(13, 15), (13, 25)], fill=crimson, width=2)
		d.rectangle([10, 17, 12, 19], fill=amber)
		d.rectangle([15, 17, 17, 19], fill=amber)
		d.rectangle([4, 28, 23, 30], fill=rope, outline=(36, 24, 16, 255))
	elif mode == "hide":
		# Shell snapping shut with lingering violet-crimson seam sparks
		for bx in (5, 11, 17):
			d.rectangle([bx, 7, bx + 5, 36], fill=bamboo_dark, outline=outline)
			d.line([(bx + 1, 8), (bx + 1, 35)], fill=bamboo, width=1)
		d.rectangle([4, 13, 23, 15], fill=rope, outline=(36, 24, 16, 255))
		d.rectangle([4, 28, 23, 30], fill=rope, outline=(36, 24, 16, 255))
		d.line([(13, 15), (13, 26)], fill=(182, 54, 116, 200), width=1)
	else:
		# Hostile open spirit form ("reveal", "attack", "exposed")
		# Splayed outer bamboo shell wings framing dark crimson-lit forest spirit!
		wing_spread = 1 if mode == "reveal" else 0
		d.polygon([(0 + wing_spread, 4), (7, 8), (6, 35), (1 + wing_spread, 34)], fill=bamboo, outline=outline)
		d.polygon([(27 - wing_spread, 4), (20, 8), (21, 35), (26 - wing_spread, 34)], fill=bamboo, outline=outline)
		d.line([(2 + wing_spread, 6), (3 + wing_spread, 33)], fill=bamboo_hi, width=1)
		d.line([(25 - wing_spread, 6), (24 - wing_spread, 33)], fill=bamboo_hi, width=1)
		# Dark supernatural body cavity
		d.rectangle([6, 8, 21, 35], fill=spirit, outline=crimson)
		# Top jagged bamboo crown / horns
		d.polygon([(7, 9), (10, 1), (13, 8)], fill=bamboo_dark, outline=crimson)
		d.polygon([(14, 8), (17, 1), (20, 9)], fill=bamboo_dark, outline=crimson)
		# Glowing fierce spirit eyes
		eye_fill = amber if mode == "attack" else glow_core
		d.rectangle([9, 12, 12, 15], fill=eye_fill)
		d.rectangle([16, 12, 19, 15], fill=eye_fill)
		# Exposed pulsing crimson core / jaw teeth
		if mode == "exposed":
			d.ellipse([9, 18, 19, 29], fill=crimson, outline=amber, width=1)
			d.ellipse([12, 21, 16, 26], fill=(255, 228, 238, 255))
		elif mode == "attack":
			d.polygon([(8, 19), (20, 19), (22, 26), (14, 24), (6, 26)], fill=crimson, outline=amber)
			d.polygon([(16, 20), (27, 22), (16, 25)], fill=(255, 218, 118, 255))
		else:
			d.ellipse([10, 19, 17, 27], fill=(192, 32, 74, 255), outline=glow_core, width=1)
		# Grounded bamboo pedestal base
		d.rectangle([5, 33, 22, 37], fill=rope, outline=(28, 18, 12, 255))
	return img


def create_stage8_living_forest_assets() -> None:
	for mode in ("disguised", "detect", "reveal", "attack", "exposed", "hide"):
		_draw_mimic_frame(mode).save(SPRITES_DIR / f"nn_enemy_mimic_{mode}.png")


def create_stage9_rope_bridge_assets() -> None:
	# 1. Intact suspended rope-bridge plank (44x14)
	img = Image.new("RGBA", (44, 14), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (16, 18, 26, 255)
	cedar = (118, 76, 46, 255)
	cedar_hi = (166, 118, 74, 255)
	cedar_dark = (72, 44, 26, 255)
	rope = (196, 154, 92, 255)
	rope_dark = (122, 88, 48, 255)
	moss = (64, 156, 108, 255)

	d.rectangle([1, 2, 42, 11], fill=cedar, outline=outline)
	d.line([(2, 3), (41, 3)], fill=cedar_hi, width=1)
	d.line([(2, 10), (41, 10)], fill=cedar_dark, width=1)
	# Plank wood grain slats
	for gx in (10, 21, 32):
		d.line([(gx, 3), (gx, 10)], fill=cedar_dark, width=1)
	# Subtle moss tufts on outer edges
	d.rectangle([2, 2, 6, 3], fill=moss)
	d.rectangle([37, 2, 41, 3], fill=moss)
	# Hemp rope wraps binding the plank ends
	for rx in (4, 36):
		d.rectangle([rx, 1, rx + 3, 12], fill=rope, outline=rope_dark)
		d.line([(rx + 1, 2), (rx + 1, 11)], fill=(232, 198, 132, 255), width=1)
	img.save(SPRITES_DIR / "nn_rope_plank.png")

	# 2. Warning/cracking unstable plank (44x14) with glowing crimson/amber split seams
	warn = img.copy()
	dw = ImageDraw.Draw(warn)
	crimson = (244, 48, 88, 255)
	amber = (255, 214, 92, 255)
	dw.rectangle([1, 2, 42, 11], outline=crimson)
	dw.line([(16, 3), (19, 6), (17, 10)], fill=crimson, width=2)
	dw.line([(26, 3), (24, 7), (28, 10)], fill=amber, width=1)
	dw.line([(17, 4), (18, 6)], fill=amber, width=1)
	warn.save(SPRITES_DIR / "nn_rope_plank_warn.png")

	# 3. Suspended rope-bridge timber anchor post (18x56)
	post = Image.new("RGBA", (18, 56), (0, 0, 0, 0))
	dp = ImageDraw.Draw(post)
	lacquer = (176, 38, 62, 255)
	lacquer_hi = (232, 74, 102, 255)
	# Vertical post beam
	dp.rectangle([4, 6, 13, 55], fill=cedar_dark, outline=outline)
	dp.line([(5, 7), (5, 54)], fill=cedar, width=2)
	dp.line([(6, 7), (6, 54)], fill=cedar_hi, width=1)
	# Post cap & crimson shrine band
	dp.rectangle([2, 3, 15, 7], fill=lacquer, outline=outline)
	dp.line([(3, 4), (14, 4)], fill=lacquer_hi, width=1)
	dp.rectangle([4, 14, 13, 17], fill=lacquer, outline=outline)
	# Coiled hemp rope knot around top & lower tie
	for ry in (9, 25):
		dp.rectangle([3, ry, 14, ry + 4], fill=rope, outline=rope_dark)
		dp.line([(4, ry + 1), (13, ry + 1)], fill=(236, 202, 138, 255), width=1)
		dp.line([(4, ry + 3), (13, ry + 3)], fill=rope_dark, width=1)
	post.save(SPRITES_DIR / "nn_rope_post.png")


def _draw_dragon_ninja_frame(mode: str) -> Image.Image:
	"""42x51 (exact 1.5x scale of the 28x34 playable ninja) corrupted Dragon Ninja boss.
	Built directly from the playable shinobi's silhouette, cowl, scarf, back scabbard,
	diagonal chest trim, obi, and stance proportions — darker obsidian armor, subtle swept
	dragon-crest headband accents, glowing crimson eyes, and supernatural energy wisps.
	Faces RIGHT (+X) to match NinjaEnemyBase._update_facing() flip_h convention.
	"""
	img = Image.new("RGBA", (42, 51), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Corrupted shadow-dragon shinobi palette (distinctly darker/stronger than player, readable on dark backdrop)
	body_dark = (20, 18, 36, 255)
	body_mid = (36, 26, 54, 255)
	body_hi = (78, 44, 88, 255)
	outline = (8, 6, 16, 255)
	trim_col = (232, 42, 82, 255)
	trim_hi = (255, 118, 96, 255)
	scarf_col = (208, 24, 62, 255)
	scarf_hi = (255, 92, 112, 255)
	gold = (242, 194, 82, 255)
	skin = (212, 160, 138, 255)
	eye_glow = (255, 52, 76, 255)
	eye_core = (255, 232, 214, 255)

	if mode == "hurt":
		body_dark = (236, 210, 226, 255)
		body_mid = (252, 234, 242, 255)
		body_hi = (255, 255, 255, 255)
		trim_col = (255, 92, 128, 255)
		scarf_col = (255, 108, 138, 255)
		scarf_hi = (255, 230, 236, 255)
	elif mode == "enraged":
		body_dark = (30, 12, 34, 255)
		body_mid = (58, 20, 44, 255)
		body_hi = (128, 38, 76, 255)
		trim_col = (255, 62, 88, 255)
		trim_hi = (255, 204, 92, 255)
		eye_glow = (255, 216, 86, 255)
		eye_core = (255, 252, 232, 255)

	# Supernatural aura wisps behind silhouette (keeps crisp ninja silhouette primary)
	if mode == "enraged":
		d.polygon([(14, 18), (4, 8), (11, 24), (3, 36), (14, 34)], fill=(224, 32, 72, 120))
		d.polygon([(28, 18), (38, 7), (31, 23), (39, 36), (28, 34)], fill=(255, 142, 68, 110))
		d.polygon([(17, 7), (21, 0), (26, 7), (29, 2), (31, 10)], fill=(255, 76, 98, 150))
		d.arc([4, 6, 38, 48], start=130, end=230, fill=(255, 198, 86, 195), width=2)
		d.arc([4, 6, 38, 48], start=310, end=50, fill=(255, 78, 108, 195), width=2)
	elif mode == "windup":
		d.arc([6, 8, 37, 45], start=145, end=355, fill=(255, 176, 72, 190), width=2)
		d.line([(8, 26), (13, 18)], fill=(255, 86, 108, 180), width=1)
		d.line([(34, 24), (29, 16)], fill=(255, 212, 92, 180), width=1)
	elif mode == "fly":
		# Sleek swept shadow-energy wing wisps (keeps ninja silhouette primary)
		d.polygon([(17, 22), (2, 11), (6, 24), (15, 28)], fill=(48, 16, 46, 215), outline=trim_col)
		d.polygon([(15, 25), (1, 22), (5, 31), (14, 31)], fill=(138, 28, 66, 175), outline=trim_hi)
		d.line([(4, 14), (14, 24)], fill=trim_hi, width=1)
		d.arc([5, 6, 37, 42], start=165, end=340, fill=(255, 78, 108, 175), width=2)

	by = 0
	if mode == "windup":
		by = 3
	elif mode == "fly":
		by = -2
	elif mode == "defeat":
		by = 10

	hx = 2 if mode in ("slash", "throw") else (1 if mode == "windup" else 0)
	tx = 2 if mode in ("slash", "throw") else 0

	# Back katana scabbard (same diagonal silhouette as player, dragon-gold hilt clearly visible above scarf!)
	d.line([(8, 11 + by), (27, 33 + by)], fill=(26, 22, 38, 255), width=4)
	d.line([(5, 6 + by), (11, 13 + by)], fill=gold, width=3)
	d.line([(4, 5 + by), (6, 8 + by)], fill=trim_hi, width=2)

	# Trailing twin-tail crimson dragon scarf (slightly lower so back katana hilt peeks out cleanly)
	if mode == "defeat":
		d.line([(16 + hx, 12 + by), (5, 23 + by)], fill=scarf_col, width=3)
		d.line([(14 + hx, 15 + by), (4, 29 + by)], fill=scarf_hi, width=2)
	elif mode in ("throw", "slash"):
		d.line([(16 + hx, 11 + by), (2, 10 + by)], fill=scarf_col, width=3)
		d.line([(15 + hx, 14 + by), (3, 15 + by)], fill=scarf_hi, width=2)
	elif mode == "fly":
		d.line([(16, 12 + by), (2, 18 + by)], fill=scarf_col, width=3)
		d.line([(14, 15 + by), (2, 24 + by)], fill=scarf_hi, width=2)
	else:
		dy_s = -2 if mode == "enraged" else 0
		d.line([(15 + hx, 11 + by), (4, 14 + dy_s + by)], fill=scarf_col, width=3)
		d.line([(14 + hx, 14 + by), (2, 19 + dy_s + by)], fill=scarf_hi, width=2)

	# Shinobi cowl & head (exact 1.5x player head: x=15..28, y=5..18)
	d.rectangle([15 + hx, 5 + by, 28 + hx, 18 + by], fill=body_dark, outline=outline)
	d.line([(16 + hx, 6 + by), (27 + hx, 6 + by)], fill=body_hi, width=1)
	d.line([(27 + hx, 6 + by), (27 + hx, 17 + by)], fill=body_hi, width=1)
	# Swept-back subtle dragon-crest headband fins (keeps ninja cowl silhouette unmistakable!)
	d.polygon([(16 + hx, 8 + by), (10 + hx, max(0, 3 + by)), (18 + hx, 7 + by)], fill=trim_col, outline=outline)
	d.polygon([(22 + hx, 6 + by), (19 + hx, max(0, 1 + by)), (25 + hx, 6 + by)], fill=gold, outline=outline)
	d.line([(12 + hx, max(0, 4 + by)), (17 + hx, 7 + by)], fill=gold, width=1)
	# Crimson dragon headband across brow
	d.rectangle([15 + hx, 8 + by, 28 + hx, 11 + by], fill=scarf_col)
	d.line([(16 + hx, 9 + by), (27 + hx, 9 + by)], fill=trim_hi, width=1)
	# Visor eye slit matching player proportion + glowing crimson eyes + tiny energy trail
	d.rectangle([20 + hx, 12 + by, 27 + hx, 15 + by], fill=(22, 14, 28, 255))
	d.rectangle([21 + hx, 12 + by, 23 + hx, 14 + by], fill=skin)
	d.rectangle([23 + hx, 13 + by, 26 + hx, 14 + by], fill=eye_glow)
	d.point((25 + hx, 13 + by), fill=eye_core)
	d.line([(17 + hx, 13 + by), (22 + hx, 13 + by)], fill=(255, 58, 86, 175), width=1)

	# Nimble shinobi torso + diagonal crimson energy strap + crimson-gold waist obi
	d.rectangle([15 + tx, 19 + by, 27 + tx, 33 + by], fill=body_mid, outline=outline)
	d.line([(16 + tx, 20 + by), (16 + tx, 29 + by)], fill=body_hi, width=1)
	d.line([(17 + tx, 20 + by), (25 + tx, 29 + by)], fill=trim_col, width=2)
	d.line([(18 + tx, 20 + by), (25 + tx, 28 + by)], fill=trim_hi, width=1)
	d.rectangle([15 + tx, 30 + by, 27 + tx, 33 + by], fill=scarf_col, outline=outline)
	d.rectangle([20 + tx, 31 + by, 23 + tx, 32 + by], fill=gold)

	# Arms & pose-specific energy action
	if mode == "throw":
		# Extended horizontal shuriken release matching playable ninja throw pose
		d.rectangle([11, 21 + by, 17, 25 + by], fill=body_dark, outline=outline)
		d.rectangle([24, 19 + by, 35, 24 + by], fill=body_mid, outline=outline)
		d.rectangle([33, 19 + by, 37, 24 + by], fill=skin)
		# Glowing crimson dragon-star projectile
		d.polygon([(38, 17 + by), (40, 21 + by), (41, 21 + by), (39, 25 + by), (36, 22 + by)], fill=trim_hi, outline=gold)
		d.line([(29, 18 + by), (40, 18 + by)], fill=(255, 196, 118, 255), width=1)
	elif mode == "slash":
		# Drawn katana sweeping blazing crimson-gold crescent forward
		d.rectangle([11, 21 + by, 17, 25 + by], fill=body_dark, outline=outline)
		d.rectangle([24, 20 + by, 33, 25 + by], fill=body_mid, outline=outline)
		d.line([(27, 23 + by), (39, 16 + by)], fill=(255, 244, 220, 255), width=2)
		d.arc([24, 11 + by, 41, 35 + by], start=280, end=75, fill=trim_col, width=3)
		d.arc([26, 13 + by, 40, 33 + by], start=295, end=60, fill=gold, width=1)
	elif mode == "fly":
		d.rectangle([22, 18 + by, 31, 23 + by], fill=body_dark, outline=outline)
		d.rectangle([29, 17 + by, 32, 20 + by], fill=trim_hi)
	elif mode == "windup":
		d.rectangle([12, 22 + by, 17, 26 + by], fill=body_dark, outline=outline)
		d.rectangle([23, 21 + by, 31, 25 + by], fill=body_mid, outline=outline)
		d.ellipse([28, 19 + by, 34, 25 + by], fill=(255, 108, 72, 255), outline=gold)
	elif mode == "defeat":
		d.rectangle([21, 24 + by, 29, 29 + by], fill=body_dark, outline=outline)
		d.line([(13, 30 + by), (31, 38 + by)], fill=trim_col, width=1)
	else:
		d.rectangle([22, 21 + by, 32, 25 + by], fill=body_dark, outline=outline)
		d.rectangle([30, 22 + by, 33, 25 + by], fill=skin)

	# Legs & split-toe shinobi boots aligned cleanly to footline y=50
	if mode == "fly":
		# Crisp mid-air tucked ninja kick matching player jump/double_jump silhouette
		d.rectangle([14, 32 + by, 21, 40 + by], fill=body_dark, outline=outline)
		d.rectangle([23, 29 + by, 33, 37 + by], fill=body_mid, outline=outline)
		d.rectangle([30, 31 + by, 35, 36 + by], fill=trim_col)
		d.line([(11, 38 + by), (22, 44 + by)], fill=(255, 92, 128, 220), width=2)
	elif mode == "defeat":
		# Kneeling bowed defeat pose
		d.rectangle([13, 34 + by, 22, 40 + by], fill=body_dark, outline=outline)
		d.rectangle([21, 35 + by, 30, 40 + by], fill=body_mid, outline=outline)
		d.rectangle([12, 38 + by, 30, 40 + by], fill=trim_col)
		d.line([(11, 41 + by), (32, 41 + by)], fill=gold, width=1)
	elif mode == "slash":
		# Dynamic ninja forward lunge stance
		d.polygon([(14, 34), (19, 34), (15, 45), (10, 45)], fill=body_dark, outline=outline)
		d.polygon([(24, 34), (30, 34), (32, 45), (26, 45)], fill=body_mid, outline=outline)
		d.rectangle([8, 45, 16, 50], fill=(16, 14, 24, 255), outline=outline)
		d.rectangle([25, 45, 33, 50], fill=trim_col, outline=outline)
	elif mode == "throw":
		# Grounded planted brace stance matching player throw
		d.rectangle([13, 34, 19, 45], fill=body_dark, outline=outline)
		d.rectangle([24, 34, 30, 45], fill=body_mid, outline=outline)
		d.rectangle([11, 45, 19, 50], fill=(16, 14, 24, 255), outline=outline)
		d.rectangle([23, 45, 31, 50], fill=trim_col, outline=outline)
	elif mode == "windup":
		# Low coiled crouch stance
		d.polygon([(13, 34 + by), (19, 34 + by), (17, 45), (11, 45)], fill=body_dark, outline=outline)
		d.polygon([(23, 34 + by), (29, 34 + by), (30, 45), (24, 45)], fill=body_mid, outline=outline)
		d.rectangle([10, 45, 18, 50], fill=(16, 14, 24, 255), outline=outline)
		d.rectangle([23, 45, 31, 50], fill=trim_col, outline=outline)
	else:
		# Idle / hurt / enraged poised shinobi stance matching player idle
		d.rectangle([15, 34, 20, 45], fill=body_dark, outline=outline)
		d.rectangle([22, 34, 27, 45], fill=body_mid, outline=outline)
		d.rectangle([13, 45, 20, 50], fill=(16, 14, 24, 255), outline=outline)
		d.rectangle([22, 45, 29, 50], fill=(16, 14, 24, 255), outline=outline)
		d.point((15, 47), fill=trim_col)
		d.point((16, 47), fill=trim_hi)
		d.point((24, 47), fill=trim_col)
		d.point((25, 47), fill=trim_hi)

	return img


def create_stage10_boss_assets() -> None:
	for mode in ("idle", "windup", "slash", "throw", "fly", "hurt", "enraged", "defeat"):
		_draw_dragon_ninja_frame(mode).save(SPRITES_DIR / f"nn_boss_dragon_{mode}.png")

	# Arena dragon shrine pillar ornament (64x96)
	statue = Image.new("RGBA", (64, 96), (0, 0, 0, 0))
	ds = ImageDraw.Draw(statue)
	stone = (38, 42, 62, 255)
	stone_hi = (72, 78, 108, 255)
	stone_dark = (20, 22, 36, 255)
	crimson = (214, 34, 68, 255)
	gold = (232, 188, 84, 255)
	# Pedestal & column
	ds.rectangle([10, 82, 54, 95], fill=stone_dark, outline=(12, 12, 20, 255))
	ds.rectangle([18, 22, 46, 82], fill=stone, outline=(12, 12, 20, 255))
	ds.line([(20, 24), (20, 80)], fill=stone_hi, width=2)
	ds.rectangle([12, 14, 52, 23], fill=stone_hi, outline=(12, 12, 20, 255))
	# Carved crimson dragon seal & glowing lantern core
	ds.polygon([(32, 28), (42, 42), (32, 56), (22, 42)], fill=crimson, outline=gold)
	ds.ellipse([27, 37, 37, 47], fill=(255, 226, 120, 255))
	# Stylized stone dragon crest horns at top
	ds.polygon([(20, 14), (10, 2), (26, 14)], fill=stone_hi, outline=crimson)
	ds.polygon([(44, 14), (54, 2), (38, 14)], fill=stone_hi, outline=crimson)
	ds.rectangle([28, 62, 36, 78], fill=crimson, outline=gold)
	statue.save(SPRITES_DIR / "nn_arena_dragon_statue.png")

	# Collectible Shuriken pickup halo glow (28x28)
	halo = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
	dh = ImageDraw.Draw(halo)
	dh.ellipse([1, 1, 26, 26], fill=(42, 230, 255, 78), outline=(140, 250, 255, 220), width=2)
	dh.ellipse([6, 6, 21, 21], fill=(255, 240, 165, 110))
	halo.save(SPRITES_DIR / "nn_shuriken_pickup_glow.png")

	# Arena low shrine protective barrier (42x48) — flat moonlit stone cap, crimson lattice
	bar = Image.new("RGBA", (42, 48), (0, 0, 0, 0))
	db = ImageDraw.Draw(bar)
	db.rectangle([1, 8, 40, 47], fill=(44, 34, 48, 255), outline=(12, 10, 18, 255))
	db.rectangle([4, 12, 37, 44], fill=(68, 28, 42, 255), outline=(28, 16, 26, 255))
	# Vertical lacquer slats & gold emblem
	for lx in (10, 18, 26, 34):
		db.line([(lx, 12), (lx, 44)], fill=(122, 32, 52, 255), width=2)
	db.rectangle([0, 0, 41, 8], fill=(64, 74, 102, 255), outline=(14, 16, 26, 255))
	db.line([(1, 1), (40, 1)], fill=(176, 218, 246, 255), width=2)  # crisp landing rim
	db.line([(2, 7), (39, 7)], fill=crimson, width=1)
	db.polygon([(21, 20), (27, 28), (21, 36), (15, 28)], fill=crimson, outline=gold)
	db.rectangle([0, 43, 41, 47], fill=(26, 26, 38, 255), outline=(10, 10, 18, 255))
	bar.save(SPRITES_DIR / "nn_arena_shrine_barrier.png")

	# Arena mid tall shrine pillar (28x82) — flat jumpable cap, vermilion bands & carved stone
	pil = Image.new("RGBA", (28, 82), (0, 0, 0, 0))
	dp = ImageDraw.Draw(pil)
	dp.rectangle([3, 10, 24, 81], fill=(50, 32, 46, 255), outline=(12, 10, 18, 255))
	dp.line([(6, 12), (6, 78)], fill=(86, 56, 74, 255), width=2)
	# Vermilion shrine bands & lantern diamond
	dp.rectangle([3, 18, 24, 24], fill=crimson, outline=(18, 10, 18, 255))
	dp.rectangle([3, 56, 24, 62], fill=crimson, outline=(18, 10, 18, 255))
	dp.line([(4, 21), (23, 21)], fill=gold, width=1)
	dp.line([(4, 59), (23, 59)], fill=gold, width=1)
	dp.polygon([(14, 30), (20, 40), (14, 50), (8, 40)], fill=(184, 30, 62, 255), outline=gold)
	dp.ellipse([11, 37, 17, 43], fill=(255, 218, 120, 255))
	# Flat readable landing cap
	dp.rectangle([0, 0, 27, 10], fill=(64, 74, 102, 255), outline=(14, 16, 26, 255))
	dp.line([(1, 1), (26, 1)], fill=(176, 218, 246, 255), width=2)
	dp.line([(1, 9), (26, 9)], fill=crimson, width=1)
	dp.rectangle([0, 74, 27, 81], fill=(26, 26, 38, 255), outline=(10, 10, 18, 255))
	pil.save(SPRITES_DIR / "nn_arena_shrine_pillar.png")

	# Arena slender vertical outer shrine post (22x62) — matching vertical dragon pillar style, zero horizontal barriers
	post = Image.new("RGBA", (22, 62), (0, 0, 0, 0))
	dpo = ImageDraw.Draw(post)
	dpo.rectangle([3, 8, 18, 61], fill=(50, 32, 46, 255), outline=(12, 10, 18, 255))
	dpo.line([(5, 10), (5, 57)], fill=(86, 56, 74, 255), width=2)
	dpo.rectangle([3, 15, 18, 20], fill=crimson, outline=(18, 10, 18, 255))
	dpo.rectangle([3, 42, 18, 47], fill=crimson, outline=(18, 10, 18, 255))
	dpo.line([(4, 17), (17, 17)], fill=gold, width=1)
	dpo.line([(4, 44), (17, 44)], fill=gold, width=1)
	dpo.polygon([(11, 24), (15, 31), (11, 38), (7, 31)], fill=(184, 30, 62, 255), outline=gold)
	dpo.point((11, 31), fill=(255, 224, 128, 255))
	dpo.rectangle([0, 0, 21, 8], fill=(64, 74, 102, 255), outline=(14, 16, 26, 255))
	dpo.line([(1, 1), (20, 1)], fill=(176, 218, 246, 255), width=2)
	dpo.line([(1, 7), (20, 7)], fill=crimson, width=1)
	dpo.rectangle([1, 55, 20, 61], fill=(26, 26, 38, 255), outline=(10, 10, 18, 255))
	post.save(SPRITES_DIR / "nn_arena_shrine_post.png")

	# Arena repeatable elevated horizontal jumpable shrine platform tile (32x14) — matches dragon-stage one-way slabs
	plat = Image.new("RGBA", (32, 14), (0, 0, 0, 0))
	dpl = ImageDraw.Draw(plat)
	# Crisp moonlit top landing surface (y=0..2)
	dpl.rectangle([0, 0, 31, 3], fill=(72, 86, 118, 255))
	dpl.line([(0, 0), (31, 0)], fill=(182, 226, 252, 255))
	dpl.line([(0, 1), (31, 1)], fill=(118, 168, 208, 255))
	# Lacquered dark timber deck planks & vertical seam ticks
	dpl.rectangle([0, 4, 31, 10], fill=(48, 30, 44, 255))
	dpl.line([(0, 4), (31, 4)], fill=crimson)
	for sx in (8, 16, 24):
		dpl.line([(sx, 4), (sx, 10)], fill=(24, 14, 24, 255))
	dpl.point((4, 7), fill=gold)
	dpl.point((20, 7), fill=gold)
	# Bottom bevel & crimson-gold under-trim
	dpl.rectangle([0, 11, 31, 13], fill=(26, 14, 26, 255))
	dpl.line([(0, 11), (31, 11)], fill=(168, 34, 62, 255))
	plat.save(SPRITES_DIR / "nn_arena_shrine_platform.png")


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
	elif "--stage6-only" in sys.argv:
		create_stage6_bamboo_crossing_assets()
		create_stage6_redesign_assets()
		print("Ninja Nightmare Stage 6 Bamboo Crossing assets generated cleanly.")
	elif "--stage6-redesign" in sys.argv:
		create_stage6_redesign_assets()
		print("Ninja Nightmare Stage 6 redesign assets generated cleanly.")
	elif "--stage7-only" in sys.argv:
		create_stage7_bamboo_archer_assets()
		print("Ninja Nightmare Stage 7 Bamboo Archer assets generated cleanly.")
	elif "--stage8-only" in sys.argv:
		create_stage8_living_forest_assets()
		print("Ninja Nightmare Stage 8 Living Forest assets generated cleanly.")
	elif "--stage9-only" in sys.argv:
		create_stage9_rope_bridge_assets()
		print("Ninja Nightmare Stage 9 Rope Bridge assets generated cleanly.")
	elif "--stage10-only" in sys.argv:
		create_stage10_boss_assets()
		print("Ninja Nightmare Stage 10 Dragon Boss assets generated cleanly.")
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
		create_stage6_bamboo_crossing_assets()
		create_stage6_redesign_assets()
		create_stage7_bamboo_archer_assets()
		create_stage8_living_forest_assets()
		print("Ninja Nightmare Stage 1–8 assets generated cleanly.")
