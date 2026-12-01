"""Generate original bunker interior & hazard pixel-art sprites for Bullet Betrayal World 3 (Stage 14)."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("c:/AntiGravity/Games/rage_bait/assets/sprites")


def create_crusher_head() -> None:
	# Hydraulic bunker crusher ram plate (56x28)
	img = Image.new("RGBA", (56, 28), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Upper hydraulic collar (x=14..41, y=0..6)
	d.rectangle([14, 0, 41, 6], fill=(44, 54, 72, 255), outline=(14, 18, 28, 255))
	d.line([(16, 1), (39, 1)], fill=(96, 120, 148, 255))

	# Main steel ram chassis (x=0..55, y=6..21)
	d.rectangle([0, 6, 55, 21], fill=(58, 70, 92, 255), outline=(16, 22, 34, 255))
	d.line([(1, 7), (54, 7)], fill=(116, 142, 174, 255))
	d.line([(1, 8), (54, 8)], fill=(86, 108, 136, 255))

	# Armor ribs and amber status lamps
	for rx in (8, 20, 35, 47):
		d.line([(rx, 9), (rx, 20)], fill=(28, 36, 50, 255))
	d.rectangle([23, 10, 32, 16], fill=(24, 30, 42, 255), outline=(14, 18, 28, 255))
	d.rectangle([25, 11, 30, 15], fill=(255, 154, 38, 255))

	# Frost highlights on shoulder lips
	for fx in (3, 4, 5, 50, 51, 52):
		d.point((fx, 6), fill=(220, 242, 255, 255))

	# Bottom hazard chevron crushing face (y=22..27)
	d.rectangle([0, 22, 55, 27], fill=(26, 30, 42, 255))
	for x in range(1, 55):
		if ((x // 5) % 2) == 0:
			d.line([(x, 22), (x, 25)], fill=(242, 178, 42, 255))
	d.line([(0, 26), (55, 26)], fill=(190, 210, 232, 255))
	d.line([(0, 27), (55, 27)], fill=(12, 16, 24, 255))

	img.save(SPRITES_DIR / "bb_crusher_head.png")


def create_crusher_stem() -> None:
	# Telescoping hydraulic piston rod (20x32, vertical repeat/scale)
	img = Image.new("RGBA", (20, 32), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Outer steel sleeve & glossy chrome cylinder
	d.rectangle([2, 0, 17, 31], fill=(38, 48, 66, 255), outline=(14, 18, 28, 255))
	d.rectangle([4, 0, 7, 31], fill=(124, 148, 178, 255))
	d.rectangle([8, 0, 12, 31], fill=(76, 94, 120, 255))
	d.rectangle([13, 0, 15, 31], fill=(46, 58, 78, 255))

	# Horizontal pressure rings
	for ry in (6, 14, 22, 30):
		d.line([(2, ry), (17, ry)], fill=(22, 28, 40, 255))
		d.line([(3, ry - 1), (16, ry - 1)], fill=(154, 180, 208, 255))

	img.save(SPRITES_DIR / "bb_crusher_stem.png")


def create_cryo_nozzle() -> None:
	# Bunker cryo-steam vent manifold nozzle (28x20, base at bottom y=19 pointing UP by default)
	img = Image.new("RGBA", (28, 20), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Mounting base flange (y=13..19)
	d.rectangle([1, 13, 26, 19], fill=(44, 56, 74, 255), outline=(14, 18, 28, 255))
	d.line([(2, 14), (25, 14)], fill=(112, 138, 168, 255))

	# Tapered exhaust housing (y=3..13)
	d.polygon([(5, 13), (22, 13), (20, 3), (7, 3)], fill=(64, 82, 108, 255), outline=(16, 22, 34, 255))
	# Frost-rimmed exhaust mouth (y=0..3)
	d.rectangle([6, 0, 21, 3], fill=(182, 228, 255, 255), outline=(28, 48, 68, 255))
	d.line([(8, 1), (19, 1)], fill=(240, 252, 255, 255))

	# Pressure indicator lamp
	d.rectangle([11, 7, 16, 11], fill=(22, 32, 46, 255))
	d.rectangle([12, 8, 15, 10], fill=(72, 228, 255, 255))

	img.save(SPRITES_DIR / "bb_cryo_nozzle.png")


def create_cryo_plume() -> None:
	# High-pressure vertical cryo-steam blast column (24x64, seamlessly stretched/tiled)
	img = Image.new("RGBA", (24, 64), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	for y in range(64):
		t = y / 63.0
		# Soft icy outer mist
		d.rectangle([3, y, 20, y], fill=(130, 216, 255, 130))
		# Bright turbulent middle jet
		wobble = 1 if (y // 6) % 2 == 0 else -1
		d.rectangle([6 + wobble, y, 17 + wobble, y], fill=(198, 240, 255, 195))
		# Core super-bright cryo streak
		d.rectangle([9, y, 14, y], fill=(244, 252, 255, 240))
		# Occasional frost droplets
		if y % 9 == 0:
			d.point((2 if wobble > 0 else 21, y), fill=(225, 248, 255, 210))
		if y % 11 == 3:
			d.point((18 if wobble < 0 else 5, y), fill=(175, 232, 255, 190))

	img.save(SPRITES_DIR / "bb_cryo_plume.png")


def create_bunker_bulkhead() -> None:
	# Reinforced fortified concrete/steel bunker wall panel (48x48 tileable)
	img = Image.new("RGBA", (48, 48), (26, 33, 46, 255))
	d = ImageDraw.Draw(img)

	# Panel inset bevel
	d.rectangle([1, 1, 46, 46], fill=(34, 43, 60, 255), outline=(16, 21, 31, 255))
	d.line([(2, 2), (45, 2)], fill=(64, 78, 104, 255))
	d.line([(2, 2), (2, 45)], fill=(54, 68, 92, 255))
	d.line([(3, 45), (45, 45)], fill=(20, 26, 38, 255))

	# Horizontal reinforcement girder
	d.rectangle([2, 20, 45, 27], fill=(24, 31, 44, 255))
	d.line([(2, 21), (45, 21)], fill=(76, 94, 122, 255))

	# Rivets
	for rx in (6, 18, 30, 41):
		for ry in (6, 41):
			d.point((rx, ry), fill=(116, 138, 168, 255))

	# Subtle frozen condensation veins
	d.line([(10, 8), (15, 13), (14, 18)], fill=(120, 170, 206, 110))
	d.line([(33, 30), (38, 35)], fill=(120, 170, 206, 95))

	img.save(SPRITES_DIR / "bb_bunker_bulkhead.png")


def main() -> None:
	create_crusher_head()
	create_crusher_stem()
	create_cryo_nozzle()
	create_cryo_plume()
	create_bunker_bulkhead()
	print("Generated Stage 14 sprites successfully.")


if __name__ == "__main__":
	main()
