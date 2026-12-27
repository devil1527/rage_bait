"""Generate original World 4 Stage 19 ('Inferno of Nine Tails') environment tiles,
burning citadel parallax/props featuring a massive nine-tailed fox emblem background,
and third-shot Inferno Vortex Star Fireball sprite.
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path(r"c:\AntiGravity\Games\rage_bait\assets\sprites")


def generate_inferno_sky_bg() -> None:
	# 960x540: Deep blood-crimson sky engulfed in inferno glow + massive 9-tailed fox emblem in background
	w, h = 960, 540
	img = Image.new("RGBA", (w, h), (10, 2, 7, 255))
	px = img.load()

	for y in range(h):
		t = y / (h - 1)
		r = int(14 + 98 * (t ** 1.38))
		g = int(3 + 12 * (t ** 2.2))
		b = int(12 + 18 * math.sin(t * math.pi))
		for x in range(w):
			px[x, y] = (min(255, r), min(255, g), min(255, b), 255)

	overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(overlay, "RGBA")

	# Intense inferno furnace blaze along lower horizon
	for y in range(300, h):
		t = (y - 300) / float(h - 300)
		d.line([(0, y), (w, y)], fill=(215, 24, 28, int(112 * (t ** 1.2))))

	# Eclipsed crimson moon high right
	mx, my = 745, 98
	for rad, col in [
		(112, (120, 8, 22, 38)),
		(88, (176, 14, 30, 68)),
		(64, (226, 20, 38, 130)),
		(48, (248, 36, 52, 245)),
	]:
		d.ellipse([mx - rad, my - rad, mx + rad, my + rad], fill=col)
	d.ellipse([mx - 34, my - 34, mx + 34, my + 34], fill=(24, 4, 12, 228))
	d.arc([mx - 52, my - 52, mx + 52, my + 52], 0, 360, fill=(255, 84, 72, 165), width=2)

	# MASSIVE NINE-TAILED FOX EMBLEM prominently looming behind fortress mist
	ex, ey = 440, 236
	seal_outer = (224, 24, 44, 78)
	seal_mid = (255, 52, 62, 108)
	seal_dark = (22, 4, 11, 210)
	seal_core = (255, 96, 68, 135)

	# Concentric supernatural crest circles
	for rad, col, wid in [(156, seal_outer, 4), (138, seal_mid, 2), (92, seal_outer, 2)]:
		d.ellipse([ex - rad, ey - rad, ex + rad, ey + rad], outline=col, width=wid)

	# 9 sweeping radiating fox-tail flame blades fanning across upper crest
	for i in range(9):
		ang = math.radians(-168 + i * 19.5)
		mid_r = 96
		tip_r = 166 if i % 2 == 0 else 148
		p1 = (ex + int(math.cos(ang - 0.14) * 42), ey + int(math.sin(ang - 0.14) * 42))
		p2 = (ex + int(math.cos(ang + 0.14) * 42), ey + int(math.sin(ang + 0.14) * 42))
		pm = (ex + int(math.cos(ang + 0.08) * mid_r), ey + int(math.sin(ang + 0.08) * mid_r))
		pt = (ex + int(math.cos(ang) * tip_r), ey + int(math.sin(ang) * tip_r))
		d.polygon([p1, pm, pt, p2], fill=seal_outer, outline=seal_mid)
		d.line([(ex, ey), pm, pt], fill=seal_core, width=2)

	# Monumental central fox head crest silhouette + piercing twin crimson eyes
	d.polygon([
		(ex - 44, ey - 8),
		(ex - 36, ey - 66),
		(ex - 14, ey - 24),
		(ex + 14, ey - 24),
		(ex + 36, ey - 66),
		(ex + 44, ey - 8),
		(ex, ey + 48),
	], fill=seal_dark, outline=seal_mid)
	# Glowing inner diamond forehead mark + fierce slanted eyes
	d.polygon([(ex, ey - 18), (ex + 7, ey - 4), (ex, ey + 10), (ex - 7, ey - 4)], fill=seal_core)
	d.polygon([(ex - 26, ey - 4), (ex - 10, ey + 4), (ex - 22, ey + 9)], fill=(255, 72, 68, 225))
	d.polygon([(ex + 26, ey - 4), (ex + 10, ey + 4), (ex + 22, ey + 9)], fill=(255, 72, 68, 225))

	# Dense inferno cinder sparks rising across night sky
	for i in range(120):
		sx = (i * 173 + 29) % (w - 4) + 2
		sy = (i * 97 + 17) % (h - 14) + 6
		a = 96 + (i % 5) * 32
		col = (255, 72, 54, a) if i % 3 else (255, 148, 62, a)
		d.rectangle([sx, sy, sx + (1 if i % 3 else 2), sy + (1 if i % 4 else 2)], fill=col)

	img = Image.alpha_composite(img, overlay)
	img.save(SPRITES_DIR / "nn_inferno_sky_bg.png")


def generate_inferno_far() -> None:
	# 960x280: Gigantic jagged ancient fortress silhouette surrounded by fire
	w, h = 960, 280
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	black = (10, 3, 7, 255)
	dark_red = (18, 5, 9, 255)
	crim_edge = (186, 24, 38, 210)
	flame_red = (232, 38, 36, 215)
	flame_hot = (255, 126, 48, 235)

	d.rectangle([0, 216, w, h], fill=black)

	def draw_citadel_Spire(cx: int, top_y: int, bw: int, tiers: int) -> None:
		cur_y = h - 14
		th = max(26, (cur_y - top_y) // tiers)
		for t in range(tiers):
			tw = int(bw * (1.0 - t * 0.16))
			y0 = cur_y - th
			d.rectangle([cx - tw // 2, y0, cx + tw // 2, cur_y], fill=dark_red if t % 2 else black, outline=crim_edge)
			ew = tw + 34
			# Aggressive upward-horned Japanese fortress roof eaves
			d.polygon([
				(cx - ew // 2, y0 + 2),
				(cx - tw // 2, y0 - 11),
				(cx + tw // 2, y0 - 11),
				(cx + ew // 2, y0 + 2),
				(cx + ew // 2 - 8, y0 + 8),
				(cx - ew // 2 + 8, y0 + 8),
			], fill=black, outline=flame_red)
			for wx in (-tw // 4, 0, tw // 4):
				if tw > 58 or wx == 0:
					d.rectangle([cx + wx - 3, y0 + 9, cx + wx + 3, y0 + 22], fill=flame_red)
					d.rectangle([cx + wx - 1, y0 + 11, cx + wx + 1, y0 + 19], fill=flame_hot)
			cur_y = y0 - 3
		# Towering fortress ornament spike + roaring blaze
		d.polygon([(cx - 4, cur_y), (cx, cur_y - 26), (cx + 4, cur_y)], fill=black, outline=crim_edge)
		d.polygon([(cx - 18, cur_y), (cx - 8, cur_y - 28), (cx, cur_y - 12), (cx + 10, cur_y - 32), (cx + 18, cur_y)], fill=flame_red)
		d.polygon([(cx - 8, cur_y), (cx, cur_y - 18), (cx + 8, cur_y)], fill=flame_hot)

	draw_citadel_Spire(150, 56, 146, 4)
	draw_citadel_Spire(480, 26, 194, 5)
	draw_citadel_Spire(815, 62, 144, 4)

	# Continuous fire rim behind battlement walls
	for fx in range(0, w, 28):
		fh = 18 + (fx * 7) % 24
		d.polygon([(fx, 218), (fx + 14, 218 - fh), (fx + 28, 218)], fill=flame_red)
		d.polygon([(fx + 7, 218), (fx + 14, 218 - fh // 2), (fx + 21, 218)], fill=flame_hot)

	img.save(SPRITES_DIR / "nn_inferno_far.png")


def generate_inferno_mid() -> None:
	# 960x220: Midground burning fortress rooftops & broken arched bridges
	w, h = 960, 220
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	hull = (16, 5, 9, 255)
	roof = (24, 7, 13, 255)
	edge = (212, 32, 42, 220)
	fire = (255, 110, 40, 230)

	# Lower glowing caldera floor shadow
	d.rectangle([0, 178, w, h], fill=hull)

	# Broken arched fortress bridges between burning roof segments
	for bx in (70, 390, 710):
		d.polygon([(bx, 178), (bx + 42, 114), (bx + 92, 118), (bx + 84, 134), (bx + 18, 178)], fill=roof, outline=edge)
		d.polygon([(bx + 188, 178), (bx + 142, 118), (bx + 114, 126), (bx + 122, 138), (bx + 168, 178)], fill=roof, outline=edge)
		d.rectangle([bx + 46, 116, bx + 54, 178], fill=hull, outline=edge)
		d.rectangle([bx + 134, 120, bx + 142, 178], fill=hull, outline=edge)
		# Fires burning across broken bridge tips
		d.polygon([(bx + 80, 118), (bx + 88, 92), (bx + 96, 118)], fill=edge)
		d.polygon([(bx + 112, 124), (bx + 120, 98), (bx + 128, 124)], fill=fire)

	# Burning fortress gables
	for gx in (280, 610, 900):
		d.polygon([(gx - 68, 112), (gx, 74), (gx + 68, 112)], fill=roof, outline=edge)
		d.rectangle([gx - 52, 112, gx + 52, 178], fill=hull, outline=edge)
		d.polygon([(gx - 18, 86), (gx - 4, 52), (gx + 10, 76), (gx + 20, 56), (gx + 24, 88)], fill=edge)
		d.polygon([(gx - 8, 86), (gx + 2, 62), (gx + 12, 86)], fill=fire)

	img.save(SPRITES_DIR / "nn_inferno_mid.png")


def generate_inferno_platform_tile() -> None:
	# 64x28: Heavy black volcanic fortress stone slab with deep crimson energy seams
	w, h = 64, 28
	img = Image.new("RGBA", (w, h), (13, 5, 9, 255))
	d = ImageDraw.Draw(img, "RGBA")

	d.rectangle([0, 0, w - 1, 5], fill=(28, 9, 14, 255))
	d.line([(0, 0), (w - 1, 0)], fill=(255, 58, 56, 255))
	d.line([(0, 1), (w - 1, 1)], fill=(158, 20, 32, 235))

	for sx in (0, 32):
		d.line([(sx, 6), (sx, h - 1)], fill=(6, 2, 4, 255), width=2)
		d.rectangle([sx + 3, 8, sx + 28, h - 4], fill=(20, 8, 13, 255))
		# Carved glowing crimson energy diamond & horizontal conduit
		cx = sx + 16
		d.polygon([(cx, 11), (cx + 5, 16), (cx, 21), (cx - 5, 16)], outline=(238, 38, 56, 230))
		d.line([(sx + 4, 16), (cx - 6, 16)], fill=(185, 22, 34, 210), width=1)
		d.line([(cx + 6, 16), (sx + 28, 16)], fill=(185, 22, 34, 210), width=1)

	d.line([(0, h - 1), (w - 1, h - 1)], fill=(120, 16, 28, 240))
	img.save(SPRITES_DIR / "nn_inferno_platform_tile.png")


def generate_inferno_bridge() -> None:
	# 64x22: Burning fortress rooftop/bridge deck with deep crimson top rim & jagged iron plates
	w, h = 64, 22
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	d.rectangle([0, 0, w - 1, 19], fill=(24, 8, 12, 255), outline=(10, 3, 6, 255))
	d.line([(0, 0), (w - 1, 0)], fill=(255, 76, 62, 255))
	d.line([(0, 1), (w - 1, 1)], fill=(188, 26, 40, 235))

	for bx in (0, 16, 32, 48):
		d.rectangle([bx + 1, 3, bx + 14, 15], fill=(32, 11, 17, 255))
		d.line([(bx + 15, 2), (bx + 15, 19)], fill=(8, 2, 5, 255), width=2)
		d.rectangle([bx + 6, 8, bx + 9, 10], fill=(242, 46, 56, 225))
	d.line([(0, 18), (w - 1, 18)], fill=(215, 36, 44, 215))

	img.save(SPRITES_DIR / "nn_inferno_bridge.png")


def generate_inferno_facade() -> None:
	# 128x128: Dark crimson & black fortress stonework with deep supernatural red veins
	w, h = 128, 128
	img = Image.new("RGBA", (w, h), (11, 4, 8, 255))
	d = ImageDraw.Draw(img, "RGBA")

	for row in range(4):
		y0 = row * 32
		d.line([(0, y0), (w - 1, y0)], fill=(6, 2, 4, 255), width=2)
		off = 32 if (row % 2) else 0
		for bx in range(off, w, 64):
			d.line([(bx, y0), (bx, y0 + 31)], fill=(6, 2, 4, 255), width=2)
			d.rectangle([bx + 4, y0 + 4, min(w - 2, bx + 58), y0 + 27], fill=(17, 6, 11, 255))

	for pts in [
		[(22, 4), (30, 34), (24, 66), (36, 98), (28, 126)],
		[(88, 8), (80, 42), (92, 74), (84, 118)],
	]:
		d.line(pts, fill=(148, 14, 30, 170), width=4)
		d.line(pts, fill=(238, 36, 52, 230), width=2)
		d.line(pts[:3], fill=(255, 110, 72, 240), width=1)

	img.save(SPRITES_DIR / "nn_inferno_facade.png")


def generate_inferno_pillar() -> None:
	# 32x64: Heavy obsidian support beam with crimson steel bands & glowing red core conduit
	w, h = 32, 64
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	d.rectangle([5, 0, 26, 63], fill=(18, 6, 11, 255), outline=(8, 2, 5, 255))
	d.rectangle([14, 0, 17, 63], fill=(215, 28, 44, 215))
	d.line([(15, 0), (15, 63)], fill=(255, 102, 76, 225))
	for ry in (8, 30, 52):
		d.rectangle([3, ry, 28, ry + 5], fill=(38, 12, 18, 255), outline=(235, 42, 56, 215))

	img.save(SPRITES_DIR / "nn_inferno_pillar.png")


def generate_inferno_spire_totem() -> None:
	# 48x96: Dangerous horned crimson fortress spirit-fire obelisk totem
	w, h = 48, 96
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	# Horned obsidian pylon
	d.polygon([(8, 95), (40, 95), (34, 40), (42, 26), (29, 32), (24, 22), (19, 32), (6, 26), (14, 40)], fill=(18, 5, 10, 255), outline=(228, 36, 48, 230))
	d.rectangle([22, 42, 25, 88], fill=(238, 38, 58, 225))
	d.polygon([(24, 48), (31, 58), (24, 68), (17, 58)], outline=(255, 96, 68, 235))

	# Roaring deep crimson-orange fire crown above horns
	d.polygon([(12, 28), (17, 10), (22, 18), (24, 2), (29, 17), (35, 9), (37, 28)], fill=(230, 32, 44, 225))
	d.polygon([(17, 28), (22, 13), (24, 8), (28, 15), (31, 28)], fill=(255, 106, 44, 240))
	d.polygon([(20, 28), (24, 16), (28, 28)], fill=(255, 222, 130, 245))

	img.save(SPRITES_DIR / "nn_inferno_spire_totem.png")


def generate_inferno_orb_3() -> None:
	# 24x24: Visual identity #3 for Triple Fireball 3rd Shot (6-point Crimson-Magenta Vortex Star)
	w, h = 24, 24
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	d = ImageDraw.Draw(img, "RGBA")

	cx, cy = 12, 12
	# Intense magenta-scarlet outer aura ring
	d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=(195, 18, 92, 110))
	# 6-point sharp swirling vortex spikes (distinct silhouette vs Orb 1 ring & Orb 2 4-point cross)
	pts = []
	for k in range(12):
		ang = math.radians(k * 30.0 - 90.0)
		rad = 11.0 if (k % 2 == 0) else 4.8
		pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
	d.polygon(pts, fill=(255, 38, 116, 250), outline=(255, 150, 195, 240))
	# Inner blaze ring + brilliant white-gold eye
	d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=(255, 108, 156, 255))
	d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=(255, 244, 212, 255))

	img.save(SPRITES_DIR / "nn_fox_inferno_orb_3.png")


def main() -> None:
	SPRITES_DIR.mkdir(parents=True, exist_ok=True)
	generate_inferno_sky_bg()
	generate_inferno_far()
	generate_inferno_mid()
	generate_inferno_platform_tile()
	generate_inferno_bridge()
	generate_inferno_facade()
	generate_inferno_pillar()
	generate_inferno_spire_totem()
	generate_inferno_orb_3()
	print("Generated Stage 19 Inferno of Nine Tails + 3rd Fireball assets successfully.")


if __name__ == "__main__":
	main()
