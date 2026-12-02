"""Generate volcanic abyss, dragon foreshadowing, and Infernal Gunner sprites for Bullet Betrayal Stage 16."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("c:/AntiGravity/Games/rage_bait/assets/sprites")


def create_volcano_peaks_far() -> None:
	# Distant jagged obsidian volcanoes with smoking caldera & subtle glowing crater rim (512x192)
	img = Image.new("RGBA", (512, 192), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Back jagged mountain silhouettes (smoky crimson-charcoal mist layer)
	back_poly = [
		(0, 191), (0, 134), (48, 86), (96, 132), (148, 66), (206, 128),
		(256, 72), (294, 48), (312, 56), (334, 46), (392, 118), (446, 70), (511, 136), (511, 191)
	]
	d.polygon(back_poly, fill=(28, 10, 16, 255))

	# Mid volcanic ridge face with subtle ember-lit ridge crest
	front_poly = [
		(0, 191), (0, 148), (64, 98), (118, 146), (176, 84), (232, 142),
		(286, 62), (304, 70), (318, 70), (336, 60), (372, 124), (422, 88), (476, 144), (511, 122), (511, 191)
	]
	d.polygon(front_poly, fill=(16, 6, 11, 255))

	# Subtle warm rim highlights along mountain slopes so peaks separate cleanly from dark sky
	crests = [
		[(0, 148), (64, 98), (118, 146)],
		[(118, 146), (176, 84), (232, 142)],
		[(232, 142), (286, 62)],
		[(336, 60), (372, 124), (422, 88), (476, 144), (511, 122)],
	]
	for pts in crests:
		for i in range(len(pts) - 1):
			d.line([pts[i], pts[i + 1]], fill=(68, 22, 24, 210), width=1)

	# Recessed glowing volcanic caldera & subtle short magma cracks
	d.polygon([(288, 63), (304, 71), (318, 71), (334, 61), (324, 58), (312, 62), (298, 58)], fill=(196, 52, 18, 210))
	d.line([(298, 65), (324, 65)], fill=(255, 136, 38, 215), width=1)
	for pts in [
		[(306, 72), (301, 86), (305, 96)],
		[(319, 72), (324, 84)],
		[(176, 87), (172, 102)],
	]:
		for i in range(len(pts) - 1):
			d.line([pts[i], pts[i + 1]], fill=(142, 34, 14, 175), width=1)

	# Rising dark crater smoke plumes above volcano mouth
	for cx, cy, r, a in [(302, 38, 10, 88), (318, 27, 13, 72), (334, 16, 10, 52)]:
		d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(42, 18, 24, a))

	img.save(SPRITES_DIR / "bb_volcano_peaks_far.png")


def create_abyss_ridges_mid() -> None:
	# Closer jagged basalt ridges & shattered asymmetric crag ruins (512x144)
	img = Image.new("RGBA", (512, 144), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Shattered jagged mountain skyline (no uniform repeating turrets or bright V sticks)
	ridge = [
		(0, 143), (0, 106), (28, 86), (52, 96), (76, 112), (108, 62), (124, 64), (152, 108),
		(196, 84), (222, 92), (244, 52), (258, 58), (284, 108), (322, 74), (358, 110),
		(398, 58), (414, 62), (446, 100), (484, 76), (511, 106), (511, 143)
	]
	d.polygon(ridge, fill=(19, 8, 13, 255))

	# Crisp obsidian ridge edge highlights
	for i in range(1, len(ridge) - 2):
		d.line([ridge[i], ridge[i + 1]], fill=(54, 18, 22, 200), width=1)

	# Broken jagged ancient monolith ruins (asymmetric/shattered silhouettes)
	d.polygon([(105, 64), (108, 42), (114, 46), (119, 39), (123, 64)], fill=(12, 5, 9, 255))
	d.polygon([(238, 56), (241, 34), (249, 40), (256, 36), (259, 58)], fill=(12, 5, 9, 255))
	d.polygon([(395, 60), (400, 42), (408, 45), (413, 59)], fill=(12, 5, 9, 255))
	# Faint distant furnace slits in broken keeps
	d.point((114, 52), fill=(190, 56, 22, 190))
	d.point((249, 46), fill=(190, 56, 22, 190))

	# Irregular subtle basalt fissures
	for pts in [
		[(88, 122), (83, 134)],
		[(210, 118), (216, 129), (213, 141)],
		[(342, 124), (338, 138)],
	]:
		for i in range(len(pts) - 1):
			d.line([pts[i], pts[i + 1]], fill=(135, 32, 14, 170), width=1)

	img.save(SPRITES_DIR / "bb_abyss_ridges_mid.png")


def create_basalt_top() -> None:
	# Scorched basalt & ash platform surface tile (64x32)
	img = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Dark basalt rock block base
	d.rectangle([0, 4, 63, 31], fill=(26, 18, 22, 255))
	# Ash-dusted craggy upper lip (y=0..6)
	d.rectangle([0, 2, 63, 7], fill=(58, 46, 52, 255))
	d.line([(0, 2), (63, 2)], fill=(96, 78, 82, 255))
	for x in range(0, 64, 8):
		d.rectangle([x + 1, 1, x + 5, 2], fill=(78, 62, 68, 255))
		d.line([(x, 8), (x + 7, 8)], fill=(12, 6, 10, 255))

	# Subtle glowing magma veins inside rock strata
	d.line([(6, 15), (14, 15), (19, 20), (26, 20)], fill=(190, 48, 18, 255))
	d.point((15, 16), fill=(255, 132, 34, 255))
	d.line([(38, 12), (44, 17), (54, 17)], fill=(175, 42, 16, 255))
	d.point((45, 17), fill=(255, 122, 32, 255))
	d.line([(10, 26), (24, 26)], fill=(120, 26, 18, 220))
	d.line([(46, 25), (58, 27)], fill=(140, 32, 18, 220))

	img.save(SPRITES_DIR / "bb_basalt_top.png")


def create_obsidian_subsurface() -> None:
	# Seamless fractured obsidian cliff wall / subsurface (64x64)
	img = Image.new("RGBA", (64, 64), (16, 10, 15, 255))
	d = ImageDraw.Draw(img)

	for row in range(0, 64, 16):
		offset = 0 if (row // 16) % 2 == 0 else 16
		for col in range(-16, 64, 32):
			x0 = col + offset
			d.rectangle([x0, row, x0 + 30, row + 14], fill=(22, 14, 20, 255), outline=(10, 5, 9, 255))
			d.line([(x0 + 2, row + 2), (x0 + 28, row + 2)], fill=(36, 24, 32, 255))

	# Faint pulsing ember hairline seams
	d.line([(8, 16), (20, 16), (24, 28)], fill=(150, 36, 14, 210))
	d.line([(40, 44), (52, 44), (56, 56)], fill=(165, 40, 16, 210))
	d.point((20, 16), fill=(245, 118, 32, 255))
	d.point((52, 44), fill=(245, 118, 32, 255))

	img.save(SPRITES_DIR / "bb_obsidian_subsurface.png")


def create_claw_scar_wall() -> None:
	# Ruined black citadel stone monolith scarred by three colossal burning dragon claws (48x64)
	img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Crumbling obsidian pillar/wall block
	d.rectangle([4, 4, 43, 62], fill=(24, 16, 22, 255), outline=(10, 5, 9, 255))
	d.line([(6, 6), (41, 6)], fill=(52, 38, 44, 255))
	for ry in (20, 38, 52):
		d.line([(5, ry), (42, ry)], fill=(12, 7, 11, 255))

	# Three massive diagonal dragon claw gouges glowing inside torn stone
	for off in (-6, 5, 16):
		d.line([(14 + off, 12), (24 + off, 54)], fill=(8, 3, 5, 255), width=4)
		d.line([(14 + off, 14), (24 + off, 52)], fill=(205, 48, 16, 235), width=2)
		d.line([(16 + off, 18), (22 + off, 46)], fill=(255, 152, 42, 220), width=1)

	img.save(SPRITES_DIR / "bb_claw_scar_wall.png")


def create_dragon_eyes_bg() -> None:
	# Enormous obscured dragon silhouette brow & glowing slit crimson eyes in abyss smoke (96x48)
	img = Image.new("RGBA", (96, 48), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Shadowed horned brow arch (semi-transparent dark smoke shadow)
	d.polygon([(8, 22), (26, 8), (48, 14), (70, 8), (88, 22), (76, 36), (48, 30), (20, 36)], fill=(12, 4, 8, 195))
	d.polygon([(4, 12), (22, 2), (28, 14)], fill=(16, 5, 10, 210))
	d.polygon([(92, 12), (74, 2), (68, 14)], fill=(16, 5, 10, 210))

	# Twin sinister slit eyes (left & right)
	for ex, flip in [(28, 1), (68, -1)]:
		d.polygon([(ex - 10, 20), (ex, 17), (ex + 10, 22), (ex, 26)], fill=(210, 36, 18, 245))
		d.polygon([(ex - 6, 20), (ex, 18), (ex + 6, 22), (ex, 24)], fill=(255, 136, 32, 255))
		# Vertical reptilian pupil slit in blazing gold-white core
		d.line([(ex, 18), (ex, 24)], fill=(28, 4, 8, 255), width=2)
		d.point((ex + flip, 20), fill=(255, 236, 160, 255))

	img.save(SPRITES_DIR / "bb_dragon_eyes_bg.png")


def _draw_infernal_gunner(step: int) -> Image.Image:
	# 28x36 Infernal Gunner: horned obsidian sentinel with crimson/amber visor & heavy cannon
	img = Image.new("RGBA", (28, 36), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Helmet horns
	d.polygon([(9, 5), (7, 1), (11, 3)], fill=(145, 42, 32, 255))
	d.polygon([(19, 5), (21, 1), (17, 3)], fill=(145, 42, 32, 255))

	# Obsidian helm + burning visor
	d.rectangle([9, 3, 20, 12], fill=(28, 16, 22, 255), outline=(8, 4, 8, 255))
	d.rectangle([10, 7, 17, 10], fill=(255, 76, 24, 255))
	d.point((12, 8), fill=(255, 220, 120, 255))

	# Armored torso & crimson shoulder trim
	d.rectangle([9, 13, 19, 25], fill=(38, 20, 26, 255), outline=(10, 4, 8, 255))
	d.rectangle([10, 14, 18, 16], fill=(140, 30, 38, 255))

	# Heavy twin-vent blaster pointing left (matching bb_enemy_idle orientation)
	d.rectangle([1, 15, 11, 20], fill=(46, 34, 42, 255), outline=(8, 4, 8, 255))
	d.line([(2, 17), (10, 17)], fill=(245, 112, 36, 255))

	# Legs (idle / stride frames)
	if step == 0:
		d.rectangle([10, 25, 13, 35], fill=(24, 14, 18, 255), outline=(8, 4, 8, 255))
		d.rectangle([15, 25, 18, 35], fill=(24, 14, 18, 255), outline=(8, 4, 8, 255))
	elif step == 1:
		d.rectangle([8, 25, 11, 34], fill=(24, 14, 18, 255), outline=(8, 4, 8, 255))
		d.rectangle([16, 25, 19, 35], fill=(24, 14, 18, 255), outline=(8, 4, 8, 255))
	else:
		d.rectangle([11, 25, 14, 35], fill=(24, 14, 18, 255), outline=(8, 4, 8, 255))
		d.rectangle([15, 25, 20, 33], fill=(24, 14, 18, 255), outline=(8, 4, 8, 255))

	return img


def main() -> None:
	create_volcano_peaks_far()
	create_abyss_ridges_mid()
	create_basalt_top()
	create_obsidian_subsurface()
	create_claw_scar_wall()
	create_dragon_eyes_bg()
	_draw_infernal_gunner(0).save(SPRITES_DIR / "bb_infernal_gunner_idle.png")
	_draw_infernal_gunner(1).save(SPRITES_DIR / "bb_infernal_gunner_run_1.png")
	_draw_infernal_gunner(2).save(SPRITES_DIR / "bb_infernal_gunner_run_2.png")
	print("Generated Stage 16 Abyssal Inferno sprites successfully.")


if __name__ == "__main__":
	main()
