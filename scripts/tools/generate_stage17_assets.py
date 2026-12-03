"""Generate volcanic obsidian furnace & industrial fortress sprites for Bullet Betrayal Stage 17."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("c:/AntiGravity/Games/rage_bait/assets/sprites")


def create_furnace_vent_nozzle() -> None:
	# Heavy cast-iron furnace vent nozzle pointing UP from platform surface (32x22)
	img = Image.new("RGBA", (32, 22), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Heavy riveted floor flange (y=15..21)
	d.rectangle([1, 15, 30, 21], fill=(34, 24, 28, 255), outline=(10, 6, 8, 255))
	d.line([(2, 16), (29, 16)], fill=(78, 56, 58, 255))
	for rx in (4, 10, 21, 27):
		d.rectangle([rx, 18, rx + 1, 19], fill=(118, 84, 72, 255))

	# Tapered iron manifold barrel (y=4..15)
	d.polygon([(5, 15), (26, 15), (24, 4), (7, 4)], fill=(48, 32, 36, 255), outline=(12, 7, 10, 255))
	d.line([(7, 5), (24, 5)], fill=(96, 66, 64, 255))
	d.line([(8, 14), (23, 14)], fill=(26, 16, 20, 255))

	# Heat-scorched bronze lip + blazing throat rim (y=0..4)
	d.rectangle([7, 0, 24, 4], fill=(138, 54, 24, 255), outline=(22, 10, 12, 255))
	d.rectangle([9, 1, 22, 2], fill=(255, 138, 36, 255))
	d.line([(11, 1), (20, 1)], fill=(255, 224, 128, 255))

	# Central pressure sight-glass recessed port
	d.rectangle([12, 7, 19, 13], fill=(18, 10, 14, 255), outline=(8, 4, 6, 255))
	d.rectangle([13, 8, 18, 12], fill=(214, 72, 24, 255))
	d.rectangle([14, 9, 17, 11], fill=(255, 188, 64, 255))

	img.save(SPRITES_DIR / "bb_furnace_vent_nozzle.png")


def create_furnace_vent_jet() -> None:
	# High-pressure superheated furnace blast flame jet (28x64, stretchable vertically)
	img = Image.new("RGBA", (28, 64), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	for y in range(64):
		wobble = 1 if (y // 5) % 2 == 0 else -1
		# Outer crimson heat shroud
		d.rectangle([3, y, 24, y], fill=(198, 42, 18, 145))
		# Turbulent orange roar body
		d.rectangle([6 + wobble, y, 21 + wobble, y], fill=(255, 108, 24, 210))
		# Superheated gold-amber stream
		d.rectangle([9 - (wobble // 2), y, 18 - (wobble // 2), y], fill=(255, 196, 62, 238))
		# White-hot plasma center streak
		d.rectangle([12, y, 15, y], fill=(255, 248, 198, 248))
		# Flying forge sparks
		if y % 8 == 0:
			d.point((4 + (y % 3), y), fill=(255, 196, 72, 220))
		if y % 11 == 3:
			d.point((22 - (y % 3), y), fill=(255, 152, 48, 210))

	img.save(SPRITES_DIR / "bb_furnace_vent_jet.png")


def create_blast_door_frame() -> None:
	# Overhead cast-iron blast door housing hood (36x28)
	img = Image.new("RGBA", (36, 28), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Heavy upper iron housing (x=0..35, y=0..24)
	d.rectangle([0, 0, 35, 24], fill=(32, 24, 29, 255), outline=(10, 6, 9, 255))
	d.line([(2, 2), (33, 2)], fill=(76, 58, 64, 255))
	d.rectangle([2, 4, 33, 18], fill=(44, 32, 38, 255))

	# Riveted corner lugs & mounting brackets
	for rx in (3, 30):
		for ry in (4, 15):
			d.rectangle([rx, ry, rx + 2, ry + 2], fill=(96, 72, 74, 255))

	# Central indicator bezel recess (x=9..26, y=5..15)
	d.rectangle([9, 5, 26, 15], fill=(16, 10, 14, 255), outline=(8, 4, 7, 255))
	d.line([(11, 7), (24, 7)], fill=(72, 44, 48, 255))

	# Warning chevron lintel strip (y=19..24)
	d.rectangle([1, 19, 34, 24], fill=(20, 14, 18, 255))
	for x in range(2, 34):
		if ((x // 4) % 2) == 0:
			d.line([(x, 20), (x + 1, 23)], fill=(238, 152, 32, 255))

	# Bottom shutter guide cheeks & open slot throat (y=25..27)
	d.rectangle([0, 24, 5, 27], fill=(54, 40, 44, 255), outline=(10, 6, 9, 255))
	d.rectangle([30, 24, 35, 27], fill=(54, 40, 44, 255), outline=(10, 6, 9, 255))
	d.rectangle([6, 25, 29, 27], fill=(14, 8, 12, 255))

	img.save(SPRITES_DIR / "bb_blast_door_frame.png")


def create_blast_door_shutter() -> None:
	# Reinforced obsidian-iron bullet-blocking blast shutter (24x64)
	img = Image.new("RGBA", (24, 64), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Solid armor core
	d.rectangle([0, 0, 23, 63], fill=(42, 30, 36, 255), outline=(10, 5, 8, 255))
	d.rectangle([2, 1, 21, 56], fill=(56, 40, 46, 255))

	# Vertical chamfer specular ribs
	d.line([(2, 1), (2, 56)], fill=(104, 78, 82, 255))
	d.line([(21, 1), (21, 56)], fill=(24, 16, 20, 255))

	# Glowing molten hazard seam channels communicating active heat/shield barrier
	d.line([(6, 2), (6, 54)], fill=(20, 10, 14, 255), width=2)
	d.line([(6, 3), (6, 53)], fill=(242, 118, 30, 255), width=1)
	d.line([(17, 2), (17, 54)], fill=(20, 10, 14, 255), width=2)
	d.line([(17, 3), (17, 53)], fill=(242, 118, 30, 255), width=1)

	# Heavy bolted horizontal armor ribs
	for ry in (10, 22, 34, 46):
		d.rectangle([1, ry, 22, ry + 3], fill=(30, 20, 25, 255))
		d.line([(2, ry), (21, ry)], fill=(112, 82, 84, 255))
		d.point((11, ry + 1), fill=(255, 168, 56, 255))
		d.point((12, ry + 1), fill=(255, 168, 56, 255))

	# Bottom anvil impact flange & warning tooth bevel (y=56..63)
	d.rectangle([0, 56, 23, 63], fill=(24, 16, 20, 255), outline=(8, 4, 6, 255))
	for x in range(1, 23):
		if ((x // 4) % 2) == 0:
			d.line([(x, 57), (x, 60)], fill=(248, 162, 36, 255))
	d.line([(1, 62), (22, 62)], fill=(138, 96, 88, 255))

	img.save(SPRITES_DIR / "bb_blast_door_shutter.png")


def create_chain_crucible() -> None:
	# Industrial chain-hoisted cast-iron crucible deck (64x20)
	img = Image.new("RGBA", (64, 20), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Upper machined non-slip grate deck (y=0..4)
	d.rectangle([0, 0, 63, 5], fill=(64, 52, 56, 255), outline=(14, 9, 12, 255))
	d.line([(1, 1), (62, 1)], fill=(122, 98, 96, 255))
	for gx in range(6, 58, 8):
		d.rectangle([gx, 2, gx + 3, 4], fill=(22, 12, 16, 255))
		d.line([(gx + 1, 4), (gx + 2, 4)], fill=(214, 78, 24, 220))

	# Girder truss & chain clevis end lugs (y=6..19)
	d.rectangle([2, 6, 61, 18], fill=(32, 22, 28, 255), outline=(10, 5, 8, 255))
	d.rectangle([0, 5, 7, 17], fill=(50, 38, 42, 255), outline=(12, 7, 10, 255))
	d.rectangle([56, 5, 63, 17], fill=(50, 38, 42, 255), outline=(12, 7, 10, 255))
	d.rectangle([2, 9, 5, 13], fill=(245, 146, 36, 255))
	d.rectangle([58, 9, 61, 13], fill=(245, 146, 36, 255))

	# Under-slung glowing slag heat vent slots
	for bx in range(12, 52, 12):
		d.polygon([(bx, 8), (bx + 8, 8), (bx + 6, 15), (bx + 2, 15)], fill=(18, 10, 14, 255))
		d.rectangle([bx + 2, 10, bx + 6, 13], fill=(212, 68, 22, 235))
		d.line([(bx + 3, 11), (bx + 5, 11)], fill=(255, 186, 64, 245))

	# Bottom scorch rim
	d.line([(3, 18), (60, 18)], fill=(92, 42, 28, 255))

	img.save(SPRITES_DIR / "bb_chain_crucible.png")


def create_slag_grate_tile() -> None:
	# Fortress black-iron slag grate deck tile (64x32)
	img = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Heavy obsidian-steel masonry body (y=6..31)
	d.rectangle([0, 6, 63, 31], fill=(22, 15, 20, 255))
	for bx in range(0, 64, 16):
		d.rectangle([bx, 8, bx + 14, 29], fill=(29, 20, 26, 255), outline=(10, 6, 9, 255))
		d.line([(bx + 1, 9), (bx + 13, 9)], fill=(54, 40, 46, 255))

	# Upper iron fortress catwalk lip (y=1..6)
	d.rectangle([0, 1, 63, 7], fill=(56, 44, 50, 255), outline=(12, 7, 10, 255))
	d.line([(0, 2), (63, 2)], fill=(108, 84, 88, 255))

	# Slotted floor vents glowing with furnace heat beneath
	for sx in (6, 22, 38, 54):
		d.rectangle([sx, 4, sx + 5, 6], fill=(18, 8, 12, 255))
		d.line([(sx + 1, 5), (sx + 4, 5)], fill=(215, 76, 24, 230))

	# Rivets and molten pipe seam inside sub-deck
	for rx in (2, 18, 34, 50):
		d.point((rx, 4), fill=(138, 110, 106, 255))
	d.line([(8, 21), (26, 21)], fill=(154, 42, 16, 215))
	d.line([(40, 24), (58, 24)], fill=(168, 48, 18, 215))
	d.point((22, 21), fill=(255, 146, 42, 230))

	img.save(SPRITES_DIR / "bb_slag_grate_tile.png")


def create_furnace_peaks_far() -> None:
	# Distant jagged obsidian caldera chimneys, fortress smokestacks & furnace spires (512x192)
	img = Image.new("RGBA", (512, 192), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Back soot-stained mountain ridge & distant smelter towers
	back_poly = [
		(0, 191), (0, 136), (44, 104), (82, 122), (108, 56), (132, 56), (154, 118),
		(214, 86), (256, 42), (282, 42), (318, 108), (366, 72), (398, 48), (422, 48),
		(452, 114), (488, 92), (511, 130), (511, 191)
	]
	d.polygon(back_poly, fill=(24, 10, 15, 255))

	# Front citadel smelter towers & industrial basalt ridge
	front_poly = [
		(0, 191), (0, 146), (56, 120), (88, 138), (116, 72), (144, 72), (168, 134),
		(222, 106), (264, 58), (294, 58), (326, 124), (384, 96), (408, 66), (434, 66),
		(462, 132), (511, 116), (511, 191)
	]
	d.polygon(front_poly, fill=(14, 6, 10, 255))

	# Ember highlights along fortress buttresses & furnace vents
	for x0, x1, y0 in [(108, 132, 56), (256, 282, 42), (398, 422, 48)]:
		d.line([(x0, y0), (x1, y0)], fill=(196, 62, 20, 215), width=2)
		# Smoke clouds drifting right from smelter stacks
		for k in range(3):
			cx = x0 + 14 + k * 14
			cy = y0 - 12 - k * 10
			r = 8 + k * 2
			d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(38, 16, 22, 82 - k * 16))

	# Distant glowing kiln slit windows inside towers
	for wx, wy in [(128, 92), (132, 106), (274, 78), (280, 96), (418, 86), (422, 104)]:
		d.rectangle([wx, wy, wx + 4, wy + 7], fill=(224, 68, 22, 220))
		d.rectangle([wx + 1, wy + 2, wx + 3, wy + 5], fill=(255, 168, 52, 240))

	img.save(SPRITES_DIR / "bb_furnace_peaks_far.png")


def create_furnace_smelter_bg() -> None:
	# Midground industrial furnace arches, hanging chains & glowing slag chutes (512x144)
	img = Image.new("RGBA", (512, 144), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Heavy obsidian bridge & furnace buttress silhouette
	d.rectangle([0, 108, 511, 143], fill=(15, 7, 11, 255))
	for px in (48, 176, 304, 432):
		# Buttress column
		d.rectangle([px, 24, px + 36, 143], fill=(17, 8, 12, 255))
		d.line([(px, 24), (px, 143)], fill=(54, 22, 24, 185), width=1)
		# Hanging ladle chains in span between pillars
		cx = px + 68
		if cx < 504:
			for cy in range(18, 88, 6):
				d.rectangle([cx, cy, cx + 2, cy + 4], fill=(28, 14, 18, 210))
			# Hanging glowing slag bucket silhouette
			d.polygon([(cx - 10, 88), (cx + 12, 88), (cx + 8, 102), (cx - 6, 102)], fill=(20, 9, 14, 235))
			d.line([(cx - 7, 87), (cx + 9, 87)], fill=(235, 96, 28, 210), width=1)

		# Molten furnace alcove slit inside buttress base
		d.rectangle([px + 12, 68, px + 24, 88], fill=(142, 36, 14, 200))
		d.rectangle([px + 15, 72, px + 21, 84], fill=(248, 128, 34, 220))

	# Upper girder truss shadow band
	d.rectangle([0, 12, 511, 24], fill=(16, 8, 12, 235))
	d.line([(0, 24), (511, 24)], fill=(66, 24, 22, 190), width=1)

	img.save(SPRITES_DIR / "bb_furnace_smelter_bg.png")


def main() -> None:
	SPRITES_DIR.mkdir(parents=True, exist_ok=True)
	create_furnace_vent_nozzle()
	create_furnace_vent_jet()
	create_blast_door_frame()
	create_blast_door_shutter()
	create_chain_crucible()
	create_slag_grate_tile()
	create_furnace_peaks_far()
	create_furnace_smelter_bg()
	print("Generated Stage 17 volcanic furnace sprites in", SPRITES_DIR)


if __name__ == "__main__":
	main()
