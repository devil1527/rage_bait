"""Generate bespoke 48x56 pixel-art sprites for World 3 Final Boss: Shadow Master (Stage 15)."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("c:/AntiGravity/Games/rage_bait/assets/sprites")


def _draw_shadow_master_frame(mode: str) -> Image.Image:
	img = Image.new("RGBA", (48, 56), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Obsidian-void & imperial crimson palette (distinct silhouette + grandmaster armor)
	outline = (10, 6, 14, 255)
	obsidian_dark = (18, 16, 26, 255)
	obsidian_mid = (32, 26, 44, 255)
	armor_slate = (52, 46, 68, 255)
	armor_hi = (88, 78, 110, 255)
	crimson_deep = (138, 14, 34, 255)
	crimson_mid = (212, 26, 56, 255)
	crimson_bright = (255, 68, 92, 255)
	gold_accent = (242, 196, 86, 255)
	steel_edge = (232, 240, 255, 255)
	skin = (214, 176, 148, 255)

	bx = 0
	by = 0
	if mode == "prepare":
		by = 3
		bx = -1
	elif mode == "lunge":
		by = 4
		bx = 3
	elif mode == "recover":
		by = 4
		bx = -1
	elif mode == "hurt":
		by = 1
		bx = -3
	elif mode == "phase":
		by = -2
	elif mode == "defeat":
		by = 10

	# Sweeping high imperial shadow-crimson cape / scarf behind shoulders
	if mode != "defeat":
		cape_pts = [
			(14 + bx, 18 + by),
			(3 + bx, 28 + by),
			(2 + bx, 46 + by),
			(12 + bx, 49 + by),
			(19 + bx, 38 + by),
		]
		if mode == "lunge":
			cape_pts = [
				(15 + bx, 20 + by),
				(1, 22 + by),
				(0, 34 + by),
				(11 + bx, 42 + by),
				(20 + bx, 36 + by),
			]
		elif mode == "phase":
			cape_pts = [
				(13 + bx, 17 + by),
				(0, 14 + by),
				(2, 42 + by),
				(14, 50),
				(22, 37),
			]
		d.polygon(cape_pts, fill=crimson_deep, outline=outline)
		d.line([cape_pts[1], cape_pts[2]], fill=crimson_mid, width=2)
		if mode in ("prepare", "phase", "clone_cast"):
			d.line([cape_pts[0], cape_pts[1]], fill=crimson_bright, width=1)

	# Dual layered Kabuto war-helmet & high crescent master crest
	hx = 18 + bx
	hy = 5 + by
	# Wide armored Kabuto neck/cheek guards (Shikoro)
	d.polygon(
		[(hx - 3, hy + 11), (hx + 16, hy + 11), (hx + 14, hy + 16), (hx - 2, hy + 16)],
		fill=obsidian_mid,
		outline=outline,
	)
	d.line([(hx - 2, hy + 14), (hx + 14, hy + 14)], fill=crimson_mid, width=1)
	# Crown skull dome
	d.rectangle([hx, hy + 3, hx + 13, hy + 12], fill=obsidian_dark, outline=outline)
	d.line([(hx + 1, hy + 4), (hx + 12, hy + 4)], fill=armor_slate, width=1)
	# Tall sweeping obsidian & crimson master crescent horns (V-crest maedate!)
	d.polygon([(hx + 7, hy + 4), (hx + 1, hy - 3), (hx + 5, hy + 5)], fill=crimson_mid, outline=outline)
	d.polygon([(hx + 8, hy + 4), (hx + 16, hy - 4), (hx + 10, hy + 5)], fill=crimson_bright, outline=outline)
	d.rectangle([hx + 6, hy + 3, hx + 9, hy + 6], fill=gold_accent)

	# Shadowed Oni-cloth half-mask + razor crimson visor eye glow
	d.rectangle([hx + 3, hy + 8, hx + 12, hy + 13], fill=(12, 8, 16, 255))
	d.rectangle([hx + 4, hy + 8, hx + 7, hy + 10], fill=skin)
	eye_col = crimson_bright if mode != "defeat" else (110, 32, 42, 255)
	d.rectangle([hx + 7, hy + 9, hx + 12, hy + 10], fill=eye_col)
	if mode not in ("defeat", "recover"):
		d.point((hx + 11, hy + 9), fill=(255, 224, 210, 255))
	if mode == "recover":
		# Subtle golden fatigue rim during vulnerable recovery
		d.rectangle([hx + 6, hy + 9, hx + 11, hy + 10], fill=(255, 198, 92, 255))

	# Broad armored chestplate + crimson shoulder pauldrons (Sode)
	tx = 16 + bx
	ty = 21 + by
	d.rectangle([tx, ty, tx + 15, ty + 16], fill=obsidian_mid, outline=outline)
	# Crimson-edged layered pauldrons (left & front shoulder plates)
	d.polygon([(tx - 3, ty + 1), (tx + 5, ty), (tx + 4, ty + 8), (tx - 2, ty + 8)], fill=armor_slate, outline=outline)
	d.line([(tx - 2, ty + 7), (tx + 3, ty + 7)], fill=crimson_mid, width=1)
	d.polygon([(tx + 11, ty), (tx + 18, ty + 1), (tx + 17, ty + 8), (tx + 12, ty + 8)], fill=armor_slate, outline=outline)
	d.line([(tx + 12, ty + 7), (tx + 17, ty + 7)], fill=crimson_bright, width=1)
	# Chest seal & armored waist obi belt
	d.line([(tx + 3, ty + 3), (tx + 12, ty + 11)], fill=crimson_mid, width=2)
	d.rectangle([tx + 1, ty + 12, tx + 14, ty + 16], fill=crimson_deep, outline=outline)
	d.rectangle([tx + 6, ty + 13, tx + 9, ty + 15], fill=gold_accent)

	# Katana blade, arms, and iconic pose action
	if mode == "idle":
		# Katana held diagonally forward in disciplined guard
		d.rectangle([tx + 11, ty + 5, tx + 21, ty + 9], fill=obsidian_dark, outline=outline)
		d.line([(tx + 17, ty + 10), (tx + 28, ty - 6)], fill=steel_edge, width=2)
		d.line([(tx + 18, ty + 10), (tx + 29, ty - 5)], fill=crimson_mid, width=1)
		d.rectangle([tx + 16, ty + 7, tx + 19, ty + 10], fill=gold_accent)
	elif mode == "prepare":
		# Coiled iaijutsu scabbard pull at waist with gleaming crimson spark!
		d.rectangle([tx + 10, ty + 8, tx + 19, ty + 12], fill=obsidian_dark, outline=outline)
		d.line([(tx - 6, ty + 12), (tx + 12, ty + 10)], fill=crimson_mid, width=2)
		d.ellipse([tx + 14, ty + 6, tx + 21, ty + 13], fill=crimson_bright, outline=gold_accent)
	elif mode == "lunge":
		# Blazing horizontal blade thrust + supersonic red streak
		d.rectangle([tx + 12, ty + 4, tx + 24, ty + 9], fill=obsidian_dark, outline=outline)
		d.line([(tx + 22, ty + 6), (47, ty + 5)], fill=steel_edge, width=3)
		d.line([(tx + 18, ty + 8), (46, ty + 8)], fill=crimson_bright, width=1)
		d.line([(6, ty + 6), (tx + 2, ty + 6)], fill=(255, 86, 112, 220), width=2)
	elif mode == "slash":
		# Massive high-to-low crimson-white crescent cleave
		d.rectangle([tx + 10, ty + 2, tx + 20, ty + 7], fill=obsidian_dark, outline=outline)
		d.line([(tx + 18, ty + 6), (45, ty - 5)], fill=steel_edge, width=2)
		d.arc([tx + 10, ty - 8, 47, ty + 26], start=270, end=85, fill=crimson_bright, width=4)
		d.arc([tx + 13, ty - 5, 45, ty + 23], start=280, end=75, fill=steel_edge, width=1)
	elif mode == "throw":
		# Rapid imperial shadow-star throw arm extended
		d.rectangle([tx - 4, ty + 5, tx + 4, ty + 10], fill=obsidian_dark, outline=outline)
		d.rectangle([tx + 12, ty + 3, tx + 25, ty + 8], fill=obsidian_mid, outline=outline)
		d.polygon([(42, ty + 1), (45, ty + 5), (42, ty + 9), (39, ty + 5)], fill=crimson_bright, outline=gold_accent)
	elif mode == "clone_cast":
		# Mystical kuji-in double-hand seal raised at chest + glowing crimson glyph
		d.rectangle([tx + 6, ty + 3, tx + 15, ty + 9], fill=obsidian_mid, outline=outline)
		d.rectangle([tx + 11, ty + 1, tx + 16, ty + 5], fill=skin)
		d.ellipse([tx + 9, ty - 4, tx + 21, ty + 8], outline=crimson_bright, width=2)
		d.point((tx + 15, ty + 2), fill=gold_accent)
	elif mode == "recover":
		# Open chest recovery stance, sword lowered toward ground (clear vulnerable opening!)
		d.rectangle([tx + 11, ty + 8, tx + 18, ty + 13], fill=obsidian_dark, outline=outline)
		d.line([(tx + 16, ty + 12), (tx + 24, ty + 26)], fill=armor_hi, width=2)
		d.rectangle([tx + 6, ty + 4, tx + 11, ty + 9], fill=(255, 224, 150, 210))
	elif mode == "phase":
		# Crossed arms + erupting twin katana & crimson storm aura
		d.line([(tx - 4, ty + 14), (tx + 19, ty - 2)], fill=steel_edge, width=2)
		d.line([(tx + 19, ty + 14), (tx - 4, ty - 2)], fill=crimson_bright, width=2)
		d.ellipse([tx - 3, ty - 6, tx + 20, ty + 19], outline=(255, 62, 92, 220), width=2)
	elif mode == "hurt":
		d.rectangle([tx - 5, ty + 4, tx + 4, ty + 9], fill=obsidian_dark, outline=outline)
		d.rectangle([tx + 11, ty + 7, tx + 20, ty + 12], fill=obsidian_dark, outline=outline)
	else:  # defeat
		d.rectangle([tx + 8, ty + 10, tx + 16, ty + 15], fill=obsidian_dark, outline=outline)
		d.line([(tx + 2, ty + 16), (tx + 26, ty + 20)], fill=crimson_mid, width=2)

	# Armored greaves & split shinobi boots cleanly anchored to y=55
	if mode == "defeat":
		d.rectangle([tx - 1, 46, tx + 9, 53], fill=obsidian_dark, outline=outline)
		d.rectangle([tx + 7, 47, tx + 18, 53], fill=obsidian_mid, outline=outline)
		d.line([(tx - 2, 54), (tx + 20, 54)], fill=crimson_mid, width=1)
	elif mode == "lunge":
		d.polygon([(14, 39), (21, 39), (14, 51), (7, 51)], fill=obsidian_dark, outline=outline)
		d.polygon([(27, 39), (34, 39), (38, 51), (31, 51)], fill=obsidian_mid, outline=outline)
		d.rectangle([5, 50, 14, 55], fill=obsidian_dark, outline=outline)
		d.rectangle([30, 50, 40, 55], fill=crimson_deep, outline=outline)
	else:
		d.rectangle([16 + bx, 37 + by, 22 + bx, 50], fill=obsidian_dark, outline=outline)
		d.rectangle([25 + bx, 37 + by, 31 + bx, 50], fill=obsidian_mid, outline=outline)
		d.rectangle([14 + bx, 50, 22 + bx, 55], fill=(14, 10, 18, 255), outline=outline)
		d.rectangle([25 + bx, 50, 33 + bx, 55], fill=(14, 10, 18, 255), outline=outline)
		d.point((17 + bx, 52), fill=crimson_mid)
		d.point((28 + bx, 52), fill=crimson_bright)

	return img


def create_stage15_shadow_master_assets() -> None:
	SPRITES_DIR.mkdir(parents=True, exist_ok=True)
	for mode in (
		"idle",
		"prepare",
		"lunge",
		"slash",
		"throw",
		"clone_cast",
		"recover",
		"hurt",
		"phase",
		"defeat",
	):
		_draw_shadow_master_frame(mode).save(SPRITES_DIR / f"nn_boss_shadow_{mode}.png")
	print("Generated Stage 15 Shadow Master sprites cleanly.")


if __name__ == "__main__":
	create_stage15_shadow_master_assets()
