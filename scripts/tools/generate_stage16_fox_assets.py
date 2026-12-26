"""Generate original World 4 ('Curse of the Nine Tails') environment tiles/props
and Small Nine-Tailed Fox enemy pixel-art sprites for Ninja Nightmare Stage 16.
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path(r"c:\AntiGravity\Games\rage_bait\assets\sprites")


def _px(d: ImageDraw.ImageDraw, x: int, y: int, col: tuple[int, int, int, int]) -> None:
	d.point((x, y), fill=col)


def generate_cursed_sky_bg() -> None:
	# 960x540: Abyssal obsidian-plum night sky, large cursed blood moon, crimson runes & spectral fox silhouettes
	w, h = 960, 540
	img = Image.new("RGBA", (w, h), (9, 3, 12, 255))
	px = img.load()

	for y in range(h):
		t = y / (h - 1)
		r = int(10 + 36 * (t ** 1.35))
		g = int(4 + 5 * t)
		b = int(14 + 18 * (1.0 - abs(t - 0.55) * 1.4))
		for x in range(w):
			px[x, y] = (min(255, r), min(255, g), min(255, b), 255)

	overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(overlay, "RGBA")

	# Large blood moon with eerie cursed seal aura (upper right)
	mx, my = 720, 128
	for rad, col in [
		(128, (90, 10, 22, 42)),
		(102, (132, 16, 32, 68)),
		(78, (182, 22, 42, 125)),
		(58, (226, 36, 56, 255)),
		(50, (244, 62, 74, 255)),
	]:
		d.ellipse([mx - rad, my - rad, mx + rad, my + rad], fill=col)

	# Cursed moon craters / seal scarring
	for cx, cy, cr in [(702, 112, 14), (738, 138, 18), (722, 95, 8), (692, 142, 9)]:
		d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=(168, 22, 40, 140))

	# Faint arcane outer moon ring
	d.arc([mx - 90, my - 90, mx + 90, my + 90], 20, 160, fill=(255, 70, 96, 85), width=2)
	d.arc([mx - 90, my - 90, mx + 90, my + 90], 200, 340, fill=(255, 70, 96, 85), width=2)

	# Subtle spectral nine-tailed fox guardian silhouette in the misty far horizon
	def draw_horizon_fox(fx: int, fy: int, sc: float, flip: int) -> None:
		sil = (30, 8, 20, 210)
		aura = (128, 16, 36, 72)
		# Seated fox body silhouette
		d.polygon([
			(fx - int(10 * sc * flip), fy + int(12 * sc)),
			(fx + int(12 * sc * flip), fy + int(12 * sc)),
			(fx + int(10 * sc * flip), fy - int(4 * sc)),
			(fx - int(4 * sc * flip), fy),
		], fill=sil)
		# Soft sweeping nine-tail fan silhouette
		for i in range(9):
			ang = math.radians(-148 + i * 13) if flip > 0 else math.radians(-32 - i * 13)
			ex = fx + int(math.cos(ang) * 44 * sc)
			ey = fy + int(math.sin(ang) * 38 * sc)
			mx_t = fx + int(math.cos(ang) * 24 * sc)
			my_t = fy + int(math.sin(ang) * 24 * sc) - int(4 * sc)
			d.line([(fx, fy + int(4 * sc)), (mx_t, my_t), (ex, ey)], fill=aura, width=max(2, int(6 * sc)))
			d.line([(fx, fy + int(4 * sc)), (mx_t, my_t), (ex, ey)], fill=sil, width=max(1, int(3 * sc)))
		# Crouched head + ears
		hx = fx + int(10 * sc * flip)
		hy = fy - int(10 * sc)
		d.polygon([(hx - int(7 * sc), hy), (hx + int(8 * sc), hy), (hx + int(13 * flip * sc), hy + int(6 * sc))], fill=sil)
		d.polygon([(hx - int(4 * sc), hy), (hx - int(1 * sc), hy - int(12 * sc)), (hx + int(3 * sc), hy)], fill=sil)
		d.polygon([(hx + int(2 * sc), hy), (hx + int(6 * sc), hy - int(11 * sc)), (hx + int(8 * sc), hy)], fill=sil)
		# Faint glowing eye
		ex_p = hx + int(2 * flip * sc)
		d.rectangle([ex_p, hy + 1, ex_p + 2, hy + 2], fill=(235, 42, 68, 200))

	draw_horizon_fox(220, 386, 1.15, 1)
	draw_horizon_fox(830, 396, 0.92, -1)

	# Dark-crimson energy motes & stars
	for i in range(75):
		sx = (i * 137 + 41) % (w - 4) + 2
		sy = (i * 79 + 19) % 340 + 8
		alpha = 90 + (i % 5) * 32
		col = (240, 62, 84, alpha) if i % 3 == 0 else (180, 120, 145, alpha // 2)
		d.point((sx, sy), fill=col)
		if i % 11 == 0:
			d.rectangle([sx, sy, sx + 1, sy + 1], fill=(255, 86, 110, alpha))

	img = Image.alpha_composite(img, overlay)
	img.save(SPRITES_DIR / "nn_cursed_sky_bg.png")


def generate_cursed_far() -> None:
	# 960x320: Ruined colossal ancient fortress gates, jagged cliffs, crimson fox-seal slits
	w, h = 960, 320
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	stone_far = (18, 7, 15, 255)
	stone_dark = (12, 4, 11, 255)
	rim = (86, 16, 30, 210)
	glow = (210, 32, 54, 185)

	# Jagged ancient mountain & fortress silhouette
	ridge = [(0, 320), (0, 220), (80, 184), (170, 214), (260, 152), (380, 198), (480, 134),
			 (595, 190), (700, 146), (810, 206), (900, 174), (960, 212), (960, 320)]
	d.polygon(ridge, fill=stone_far)

	# Colossal ancient cursed torii gatehouses in silhouette
	for gx, gw, gh in [(210, 136, 190), (650, 160, 216)]:
		base_y = 320
		top_y = base_y - gh
		# Twin massive stone columns
		d.rectangle([gx + 14, top_y + 26, gx + 34, base_y], fill=stone_dark, outline=rim)
		d.rectangle([gx + gw - 34, top_y + 26, gx + gw - 14, base_y], fill=stone_dark, outline=rim)
		# Upper curved lintel beams
		d.polygon([(gx - 12, top_y + 18), (gx + gw + 12, top_y + 18), (gx + gw + 4, top_y + 34), (gx - 4, top_y + 34)], fill=stone_dark, outline=rim)
		d.rectangle([gx + 4, top_y + 44, gx + gw - 4, top_y + 56], fill=stone_dark, outline=rim)
		# Crimson spirit-seal medallion in gate lintel
		cx = gx + gw // 2
		cy = top_y + 40
		d.polygon([(cx, cy - 10), (cx + 10, cy), (cx, cy + 10), (cx - 10, cy)], fill=glow)
		# Spectral fox-ear horns on roof tips
		d.polygon([(gx - 10, top_y + 18), (gx - 16, top_y - 2), (gx + 4, top_y + 18)], fill=stone_dark, outline=rim)
		d.polygon([(gx + gw + 10, top_y + 18), (gx + gw + 16, top_y - 2), (gx + gw - 4, top_y + 18)], fill=stone_dark, outline=rim)

	# Ruined side keeps with glowing crimson slits
	for kx, ky, kw, kh in [(430, 166, 94, 154), (840, 198, 86, 122), (38, 198, 82, 122)]:
		d.rectangle([kx, ky, kx + kw, ky + kh], fill=stone_dark, outline=rim)
		d.polygon([(kx - 10, ky), (kx + kw // 2, ky - 22), (kx + kw + 10, ky)], fill=stone_dark, outline=rim)
		for wx in range(kx + 18, kx + kw - 14, 24):
			d.rectangle([wx, ky + 24, wx + 6, ky + 42], fill=glow)

	img.save(SPRITES_DIR / "nn_cursed_far.png")


def generate_cursed_mid() -> None:
	# 960x220: Midground ancient broken walls, crimson fox-sigil engravings & dark-red wisps
	w, h = 960, 220
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	wall = (22, 8, 17, 255)
	edge = (96, 18, 34, 220)
	rune = (214, 34, 58, 200)

	# Broken fortress rampart contours
	d.polygon([(0, 220), (0, 108), (160, 108), (190, 134), (310, 134), (340, 96), (520, 96),
			   (550, 142), (690, 142), (725, 102), (890, 102), (920, 126), (960, 126), (960, 220)],
			  fill=wall, outline=edge)

	# Glowing fox-ward diamond traces along the wall
	for rx in range(60, 920, 110):
		ry = 158 if (rx // 110) % 2 == 0 else 142
		d.polygon([(rx, ry - 9), (rx + 8, ry), (rx, ry + 9), (rx - 8, ry)], outline=rune)
		d.line([(rx, ry - 4), (rx, ry + 4)], fill=rune, width=2)
		d.line([(rx - 4, ry), (rx + 4, ry)], fill=(255, 92, 118, 190), width=1)

	# Shattered lantern silhouettes
	for lx in (130, 440, 790):
		d.rectangle([lx - 5, 76, lx + 5, 108], fill=(16, 6, 13, 255), outline=edge)
		d.rectangle([lx - 3, 82, lx + 3, 92], fill=rune)

	img.save(SPRITES_DIR / "nn_cursed_mid.png")


def generate_cursed_tiles_and_props() -> None:
	# Platform top slab (64x28): dark weathered obsidian stone + crimson spirit vein
	plat = Image.new("RGBA", (64, 28), (18, 10, 18, 255))
	d = ImageDraw.Draw(plat, "RGBA")
	d.rectangle([0, 0, 63, 5], fill=(42, 22, 34, 255))
	d.line([(0, 0), (63, 0)], fill=(120, 42, 62, 255))
	d.line([(0, 5), (63, 5)], fill=(208, 34, 58, 255))
	d.line([(0, 6), (63, 6)], fill=(110, 16, 30, 220))
	for x in (0, 16, 32, 48):
		d.line([(x, 6), (x, 27)], fill=(9, 4, 10, 255))
		d.rectangle([x + 6, 12, x + 9, 15], fill=(182, 28, 48, 210))
	d.line([(0, 27), (63, 27)], fill=(10, 4, 9, 255))
	plat.save(SPRITES_DIR / "nn_cursed_platform_tile.png")

	# Broken bridge deck (64x22): ancient dark timber & iron plates with crimson rune seams
	br = Image.new("RGBA", (64, 22), (24, 12, 16, 255))
	db = ImageDraw.Draw(br, "RGBA")
	db.rectangle([0, 0, 63, 4], fill=(56, 24, 30, 255))
	db.line([(0, 0), (63, 0)], fill=(168, 48, 66, 255))
	db.line([(0, 4), (63, 4)], fill=(216, 38, 62, 255))
	db.rectangle([0, 18, 63, 21], fill=(12, 5, 9, 255))
	for x in range(0, 64, 16):
		db.line([(x, 5), (x, 18)], fill=(12, 5, 9, 255))
		db.point((x + 4, 11), fill=(224, 62, 82, 230))
		db.point((x + 11, 11), fill=(224, 62, 82, 230))
	br.save(SPRITES_DIR / "nn_cursed_bridge.png")

	# Wall facade (64x64): dark black stone blocks with carved crimson fissure veins
	fac = Image.new("RGBA", (64, 64), (15, 7, 13, 255))
	df = ImageDraw.Draw(fac, "RGBA")
	for row in range(0, 64, 16):
		df.line([(0, row), (63, row)], fill=(7, 3, 7, 255))
		off = 16 if (row // 16) % 2 == 1 else 0
		for bx in range(off, 64, 32):
			df.line([(bx, row), (bx, row + 15)], fill=(7, 3, 7, 255))
			df.line([(bx + 2, row + 2), (bx + 28, row + 2)], fill=(30, 14, 24, 255))
	# Crimson energy veins
	df.line([(10, 8), (22, 20), (18, 36)], fill=(162, 22, 42, 200), width=1)
	df.line([(46, 26), (52, 42), (44, 58)], fill=(162, 22, 42, 200), width=1)
	fac.save(SPRITES_DIR / "nn_cursed_facade.png")

	# Pillar (32x64): obsidian column with crimson ward band
	pil = Image.new("RGBA", (32, 64), (0, 0, 0, 0))
	dp = ImageDraw.Draw(pil, "RGBA")
	dp.rectangle([2, 0, 29, 63], fill=(18, 8, 15, 255), outline=(44, 18, 28, 255))
	dp.line([(6, 0), (6, 63)], fill=(38, 16, 26, 255))
	dp.line([(15, 0), (16, 63)], fill=(184, 24, 46, 220), width=2)
	dp.rectangle([1, 26, 30, 34], fill=(28, 10, 18, 255), outline=(146, 24, 44, 255))
	dp.rectangle([12, 28, 19, 32], fill=(238, 48, 72, 255))
	pil.save(SPRITES_DIR / "nn_cursed_pillar.png")

	# Monumental Ancient Cursed Gate Arch (180x188)
	arch = Image.new("RGBA", (180, 188), (0, 0, 0, 0))
	da = ImageDraw.Draw(arch, "RGBA")
	black = (16, 7, 14, 255)
	slate = (32, 13, 24, 255)
	rim = (118, 22, 40, 255)
	crimson = (232, 38, 64, 255)
	ember = (255, 96, 118, 255)

	# Massive outer pillars with stone bases
	for px in (24, 134):
		da.rectangle([px - 4, 166, px + 26, 187], fill=slate, outline=rim)
		da.rectangle([px, 34, px + 22, 166], fill=black, outline=rim)
		da.line([(px + 10, 42), (px + 10, 162)], fill=crimson, width=2)

	# Curved ancient roof Kasagi & fox-horn eaves
	da.polygon([(4, 22), (176, 22), (166, 38), (14, 38)], fill=slate, outline=rim)
	da.polygon([(2, 22), (18, 4), (28, 22)], fill=black, outline=rim)
	da.polygon([(178, 22), (162, 4), (152, 22)], fill=black, outline=rim)
	da.rectangle([18, 48, 162, 62], fill=slate, outline=rim)
	da.line([(16, 38), (164, 38)], fill=crimson, width=2)

	# Central carved Nine-Tails Fox Lintel Crest & glowing eyes
	cx, cy = 90, 43
	da.polygon([(cx, cy - 14), (cx + 18, cy), (cx, cy + 14), (cx - 18, cy)], fill=black, outline=ember)
	da.polygon([(cx - 8, cy - 4), (cx - 10, cy - 15), (cx - 3, cy - 6)], fill=slate, outline=crimson)
	da.polygon([(cx + 8, cy - 4), (cx + 10, cy - 15), (cx + 3, cy - 6)], fill=slate, outline=crimson)
	da.rectangle([cx - 6, cy - 2, cx - 2, cy + 1], fill=ember)
	da.rectangle([cx + 2, cy - 2, cx + 6, cy + 1], fill=ember)

	# Faint vertical cursed energy veil inside the gate opening
	for x in range(54, 128, 14):
		da.line([(x, 66), (x, 184)], fill=(180, 22, 46, 38), width=1)
	arch.save(SPRITES_DIR / "nn_cursed_gate_arch.png")

	# Cursed Shrine Fox Ward Marker (28x44)
	mk = Image.new("RGBA", (28, 44), (0, 0, 0, 0))
	dm = ImageDraw.Draw(mk, "RGBA")
	dm.rectangle([5, 36, 22, 43], fill=slate, outline=rim)
	dm.rectangle([9, 14, 18, 36], fill=black, outline=rim)
	dm.rectangle([6, 10, 21, 16], fill=slate, outline=rim)
	dm.polygon([(14, 20), (17, 25), (14, 30), (11, 25)], fill=crimson)
	dm.ellipse([10, 2, 17, 9], fill=ember, outline=crimson)
	mk.save(SPRITES_DIR / "nn_cursed_shrine_marker.png")


def _draw_fox_frame(pose: str) -> Image.Image:
	"""Draw a 54x34 Small Nine-Tailed Fox frame facing RIGHT (+X).
	Feet align at y = 32..33 cleanly around sprite center (y=17).
	"""
	img = Image.new("RGBA", (54, 34), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	fur_dark = (24, 12, 22, 255)
	fur_mid = (50, 20, 36, 255)
	fur_edge = (112, 30, 52, 255)
	chest_ash = (84, 34, 48, 255)
	tail_dark = (20, 9, 18, 255)
	tail_tip = (224, 36, 62, 255)
	tail_tip_hi = (255, 96, 122, 255)
	eye_red = (255, 42, 68, 255)
	eye_hot = (255, 205, 185, 255)
	fang_col = (242, 215, 220, 255)

	# Pose offsets
	body_dy = 0
	head_dx = 0
	head_dy = 0
	if pose == "walk_1":
		body_dy = -1
		head_dx = 1
	elif pose == "walk_2":
		body_dy = 0
		head_dx = 1
		head_dy = 1
	elif pose == "jump":
		body_dy = -3
		head_dx = 2
		head_dy = -2
	elif pose == "land":
		body_dy = 2
		head_dx = 1
		head_dy = 2
	elif pose == "charge":
		body_dy = 1
		head_dx = 2
		head_dy = 0
	elif pose == "fire":
		body_dy = 0
		head_dx = 3
		head_dy = 0

	# 1) NINE VISIBLE TAILS fanning out cleanly behind on the LEFT (x=1..22)
	tail_base = (21, 20 + body_dy)
	tail_angles_deg = [-122, -138, -154, -170, -184, -198, -212, -226, -240]
	if pose == "jump":
		tail_angles_deg = [-130, -144, -158, -172, -186, -200, -214, -228, -242]
	elif pose == "charge" or pose == "fire":
		tail_angles_deg = [-116, -132, -148, -164, -180, -196, -212, -226, -240]

	for idx, deg in enumerate(tail_angles_deg):
		ang = math.radians(deg)
		length = 17.0 + (2.5 if idx % 2 == 0 else 0.0)
		tx = int(round(tail_base[0] + math.cos(ang) * length))
		ty = int(round(tail_base[1] + math.sin(ang) * (length * 0.85)))
		tx = max(2, min(24, tx))
		ty = max(2, min(30, ty))
		mx = int(round((tail_base[0] + tx) * 0.52))
		my = int(round((tail_base[1] + ty) * 0.48))
		d.line([tail_base, (mx, my)], fill=tail_dark, width=2)
		d.line([(mx, my), (tx, ty)], fill=fur_mid, width=2)
		d.point((tx, ty), fill=tail_tip_hi if idx % 2 == 0 else tail_tip)
		tx2 = max(1, min(24, tx + (-1 if math.cos(ang) < 0 else 1)))
		d.point((tx2, ty), fill=tail_tip)

	# 2) Fox Quadruped Torso & Hindquarters (centered around x=26)
	ox = 3
	d.polygon([
		(16 + ox, 20 + body_dy),
		(23 + ox, 16 + body_dy),
		(31 + ox, 17 + body_dy),
		(30 + ox, 25 + body_dy),
		(17 + ox, 25 + body_dy),
	], fill=fur_dark, outline=fur_edge)
	d.line([(20 + ox, 18 + body_dy), (28 + ox, 18 + body_dy)], fill=fur_mid)
	# Dark crimson spirit ruff on chest
	d.polygon([(26 + ox, 18 + body_dy), (31 + ox, 19 + body_dy), (29 + ox, 25 + body_dy), (25 + ox, 24 + body_dy)], fill=chest_ash)

	# 3) Agile Fox Paws / Legs (y bottom = 32 cleanly grounded)
	if pose == "jump":
		d.line([(18 + ox, 24 + body_dy), (13 + ox, 30)], fill=fur_mid, width=2)
		d.line([(28 + ox, 23 + body_dy), (34 + ox, 27)], fill=fur_mid, width=2)
		d.point((12 + ox, 30), fill=tail_tip)
		d.point((35 + ox, 27), fill=tail_tip)
	elif pose == "walk_1":
		d.line([(18 + ox, 24), (15 + ox, 32)], fill=fur_dark, width=2)
		d.line([(21 + ox, 24), (24 + ox, 31)], fill=fur_mid, width=2)
		d.line([(28 + ox, 23), (33 + ox, 32)], fill=fur_mid, width=2)
		d.point((15 + ox, 32), fill=fur_edge)
		d.point((33 + ox, 32), fill=fur_edge)
	elif pose == "walk_2":
		d.line([(18 + ox, 24), (20 + ox, 32)], fill=fur_dark, width=2)
		d.line([(27 + ox, 24), (25 + ox, 32)], fill=fur_mid, width=2)
		d.line([(30 + ox, 24), (32 + ox, 30)], fill=fur_edge, width=2)
	elif pose == "land":
		d.line([(17 + ox, 26), (14 + ox, 32)], fill=fur_dark, width=2)
		d.line([(21 + ox, 26), (22 + ox, 32)], fill=fur_mid, width=2)
		d.line([(28 + ox, 26), (31 + ox, 32)], fill=fur_dark, width=2)
		d.line([(31 + ox, 26), (35 + ox, 32)], fill=fur_edge, width=2)
	else:
		d.line([(18 + ox, 24 + body_dy), (16 + ox, 32)], fill=fur_dark, width=2)
		d.line([(21 + ox, 24 + body_dy), (21 + ox, 32)], fill=fur_mid, width=2)
		d.line([(27 + ox, 24 + body_dy), (27 + ox, 32)], fill=fur_dark, width=2)
		d.line([(30 + ox, 24 + body_dy), (32 + ox, 32)], fill=fur_mid, width=2)

	# 4) Vulpine Head, Pointed Ears, Glowing Crimson Eyes & Expressive Jaw (RIGHT side)
	hx = 29 + ox + head_dx
	hy = 12 + head_dy

	# Twin large pointed fox ears
	d.polygon([(hx - 2, hy + 2), (hx - 5, hy - 7), (hx + 2, hy - 1)], fill=fur_dark, outline=fur_edge)
	d.line([(hx - 3, hy - 4), (hx - 1, hy)], fill=tail_tip)
	d.polygon([(hx + 2, hy + 1), (hx + 3, hy - 6), (hx + 7, hy)], fill=fur_dark, outline=fur_edge)
	d.line([(hx + 4, hy - 3), (hx + 5, hy)], fill=tail_tip)

	# Cranium & upper snout
	d.polygon([
		(hx - 2, hy + 1),
		(hx + 7, hy + 1),
		(hx + 12, hy + 5),
		(hx + 6, hy + 7),
		(hx - 2, hy + 7),
	], fill=fur_mid, outline=fur_edge)

	# Expressive Lower Jaw
	jaw_open = 3 if pose in ("charge", "fire") else (1 if pose == "jump" else 0)
	d.polygon([
		(hx + 1, hy + 6 + jaw_open),
		(hx + 10, hy + 6 + jaw_open),
		(hx + 11, hy + 8 + jaw_open),
		(hx + 1, hy + 9 + jaw_open),
	], fill=fur_dark, outline=fur_edge)

	if jaw_open >= 2:
		d.rectangle([hx + 4, hy + 6, hx + 9, hy + 6 + jaw_open], fill=(165, 16, 36, 255))
		d.point((hx + 9, hy + 6), fill=fang_col)
		d.point((hx + 8, hy + 6 + jaw_open), fill=fang_col)

	# Glowing dark-red slanted fox eye
	d.rectangle([hx + 4, hy + 3, hx + 7, hy + 4], fill=eye_red)
	d.point((hx + 6, hy + 3), fill=eye_hot)

	# 5) Dark-Crimson Mouth Charging / Firing Energy VFX (plenty of headroom up to x=53!)
	if pose == "charge":
		d.ellipse([hx + 9, hy + 2, hx + 17, hy + 10], fill=(180, 20, 44, 155), outline=(255, 76, 102, 240))
		d.rectangle([hx + 11, hy + 4, hx + 14, hy + 8], fill=(255, 188, 198, 255))
		for sx, sy in [(hx + 7, hy + 1), (hx + 15, hy + 1), (hx + 17, hy + 11), (hx + 8, hy + 11)]:
			if 0 <= sx < 54 and 0 <= sy < 34:
				_px(d, sx, sy, tail_tip_hi)
	elif pose == "fire":
		d.polygon([(hx + 9, hy + 4), (52, hy + 2), (52, hy + 11), (hx + 9, hy + 9)], fill=(235, 36, 62, 225))
		d.line([(hx + 10, hy + 6), (52, hy + 6)], fill=(255, 208, 212, 255), width=2)

	return img


def generate_fox_crimson_orb() -> None:
	# 20x20: Dark-red core + blazing crimson aura projectile (matches 6.5px collision radius)
	img = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")
	cx, cy = 10, 10
	d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(190, 18, 42, 95))
	d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=(238, 34, 62, 225), outline=(255, 96, 122, 255))
	d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(48, 4, 14, 255), outline=(142, 12, 32, 255))
	d.point((cx - 1, cy - 1), fill=(255, 110, 132, 255))
	img.save(SPRITES_DIR / "nn_fox_crimson_orb.png")


def main() -> None:
	SPRITES_DIR.mkdir(parents=True, exist_ok=True)
	generate_cursed_sky_bg()
	generate_cursed_far()
	generate_cursed_mid()
	generate_cursed_tiles_and_props()
	for pose in ["idle", "walk_1", "walk_2", "jump", "land", "charge", "fire"]:
		_draw_fox_frame(pose).save(SPRITES_DIR / f"nn_fox_small_{pose}.png")
	generate_fox_crimson_orb()
	print("Generated World 4 Cursed Gate & Small Nine-Tailed Fox assets cleanly.")


if __name__ == "__main__":
	main()
