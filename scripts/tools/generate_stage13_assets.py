"""Generate original alpine cableway pixel-art sprites for Bullet Betrayal World 3 (Stage 13)."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("c:/AntiGravity/Games/rage_bait/assets/sprites")


def create_cable_car() -> None:
	# Armored alpine cableway car deck (96x28, top riding lip y=8..27, overhead pulley hook y=0..7)
	img = Image.new("RGBA", (96, 28), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Upper cable hanger bracket & pulley sheave center (x=42..53, y=0..8)
	d.rectangle([42, 0, 53, 8], fill=(42, 52, 68, 255), outline=(14, 18, 28, 255))
	d.rectangle([44, 1, 51, 5], fill=(120, 146, 174, 255))
	d.rectangle([46, 2, 49, 4], fill=(235, 170, 54, 255))

	# Dual angled hanger struts connecting pulley to deck (y=8)
	d.line([(44, 7), (18, 9)], fill=(54, 68, 88, 255), width=2)
	d.line([(51, 7), (77, 9)], fill=(54, 68, 88, 255), width=2)

	# Frosted deck snow/ice rim (y=8..10)
	for x in range(1, 95):
		d.point((x, 8), fill=(236, 248, 255, 255) if x % 4 != 0 else (196, 226, 248, 255))
		d.point((x, 9), fill=(176, 214, 240, 255))

	# Heavy gunmetal gondola hull (y=10..23)
	d.rectangle([0, 10, 95, 23], fill=(52, 66, 88, 255), outline=(16, 22, 34, 255))
	d.line([(1, 11), (94, 11)], fill=(96, 120, 150, 255))
	for sx in (16, 32, 48, 64, 80):
		d.line([(sx, 11), (sx, 22)], fill=(28, 36, 52, 255))
		d.line([(sx + 1, 12), (sx + 1, 21)], fill=(78, 98, 124, 255))

	# End buffer bumpers & navigation cyan/amber LEDs
	d.rectangle([2, 13, 5, 17], fill=(48, 226, 255, 255), outline=(18, 38, 56, 255))
	d.rectangle([90, 13, 93, 17], fill=(48, 226, 255, 255), outline=(18, 38, 56, 255))
	for rx in (10, 24, 40, 56, 72, 86):
		d.point((rx, 15), fill=(150, 176, 204, 255))

	# Bottom chevron safety rail (y=24..27)
	d.rectangle([0, 24, 95, 27], fill=(24, 30, 44, 255))
	for x in range(0, 96):
		if ((x // 4) % 2) == 0:
			d.line([(x, 24), (x, 26)], fill=(236, 170, 44, 255))
	d.line([(0, 27), (95, 27)], fill=(12, 16, 24, 255))

	img.save(SPRITES_DIR / "bb_cable_car.png")


def create_cable_pylon() -> None:
	# Alpine steel suspension pylon masthead & cross-arm (36x64)
	img = Image.new("RGBA", (36, 64), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Crossbar arm at y=8..14
	d.rectangle([1, 9, 34, 14], fill=(54, 66, 86, 255), outline=(16, 22, 32, 255))
	d.line([(2, 8), (33, 8)], fill=(232, 246, 255, 255))
	# Dual pulley sheave wheels at tips
	for cx in (4, 31):
		d.ellipse([cx - 3, 2, cx + 3, 8], fill=(82, 98, 124, 255), outline=(18, 24, 36, 255))
		d.point((cx, 5), fill=(255, 194, 72, 255))

	# Vertical lattice tower trunk (x=11..24, y=14..63)
	d.rectangle([11, 14, 24, 63], fill=(40, 50, 68, 255), outline=(14, 20, 30, 255))
	d.line([(13, 15), (13, 62)], fill=(76, 94, 120, 255))
	d.line([(22, 15), (22, 62)], fill=(26, 34, 48, 255))
	# X-bracing struts
	for by in range(16, 56, 12):
		d.line([(12, by), (23, by + 10)], fill=(92, 114, 144, 255))
		d.line([(23, by), (12, by + 10)], fill=(64, 82, 108, 255))

	# Amber hazard beacon at apex (x=16..19, y=2..7)
	d.rectangle([15, 2, 20, 8], fill=(236, 86, 48, 255), outline=(28, 14, 20, 255))
	d.rectangle([16, 3, 18, 5], fill=(255, 220, 148, 255))

	img.save(SPRITES_DIR / "bb_cable_pylon.png")


def create_laser_emitter() -> None:
	# Fortress cableway laser emitter housing (24x24, nozzle pointing downward y=18..23)
	img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Anchor plate (y=0..4)
	d.rectangle([2, 0, 21, 5], fill=(46, 58, 76, 255), outline=(14, 18, 28, 255))
	d.line([(3, 1), (20, 1)], fill=(224, 242, 255, 255))

	# Armored chassis body (x=4..19, y=5..16)
	d.rectangle([4, 5, 19, 16], fill=(60, 74, 96, 255), outline=(16, 22, 34, 255))
	d.line([(5, 6), (18, 6)], fill=(104, 128, 158, 255))
	d.rectangle([7, 8, 16, 13], fill=(28, 36, 50, 255))
	# Energy core crystal
	d.rectangle([9, 9, 14, 12], fill=(255, 64, 88, 255))
	d.rectangle([10, 10, 13, 11], fill=(255, 228, 212, 255))

	# Focusing nozzle (x=7..16, y=17..23)
	d.polygon([(7, 17), (16, 17), (14, 23), (9, 23)], fill=(42, 52, 70, 255), outline=(14, 18, 28, 255))
	d.line([(10, 22), (13, 22)], fill=(255, 120, 140, 255))

	img.save(SPRITES_DIR / "bb_laser_emitter.png")


def main() -> None:
	create_cable_car()
	create_cable_pylon()
	create_laser_emitter()
	print("Generated Stage 13 sprites successfully.")


if __name__ == "__main__":
	main()
