"""Asset generator for Ninja Nightmare - World 1: Moonlit Rooftops.
Generates crisp retro pixel-art sprites for player, weapons, enemies,
check-point shrines, torii extraction gates, rooftop tiles, backdrop, and touch buttons.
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
		# 4-point star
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

	# 2. Shadow Burst Special Button (64x64) - Violet/Cyan Energy Crescent
	for pressed in (False, True):
		img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
		d = ImageDraw.Draw(img)
		inset = 4 if pressed else 2
		ring_fill = (76, 30, 112, 252) if pressed else (34, 16, 58, 232)
		inner_fill = (108, 42, 152, 255) if pressed else (54, 24, 92, 240)
		ring_col = (225, 160, 255, 255) if pressed else (188, 96, 255, 255)
		d.ellipse([inset, inset, 63 - inset, 63 - inset], fill=ring_fill, outline=ring_col, width=3)
		d.ellipse([inset + 4, inset + 4, 59 - inset, 59 - inset], fill=inner_fill, outline=(120, 230, 255, 210), width=2)

		# Crescent energy slash motif
		d.polygon([(18, 17), (35, 21), (45, 32), (35, 43), (18, 47), (30, 32)], fill=(196, 128, 255, 255), outline=(240, 248, 255, 255))
		d.polygon([(26, 21), (37, 26), (43, 32), (37, 38), (26, 43), (33, 32)], fill=(110, 242, 255, 255))
		d.line([(16, 32), (24, 32)], fill=(160, 245, 255, 255), width=2)
		suffix = "_pressed" if pressed else ""
		img.save(SPRITES_DIR / f"btn_nn_shadow_burst{suffix}.png")


def _draw_ninja_base(scarf_dy: int = 0, stride: int = 0, jump_pose: bool = False) -> Image.Image:
	# 28x34 pixel art midnight shinobi facing RIGHT by default
	img = Image.new("RGBA", (28, 34), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	body_dark = (22, 26, 44, 255)
	body_mid = (36, 44, 74, 255)
	trim_cyan = (68, 224, 255, 255)
	scarf_col = (235, 48, 86, 255)
	scarf_hi = (255, 108, 134, 255)
	skin = (232, 186, 152, 255)

	# Katana sheath across back (tilted from top-left toward hip)
	d.line([(6, 8), (18, 22)], fill=(28, 30, 38, 255), width=3)
	d.line([(5, 7), (8, 10)], fill=(224, 188, 84, 255), width=2)

	# Trailing headband scarf
	d.line([(10, 7), (4, 8 + scarf_dy)], fill=scarf_col, width=2)
	d.line([(9, 9), (2, 11 + scarf_dy)], fill=scarf_hi, width=2)

	# Head + cowl
	d.rectangle([10, 3, 19, 12], fill=body_dark, outline=(10, 12, 22, 255))
	d.rectangle([10, 5, 19, 7], fill=scarf_col)
	# Eye slit + glowing cyan iris
	d.rectangle([13, 8, 18, 10], fill=skin)
	d.point((16, 9), fill=trim_cyan)
	d.point((17, 9), fill=(220, 252, 255, 255))

	# Shinobi torso + sash belt
	d.rectangle([10, 13, 18, 22], fill=body_mid, outline=(12, 14, 26, 255))
	d.line([(11, 14), (17, 20)], fill=trim_cyan, width=1)
	d.rectangle([10, 20, 18, 22], fill=scarf_col)

	# Forward throwing arm
	d.rectangle([15, 14, 22, 17], fill=body_dark)
	d.rectangle([20, 15, 22, 17], fill=skin)

	# Legs
	if jump_pose:
		# Tucked aerial shinobi pose
		d.rectangle([9, 23, 13, 28], fill=body_dark)
		d.rectangle([15, 22, 20, 27], fill=body_mid)
		d.rectangle([8, 28, 13, 30], fill=trim_cyan)
		d.rectangle([16, 27, 21, 29], fill=trim_cyan)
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
	else:
		d.rectangle([10, 23, 13, 30], fill=body_dark)
		d.rectangle([15, 23, 18, 30], fill=body_mid)
		d.rectangle([9, 30, 13, 33], fill=(16, 18, 30, 255))
		d.rectangle([15, 30, 20, 33], fill=(16, 18, 30, 255))
		d.point((10, 31), fill=trim_cyan)
		d.point((16, 31), fill=trim_cyan)

	return img


def create_ninja_player() -> None:
	_draw_ninja_base(scarf_dy=0, stride=0).save(SPRITES_DIR / "nn_ninja_idle.png")
	_draw_ninja_base(scarf_dy=-1, stride=1).save(SPRITES_DIR / "nn_ninja_run_1.png")
	_draw_ninja_base(scarf_dy=1, stride=2).save(SPRITES_DIR / "nn_ninja_run_2.png")
	_draw_ninja_base(scarf_dy=-2, jump_pose=True).save(SPRITES_DIR / "nn_ninja_jump.png")


def create_projectiles() -> None:
	# 1. Player Shuriken (14x14)
	img = Image.new("RGBA", (14, 14), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	d.polygon([(7, 0), (9, 5), (13, 7), (9, 9), (7, 13), (5, 9), (0, 7), (5, 5)], fill=(210, 240, 255, 255), outline=(45, 165, 225, 255))
	d.rectangle([6, 6, 7, 7], fill=(20, 35, 56, 255))
	img.save(SPRITES_DIR / "nn_shuriken.png")

	# 2. Player Shadow Burst (36x24) - Piercing violet/cyan crescent energy wave
	sb = Image.new("RGBA", (36, 24), (0, 0, 0, 0))
	ds = ImageDraw.Draw(sb)
	ds.polygon([(2, 2), (24, 5), (35, 12), (24, 19), (2, 22), (14, 12)], fill=(158, 72, 255, 215), outline=(228, 178, 255, 255))
	ds.polygon([(12, 5), (26, 8), (33, 12), (26, 16), (12, 19), (20, 12)], fill=(96, 240, 255, 245))
	ds.polygon([(21, 9), (32, 12), (21, 15)], fill=(242, 252, 255, 255))
	sb.save(SPRITES_DIR / "nn_shadow_burst.png")

	# 3. Enemy Crimson Shuriken (12x12)
	es = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
	de = ImageDraw.Draw(es)
	de.polygon([(6, 0), (8, 4), (11, 6), (8, 8), (6, 11), (4, 8), (0, 6), (4, 4)], fill=(255, 92, 72, 255), outline=(145, 18, 24, 255))
	de.rectangle([5, 5, 6, 6], fill=(255, 225, 140, 255))
	es.save(SPRITES_DIR / "nn_enemy_shuriken.png")


def _draw_enemy_clan(main_col, trim_col, eye_col, stride: int = 0, windup: bool = False, jump_pose: bool = False) -> Image.Image:
	img = Image.new("RGBA", (28, 34), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	outline = (14, 8, 14, 255)

	# Hood/head (facing RIGHT by default, sprite flips cleanly when facing_direction < 0)
	d.rectangle([10, 4, 19, 12], fill=main_col, outline=outline)
	d.rectangle([10, 6, 19, 7], fill=trim_col)
	d.rectangle([14, 8, 18, 10], fill=(24, 16, 20, 255))
	d.point((16, 9), fill=eye_col)
	d.point((17, 9), fill=eye_col)

	# Armor torso
	d.rectangle([9, 13, 19, 22], fill=main_col, outline=outline)
	d.rectangle([9, 19, 19, 21], fill=trim_col)

	if windup:
		# Raised arm glowing with ranged telegraph
		d.rectangle([16, 9, 23, 13], fill=trim_col)
		d.ellipse([21, 7, 26, 12], fill=(255, 120, 72, 255))
	else:
		# Blade/guard arm forward
		d.rectangle([17, 15, 25, 17], fill=(195, 205, 215, 255))

	if jump_pose:
		d.rectangle([8, 23, 13, 28], fill=main_col, outline=outline)
		d.rectangle([15, 22, 20, 27], fill=main_col, outline=outline)
	elif stride == 1:
		d.rectangle([8, 23, 12, 31], fill=main_col, outline=outline)
		d.rectangle([16, 23, 20, 29], fill=main_col, outline=outline)
	elif stride == 2:
		d.rectangle([11, 23, 15, 29], fill=main_col, outline=outline)
		d.rectangle([15, 23, 19, 31], fill=main_col, outline=outline)
	else:
		d.rectangle([10, 23, 13, 31], fill=main_col, outline=outline)
		d.rectangle([15, 23, 18, 31], fill=main_col, outline=outline)

	return img


def create_enemies() -> None:
	# Patrol Shinobi (crimson armor, glowing red eyes)
	_draw_enemy_clan((96, 24, 34, 255), (196, 48, 56, 255), (255, 86, 72, 255), stride=0).save(SPRITES_DIR / "nn_enemy_patrol_idle.png")
	_draw_enemy_clan((96, 24, 34, 255), (196, 48, 56, 255), (255, 86, 72, 255), stride=1).save(SPRITES_DIR / "nn_enemy_patrol_run_1.png")
	_draw_enemy_clan((96, 24, 34, 255), (196, 48, 56, 255), (255, 86, 72, 255), stride=2).save(SPRITES_DIR / "nn_enemy_patrol_run_2.png")

	# Rooftop Leaper (emerald-slate agile stalker, bright amber eyes)
	_draw_enemy_clan((34, 72, 62, 255), (235, 168, 42, 255), (255, 220, 64, 255), stride=0).save(SPRITES_DIR / "nn_enemy_leaper_idle.png")
	_draw_enemy_clan((34, 72, 62, 255), (235, 168, 42, 255), (255, 220, 64, 255), jump_pose=True).save(SPRITES_DIR / "nn_enemy_leaper_jump.png")

	# Ranged Thrower (royal purple kunoichi/acolyte, magenta telegraph glare)
	_draw_enemy_clan((74, 34, 108, 255), (212, 84, 235, 255), (255, 128, 255, 255), stride=0).save(SPRITES_DIR / "nn_enemy_thrower_idle.png")
	_draw_enemy_clan((74, 34, 108, 255), (212, 84, 235, 255), (255, 128, 255, 255), windup=True).save(SPRITES_DIR / "nn_enemy_thrower_windup.png")


def create_environment_and_props() -> None:
	# 1. Rooftop Tile (64x28) - Curved night slate tiles with moonlight silver top edge
	rt = Image.new("RGBA", (64, 28), (0, 0, 0, 0))
	dr = ImageDraw.Draw(rt)
	dr.rectangle([0, 4, 63, 27], fill=(26, 30, 48, 255), outline=(12, 14, 24, 255))
	dr.rectangle([0, 0, 63, 6], fill=(48, 58, 86, 255))
	dr.line([(0, 0), (63, 0)], fill=(138, 198, 235, 255))
	dr.line([(0, 1), (63, 1)], fill=(86, 126, 168, 255))
	for x in range(0, 64, 16):
		dr.arc([x, 1, x + 15, 11], start=0, end=180, fill=(20, 24, 38, 255), width=2)
		dr.line([(x + 8, 8), (x + 8, 26)], fill=(18, 20, 34, 255))
	dr.rectangle([0, 24, 63, 27], fill=(16, 18, 30, 255))
	rt.save(SPRITES_DIR / "nn_rooftop_tile.png")

	# 2. Lantern Checkpoint Unlit & Lit (24x36)
	for lit in (False, True):
		ln = Image.new("RGBA", (24, 36), (0, 0, 0, 0))
		dl = ImageDraw.Draw(ln)
		# Wooden post
		dl.rectangle([10, 18, 13, 35], fill=(56, 38, 34, 255), outline=(22, 14, 16, 255))
		dl.rectangle([7, 32, 16, 35], fill=(42, 46, 62, 255))
		# Lantern roof
		dl.polygon([(3, 8), (12, 1), (21, 8)], fill=(36, 42, 66, 255), outline=(16, 18, 30, 255))
		# Lantern glass core
		core_col = (110, 246, 255, 255) if lit else (42, 50, 72, 220)
		rim_col = (245, 212, 92, 255) if lit else (72, 82, 110, 255)
		dl.rectangle([6, 8, 17, 19], fill=core_col, outline=rim_col, width=2)
		if lit:
			dl.rectangle([9, 11, 14, 16], fill=(240, 254, 255, 255))
		ln.save(SPRITES_DIR / ("nn_lantern_on.png" if lit else "nn_lantern_off.png"))

	# 3. Torii Extraction Gate Locked & Open (48x58)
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

	# 4. Rooftop Spikes (32x16)
	sp = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
	dsp = ImageDraw.Draw(sp)
	for x in range(0, 32, 8):
		dsp.polygon([(x + 1, 15), (x + 4, 2), (x + 7, 15)], fill=(175, 195, 215, 255), outline=(28, 34, 48, 255))
		dsp.point((x + 4, 3), fill=(255, 115, 130, 255))
	sp.save(SPRITES_DIR / "nn_rooftop_spikes.png")

	# 5. Moonlit Sky Backdrop (960x540)
	bg = Image.new("RGBA", (960, 540), (10, 12, 28, 255))
	dbg = ImageDraw.Draw(bg)
	for y in range(540):
		t = y / 539.0
		r = int(10 + 18 * t)
		g = int(14 + 26 * t)
		b = int(34 + 44 * t)
		dbg.line([(0, y), (959, y)], fill=(r, g, b, 255))
	# Glowing full moon in upper-right sky
	dbg.ellipse([690, 44, 830, 184], fill=(168, 208, 248, 34))
	dbg.ellipse([712, 66, 808, 162], fill=(224, 240, 255, 235))
	dbg.ellipse([728, 82, 748, 102], fill=(198, 222, 245, 150))
	# Crisp stars
	for sx, sy in [(85, 58), (160, 112), (245, 42), (340, 90), (420, 54), (530, 76), (620, 38), (890, 96), (920, 48)]:
		dbg.rectangle([sx, sy, sx + 1, sy + 1], fill=(225, 242, 255, 210))
	bg.save(SPRITES_DIR / "nn_moon_bg.png")

	# 6. Distant Pagoda Silhouettes Tile (480x220)
	pg = Image.new("RGBA", (480, 220), (0, 0, 0, 0))
	dpg = ImageDraw.Draw(pg)
	sil = (16, 22, 46, 230)
	# Pagoda tower silhouettes
	dpg.polygon([(0, 220), (0, 135), (65, 125), (120, 140), (190, 118), (270, 136), (340, 110), (420, 132), (480, 126), (480, 220)], fill=sil)
	for tx in (86, 285, 412):
		for tier, w in enumerate([52, 40, 28]):
			y = 115 - tier * 24
			dpg.polygon([(tx - w // 2, y), (tx, y - 10), (tx + w // 2, y), (tx + w // 2 - 4, y + 6), (tx - w // 2 + 4, y + 6)], fill=(20, 28, 58, 245))
			dpg.rectangle([tx - w // 4, y + 6, tx + w // 4, y + 20], fill=(14, 18, 40, 245))
	pg.save(SPRITES_DIR / "nn_pagoda_mid.png")


if __name__ == "__main__":
	create_touch_buttons()
	create_ninja_player()
	create_projectiles()
	create_enemies()
	create_environment_and_props()
	print("Ninja Nightmare World 1 Moonlit Rooftops sprites generated cleanly.")
