"""Generate original World 4 ('Curse of the Nine Tails') Stage 18 ('The Blazing Courtyard')
environment tiles, burning fortress parallax/props, glowing energy-cracked stone, and
second-shot Blazing Star-Flare Fireball sprite.
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path(r"c:\AntiGravity\Games\rage_bait\assets\sprites")


def generate_blazing_sky_bg() -> None:
	# 960x540: Deep crimson-obsidian night sky, glowing red blood moon ringed by furnace embers & burning haze
	w, h = 960, 540
	img = Image.new("RGBA", (w, h), (12, 3, 8, 255))
	px = img.load()

	for y in range(h):
		t = y / (h - 1)
		r = int(16 + 78 * (t ** 1.45))
		g = int(4 + 14 * (t ** 1.9))
		b = int(12 + 10 * (1.0 - t))
		for x in range(w):
			px[x, y] = (min(255, r), min(255, g), min(255, b), 255)

	overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(overlay, "RGBA")

	# Rising horizon blaze glow band
	for y in range(360, h):
		t = (y - 360) / float(h - 360)
		d.line([(0, y), (w, y)], fill=(195, 34, 18, int(92 * t)))

	# Massive glowing crimson-scarlet moon (upper right-center)
	mx, my = 670, 118
	for rad, col in [
		(136, (118, 12, 18, 42)),
		(108, (168, 18, 24, 72)),
		(82, (218, 26, 30, 126)),
		(62, (246, 44, 38, 255)),
		(53, (255, 86, 52, 255)),
	]:
		d.ellipse([mx - rad, my - rad, mx + rad, my + rad], fill=col)

	# Scorched moon craters & nine-tail flame ring arcs
	for cx, cy, cr in [(650, 104, 15), (688, 132, 19), (674, 86, 9), (640, 134, 10)]:
		d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=(190, 22, 26, 145))

	d.arc([mx - 96, my - 96, mx + 96, my + 96], 15, 165, fill=(255, 96, 52, 95), width=2)
	d.arc([mx - 96, my - 96, mx + 96, my + 96], 195, 345, fill=(255, 96, 52, 95), width=2)

	# Distant spectral burning fox tails crest silhouette
	fx, fy = 195, 384
	sil = (28, 6, 12, 225)
	ember_rim = (210, 46, 26, 92)
	for i in range(9):
		ang = math.radians(-152 + i * 14)
		ex = fx + int(math.cos(ang) * 58)
		ey = fy + int(math.sin(ang) * 48)
		mx_t = fx + int(math.cos(ang) * 32)
		my_t = fy + int(math.sin(ang) * 30) - 5
		d.line([(fx, fy + 4), (mx_t, my_t), (ex, ey)], fill=ember_rim, width=6)
		d.line([(fx, fy + 4), (mx_t, my_t), (ex, ey)], fill=sil, width=3)
	d.polygon([(fx - 14, fy + 14), (fx + 14, fy + 14), (fx + 10, fy - 6), (fx - 8, fy - 2)], fill=sil)
	d.polygon([(fx + 4, fy - 14), (fx + 20, fy - 14), (fx + 26, fy - 6), (fx + 8, fy - 4)], fill=sil)
	d.polygon([(fx + 6, fy - 14), (fx + 9, fy - 28), (fx + 13, fy - 14)], fill=sil)
	d.polygon([(fx + 13, fy - 14), (fx + 17, fy - 27), (fx + 20, fy - 14)], fill=sil)
	d.rectangle([fx + 14, fy - 12, fx + 17, fy - 10], fill=(255, 78, 42, 230))

	# Rising ember sparks across sky
	for i in range(95):
		sx = (i * 149 + 37) % (w - 4) + 2
		sy = (i * 83 + 23) % (h - 20) + 10
		a = 95 + (i % 5) * 32
		col = (255, 118, 42, a) if i % 3 == 0 else (238, 44, 52, a // 2)
		d.rectangle([sx, sy, sx + (1 if i % 4 else 2), sy + (1 if i % 5 else 2)], fill=col)

	img = Image.alpha_composite(img, overlay)
	img.save(SPRITES_DIR / "nn_blazing_sky_bg.png")


def generate_blazing_far() -> None:
	# 960x280: Massive dark citadel keeps with broken pagoda eaves & fire-lit tower slits
	w, h = 960, 280
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	dark = (16, 6, 10, 255)
	darker = (10, 4, 7, 255)
	trim = (128, 22, 28, 200)
	fire_hi = (255, 108, 36, 220)
	fire_mid = (224, 48, 28, 175)

	# Distant dark citadel rampart base
	d.rectangle([0, 212, w, h], fill=dark)

	def draw_fire_tower(cx: int, top_y: int, width: int, tiers: int) -> None:
		# Stepped imperial fortress keep with burning roof edges
		cur_w = width
		cur_y = h - 18
		tier_h = max(28, (cur_y - top_y) // tiers)
		for t in range(tiers):
			tw = int(cur_w * (1.0 - t * 0.14))
			y0 = cur_y - tier_h
			d.rectangle([cx - tw // 2, y0, cx + tw // 2, cur_y], fill=darker if t % 2 else dark, outline=trim)
			# Swept pagoda eave
			ew = tw + 26
			d.polygon([
				(cx - ew // 2, y0 + 6),
				(cx - tw // 2, y0 - 8),
				(cx + tw // 2, y0 - 8),
				(cx + ew // 2, y0 + 6),
			], fill=darker, outline=fire_mid)
			# Glowing fire-lit narrow fortress windows
			for wx in (-tw // 4, 0, tw // 4):
				if tw > 52 or wx == 0:
					d.rectangle([cx + wx - 3, y0 + 8, cx + wx + 3, y0 + 20], fill=fire_mid)
					d.rectangle([cx + wx - 1, y0 + 11, cx + wx + 1, y0 + 18], fill=fire_hi)
			cur_y = y0 - 4

		# Flame tongue licking up from broken top roof
		d.polygon([(cx - 12, cur_y + 2), (cx - 4, cur_y - 24), (cx + 3, cur_y - 10), (cx + 10, cur_y - 28), (cx + 14, cur_y + 2)], fill=fire_mid)
		d.polygon([(cx - 6, cur_y + 2), (cx, cur_y - 16), (cx + 7, cur_y + 2)], fill=fire_hi)

	draw_fire_tower(145, 76, 118, 3)
	draw_fire_tower(460, 44, 152, 4)
	draw_fire_tower(810, 82, 126, 3)

	# Damaged wooden palisade silhouettes along battlements
	for px_x in range(28, w - 20, 44):
		if 85 < px_x < 210 or 380 < px_x < 540 or 740 < px_x < 880:
			continue
		ph = 18 + (px_x % 17)
		d.rectangle([px_x, 212 - ph, px_x + 9, 212], fill=dark, outline=(96, 20, 22, 190))
		if (px_x // 44) % 3 == 0:
			d.polygon([(px_x, 212 - ph), (px_x + 4, 196 - ph), (px_x + 9, 212 - ph)], fill=fire_mid)

	img.save(SPRITES_DIR / "nn_blazing_far.png")


def generate_blazing_mid() -> None:
	# 960x220: Midground burning wooden pavilions, broken torii beams & glowing ash glow
	w, h = 960, 220
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	charred = (20, 9, 12, 255)
	roof_dark = (28, 10, 14, 255)
	ember_line = (218, 56, 26, 215)
	amber_spark = (255, 134, 44, 235)

	d.rectangle([0, 174, w, h], fill=charred)
	for cx in (165, 485, 795):
		# Half-collapsed pavilion posts & broken charred crossbeam
		d.rectangle([cx - 72, 92, cx - 58, 176], fill=charred, outline=ember_line)
		d.rectangle([cx + 58, 96, cx + 72, 176], fill=charred, outline=ember_line)
		# Tilted / snapped roof section
		d.polygon([
			(cx - 96, 98),
			(cx - 6, 72),
			(cx + 18, 86),
			(cx - 88, 110),
		], fill=roof_dark, outline=ember_line)
		d.polygon([
			(cx + 22, 84),
			(cx + 96, 108),
			(cx + 88, 120),
			(cx + 18, 96),
		], fill=roof_dark, outline=ember_line)
		# Burning pavilion rafters
		d.polygon([(cx - 12, 82), (cx - 2, 54), (cx + 8, 82)], fill=ember_line)
		d.polygon([(cx - 6, 82), (cx, 62), (cx + 5, 82)], fill=amber_spark)
		d.polygon([(cx - 66, 92), (cx - 60, 74), (cx - 54, 92)], fill=ember_line)

	# Glowing furnace glow cracks along midground parapet
	for x in range(20, w - 30, 88):
		d.line([(x, 186), (x + 22, 198), (x + 14, 212)], fill=ember_line, width=2)
		d.point((x + 12, 192), fill=amber_spark)

	img.save(SPRITES_DIR / "nn_blazing_mid.png")


def generate_blazing_platform_tile() -> None:
	# 64x28: Black stone courtyard surface with glowing red energy cracks
	w, h = 64, 28
	img = Image.new("RGBA", (w, h), (16, 8, 12, 255))
	d = ImageDraw.Draw(img, "RGBA")

	# Black carved stone top edge + ember rim highlight
	d.rectangle([0, 0, w - 1, 5], fill=(32, 14, 18, 255))
	d.line([(0, 0), (w - 1, 0)], fill=(235, 62, 38, 255))
	d.line([(0, 1), (w - 1, 1)], fill=(128, 24, 28, 220))

	# Stone block seams
	for sx in (0, 21, 42):
		d.line([(sx, 6), (sx, h - 1)], fill=(8, 4, 7, 255), width=2)
		d.rectangle([sx + 2, 8, sx + 18, h - 4], fill=(24, 11, 16, 255))

	# Supernatural red energy cracks across stone surface & joints
	for pts in [
		[(8, 2), (14, 10), (11, 18), (18, 26)],
		[(29, 3), (36, 12), (31, 22)],
		[(50, 2), (45, 11), (53, 19), (48, 26)],
	]:
		d.line(pts, fill=(185, 22, 28, 225), width=2)
		d.line(pts[:2], fill=(255, 104, 48, 240), width=1)

	d.line([(0, h - 1), (w - 1, h - 1)], fill=(96, 16, 24, 230))
	img.save(SPRITES_DIR / "nn_blazing_platform_tile.png")


def generate_blazing_bridge() -> None:
	# 64x22: Charred wooden elevated walkway with iron straps & scorched ember cracks
	w, h = 64, 22
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	d.rectangle([0, 0, w - 1, 19], fill=(28, 12, 14, 255), outline=(12, 5, 8, 255))
	d.line([(0, 0), (w - 1, 0)], fill=(255, 92, 42, 255))
	d.line([(0, 1), (w - 1, 1)], fill=(168, 36, 26, 230))

	# Charred plank joints + iron straps
	for bx in (0, 16, 32, 48):
		d.rectangle([bx + 1, 3, bx + 14, 16], fill=(38, 16, 18, 255))
		d.line([(bx + 15, 2), (bx + 15, 19)], fill=(10, 4, 6, 255), width=2)
	for ix in (14, 46):
		d.rectangle([ix, 1, ix + 4, 20], fill=(46, 22, 28, 255))
		d.point((ix + 2, 5), fill=(255, 82, 44, 230))
		d.point((ix + 2, 14), fill=(255, 82, 44, 230))

	# Glowing bottom ember cracks
	for cx in (6, 24, 39, 54):
		d.line([(cx, 9), (cx + 4, 14), (cx + 2, 19)], fill=(235, 58, 28, 220), width=1)

	img.save(SPRITES_DIR / "nn_blazing_bridge.png")


def generate_blazing_facade() -> None:
	# 128x128: Black stone underwall with glowing red energy cracks & ancient fox seal markings
	w, h = 128, 128
	img = Image.new("RGBA", (w, h), (13, 6, 10, 255))
	d = ImageDraw.Draw(img, "RGBA")

	for row in range(4):
		y0 = row * 32
		d.line([(0, y0), (w - 1, y0)], fill=(7, 3, 5, 255), width=2)
		offset = 32 if (row % 2) else 0
		for bx in range(offset, w, 64):
			d.line([(bx, y0), (bx, y0 + 31)], fill=(7, 3, 5, 255), width=2)
			d.rectangle([bx + 4, y0 + 4, (bx + 58) % w if bx + 58 < w else w - 2, y0 + 27], fill=(20, 9, 14, 255))

	# Glowing red energy cracks across masonry
	cracks = [
		[(18, 6), (26, 28), (19, 52), (32, 76), (24, 108)],
		[(78, 12), (88, 36), (82, 62), (96, 86), (88, 122)],
		[(46, 36), (62, 50), (58, 72)],
	]
	for pts in cracks:
		d.line(pts, fill=(145, 18, 24, 175), width=4)
		d.line(pts, fill=(228, 38, 32, 220), width=2)
		d.line(pts[:3], fill=(255, 122, 56, 235), width=1)

	# Carved red fox diamond mark
	cx, cy = 64, 64
	d.polygon([(cx, cy - 12), (cx + 10, cy), (cx, cy + 12), (cx - 10, cy)], outline=(240, 48, 56, 190))
	d.polygon([(cx - 4, cy - 4), (cx - 1, cy - 9), (cx, cy - 3)], fill=(255, 92, 52, 200))
	d.polygon([(cx + 4, cy - 4), (cx + 1, cy - 9), (cx, cy - 3)], fill=(255, 92, 52, 200))

	img.save(SPRITES_DIR / "nn_blazing_facade.png")


def generate_blazing_pillar() -> None:
	# 32x64: Burnt charred fortress pillar with iron rings & glowing crimson energy vein
	w, h = 32, 64
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	d.rectangle([5, 0, 26, 63], fill=(22, 10, 14, 255), outline=(10, 4, 7, 255))
	d.rectangle([8, 0, 13, 63], fill=(34, 14, 18, 255))
	d.line([(16, 0), (15, 22), (17, 44), (16, 63)], fill=(226, 44, 34, 220), width=2)
	d.line([(16, 8), (15, 22)], fill=(255, 136, 54, 235), width=1)

	for ry in (8, 30, 52):
		d.rectangle([3, ry, 28, ry + 5], fill=(42, 18, 22, 255), outline=(12, 5, 8, 255))
		d.line([(5, ry + 2), (26, ry + 2)], fill=(235, 58, 38, 210))

	img.save(SPRITES_DIR / "nn_blazing_pillar.png")


def generate_blazing_brazier() -> None:
	# 44x64: Fire-lit courtyard tower brazier with crimson-amber flame & fox pedestal
	w, h = 44, 64
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	# Pedestal base & iron bowl
	d.polygon([(10, 63), (34, 63), (28, 42), (16, 42)], fill=(22, 10, 14, 255), outline=(10, 4, 7, 255))
	d.polygon([(6, 30), (38, 30), (31, 42), (13, 42)], fill=(34, 14, 18, 255), outline=(218, 48, 32, 220))
	# Red glowing fox mark on pedestal
	d.polygon([(22, 48), (27, 54), (22, 60), (17, 54)], fill=(238, 44, 48, 210))

	# Roaring supernatural crimson-amber brazier fire
	d.polygon([(10, 30), (15, 12), (20, 20), (22, 4), (27, 18), (33, 10), (35, 30)], fill=(228, 42, 26, 225))
	d.polygon([(14, 30), (19, 16), (22, 10), (26, 17), (30, 30)], fill=(255, 124, 38, 240))
	d.polygon([(18, 30), (22, 18), (26, 30)], fill=(255, 218, 118, 245))

	img.save(SPRITES_DIR / "nn_blazing_brazier.png")


def generate_blazing_banner() -> None:
	# 48x96: Torn cursed crimson fox war banner hung from charred wooden pole
	w, h = 48, 96
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	# Pole & crossbar
	d.rectangle([22, 4, 25, 95], fill=(28, 14, 16, 255))
	d.rectangle([6, 12, 41, 16], fill=(42, 16, 18, 255), outline=(218, 52, 34, 210))
	# Torn crimson banner cloth
	d.polygon([
		(10, 17), (37, 17), (37, 74), (30, 66), (24, 78), (18, 65), (10, 72)
	], fill=(72, 10, 18, 235), outline=(228, 46, 52, 225))

	# Glowing nine-tail fox emblem in center
	cx, cy = 24, 42
	d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], outline=(255, 92, 56, 235), width=2)
	d.polygon([(cx - 5, cy - 2), (cx - 2, cy - 8), (cx, cy - 2)], fill=(255, 134, 58, 240))
	d.polygon([(cx + 5, cy - 2), (cx + 2, cy - 8), (cx, cy - 2)], fill=(255, 134, 58, 240))
	d.polygon([(cx - 6, cy), (cx + 6, cy), (cx, cy + 8)], fill=(246, 58, 48, 235))

	img.save(SPRITES_DIR / "nn_blazing_banner.png")


def generate_blazing_orb_2() -> None:
	# 24x24: Distinct visual identity for Double-Fireball 2nd Shot (scarlet-amber blazing star comet)
	w, h = 24, 24
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	cx, cy = 12, 12
	# Outer scarlet flare corona
	d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=(215, 28, 28, 95))
	# 4-point sharp demonic star spikes for clear visual separation from 1st crimson orb
	d.polygon([
		(cx, 1), (cx + 3, cy - 3), (22, cy), (cx + 3, cy + 3),
		(cx, 22), (cx - 3, cy + 3), (1, cy), (cx - 3, cy - 3),
	], fill=(255, 68, 26, 245))
	# Inner blazing orange-gold ring & white-hot core
	d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=(255, 128, 34, 255))
	d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(255, 232, 152, 255))

	img.save(SPRITES_DIR / "nn_fox_blazing_orb_2.png")


def main() -> None:
	SPRITES_DIR.mkdir(parents=True, exist_ok=True)
	generate_blazing_sky_bg()
	generate_blazing_far()
	generate_blazing_mid()
	generate_blazing_platform_tile()
	generate_blazing_bridge()
	generate_blazing_facade()
	generate_blazing_pillar()
	generate_blazing_brazier()
	generate_blazing_banner()
	generate_blazing_orb_2()
	print("Generated Stage 18 Blazing Courtyard + Fireball #2 assets successfully.")


if __name__ == "__main__":
	main()
